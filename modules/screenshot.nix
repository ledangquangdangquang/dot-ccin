{
  pkgs,
  menu,
  ...
}: let
  screenshot = pkgs.writeShellApplication {
    name = "screenshot";
    runtimeInputs = with pkgs; [
      coreutils
      libnotify
      grim
      maim
      satty
      slurp
      wl-clipboard
      xclip
      (tesseract.override {enableLanguages = ["eng" "vie"];})
    ];
    text = ''
      mode="''${1:-region}"
      # Delay in seconds before capturing. An app menu (e.g. a Firefox dropdown) keyboard-grabs
      # while open, so the screenshot keybind can't reach i3; use a delay to
      # trigger the capture before opening such a popup instead.
      delay="''${2:-0}"
      screenshot_dir="''${HOME}/Pictures/Screenshots"
      screenshot_file="''${screenshot_dir}/Screenshot-$(date +'%Y-%m-%d_%H-%M-%S').png"

      mkdir -p "$screenshot_dir"

      # grab [-s]: PNG on stdout (-s = pick a region); clip: stdin to clipboard
      if [ -n "''${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
        grab() {
          sleep "$delay"
          if [ "''${1:-}" = -s ]; then
            region="$(slurp)" || return 1
            grim -g "$region" -
          else
            grim -
          fi
        }
        copy_cmd="wl-copy --type image/png"
        clip() { wl-copy "$@"; }
      else
        grab() { maim -d "$delay" "$@"; }
        copy_cmd="xclip -selection clipboard -t image/png"
        clip() { xclip -selection clipboard "$@"; }
      fi

      case "$mode" in
        region)
          grab -s | satty --filename - --fullscreen --output-filename "$screenshot_file" --copy-command "$copy_cmd"
          ;;
        full)
          grab | satty --filename - --fullscreen --output-filename "$screenshot_file" --copy-command "$copy_cmd"
          ;;
        copy)
          # through a file: a cancelled pick must not empty the clipboard
          shot="$(mktemp)"
          trap 'rm -f "$shot"' EXIT
          grab -s >"$shot" || exit 0
          clip -t image/png <"$shot"
          notify-send \
            --app-name="Screenshot" \
            --expire-time=2500 \
            "Screenshot copied" \
            "The selected region is in the clipboard"
          ;;
        ocr)
          text="$(grab -s | tesseract -l vie+eng stdin stdout 2>/dev/null)"
          if [ -z "''${text//[[:space:]]/}" ]; then
            notify-send --app-name="Screenshot" --expire-time=2500 "OCR" "No text found"
            exit 1
          fi
          printf '%s' "$text" | clip
          notify-send --app-name="Screenshot" --expire-time=4000 "OCR copied" "$(printf '%s' "$text" | head -c 200)"
          ;;
        *)
          echo "Usage: screenshot {region|full|copy|ocr} [delay_seconds]" >&2
          exit 2
          ;;
      esac
    '';
  };
  # screenrec [mp4|gif]: pick a region and record it; run again (either mode) to stop
  screenrec = pkgs.writeShellApplication {
    name = "screenrec";
    runtimeInputs = with pkgs; [coreutils libnotify procps ffmpeg slop slurp wf-recorder];
    text = ''
      mode="''${1:-mp4}"
      pidfile="''${XDG_RUNTIME_DIR:-/tmp}/screenrec.pid"
      # name filter: a stale pidfile must not signal an unrelated process
      if [ -s "$pidfile" ] && pkill -INT -F "$pidfile" -x 'wf-recorder|ffmpeg'; then
        exit 0
      fi
      dir="$HOME/Videos/Screencasts"
      mkdir -p "$dir"
      base="$dir/Screencast-$(date +'%Y-%m-%d_%H-%M-%S')"
      # libx264 needs even width/height
      even="scale=trunc(iw/2)*2:trunc(ih/2)*2"
      if [ -n "''${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
        region="$(slurp)" || exit 0
        wf-recorder -y -g "$region" -F "$even" -f "$base.mp4" >/dev/null 2>&1 &
      else
        read -r w h x y < <(slop -f '%w %h %x %y') || exit 0
        ffmpeg -y -loglevel error -f x11grab -framerate 30 -video_size "''${w}x$h" -i "$DISPLAY+$x,$y" \
          -vf "$even" -c:v libx264 -preset ultrafast -pix_fmt yuv420p "$base.mp4" &
      fi
      pid=$!
      echo "$pid" >"$pidfile"
      pkill -RTMIN+9 waybar || true
      notify-send -a Screenrec -t 2000 -h string:x-dunst-stack-tag:screenrec \
        "Recording ($mode)" "Press the same key again to stop"
      wait "$pid" || true
      rm -f "$pidfile"
      pkill -RTMIN+9 waybar || true
      if [ ! -s "$base.mp4" ]; then
        notify-send -a Screenrec -u critical -t 4000 -h string:x-dunst-stack-tag:screenrec "Recording failed" "No video was written"
        exit 1
      fi
      out="$base.mp4"
      if [ "$mode" = gif ]; then
        ffmpeg -y -loglevel error -i "$base.mp4" \
          -vf "fps=15,scale='min(iw,960)':-1:flags=lanczos,split[a][b];[a]palettegen[p];[b][p]paletteuse" "$base.gif"
        rm -f "$base.mp4"
        out="$base.gif"
      fi
      notify-send -a Screenrec -t 4000 -h string:x-dunst-stack-tag:screenrec "Recording saved" "$out"
    '';
  };

  # Hyprland: pick a color in the chosen format, copy it
  colorPick = pkgs.writeShellApplication {
    name = "color-pick";
    runtimeInputs = [menu pkgs.coreutils pkgs.hyprpicker];
    text = ''
      fmt="$(printf '%s\n' hex rgb hsl hsv cmyk | menu --prompt=format --lines=5 --width=20)" || exit 0
      sleep 0.2 # let rofi close before the picker freezes the screen
      exec hyprpicker -f "$fmt" -a -n
    '';
  };
in {
  home.packages = with pkgs; [
    maim
    satty
    screenshot
    screenrec
    colorPick
    xclip
  ];
}
