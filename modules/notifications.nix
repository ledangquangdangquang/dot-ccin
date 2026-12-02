{pkgs, ...}: let
  notification-sound = pkgs.writeShellApplication {
    name = "notification-sound";
    runtimeInputs = with pkgs; [
      coreutils
      gawk
      gnugrep
      pulseaudio
      util-linux
    ];
    text = ''
      runtime_dir="''${XDG_RUNTIME_DIR:-/tmp}"
      lock_file="$runtime_dir/notification-sound.lock"
      # Other options to try, swap "message" below:
      #   complete, dialog-information, message-new-instant, alarm-clock-elapsed, bell
      case "''${DUNST_CATEGORY:-}" in
        device.added) sound="device-added" ;;
        device.removed) sound="device-removed" ;;
        *) sound="message" ;;
      esac
      # SOUND_NAME lets non-dunst callers (login/logout) pick a sound
      sound_file="${pkgs.sound-theme-freedesktop}/share/sounds/freedesktop/stereo/''${SOUND_NAME:-$sound}.oga"

      [[ "''${DUNST_STACK_TAG:-}" == "volume" || "''${DUNST_STACK_TAG:-}" == "brightness" ]] && exit 0

      exec 9>"$lock_file"
      flock --nonblock 9 || exit 0

      stream_ids=()
      stream_volumes=()

      pactl get-sink-mute @DEFAULT_SINK@ 2>/dev/null | grep -q yes && exit 0

      restore_volumes() {
        local index
        for index in "''${!stream_ids[@]}"; do
          pactl set-sink-input-volume \
            "''${stream_ids[$index]}" \
            "''${stream_volumes[$index]}%" \
            2>/dev/null || true
        done
      }

      trap restore_volumes EXIT INT TERM

      while IFS= read -r stream_id; do
        [[ -n "$stream_id" ]] || continue

        volume=$(
          pactl list sink-inputs |
            awk -v target="#$stream_id" '
              $1 == "Sink" && $2 == "Input" { found = ($3 == target) }
              found && /Volume:/ && match($0, /[0-9]+%/) {
                print substr($0, RSTART, RLENGTH - 1)
                exit
              }
            '
        )

        [[ "$volume" =~ ^[0-9]+$ ]] || continue

        stream_ids+=("$stream_id")
        stream_volumes+=("$volume")

        if ((volume > 25)); then
          pactl set-sink-input-volume "$stream_id" 25% || true
        fi
      done < <(pactl list short sink-inputs | awk '{print $1}')

      paplay \
        --property=media.role=event \
        --volume=65536 \
        "$sound_file"
    '';
  };

  usb-notify = pkgs.writeShellApplication {
    name = "usb-notify";
    runtimeInputs = with pkgs; [
      libnotify
      systemd
    ];
    text = ''
      # shortcut: hubs re-enumerating after suspend also notify, filter by vendor if it gets noisy
      udevadm monitor --udev --property --subsystem-match=usb/usb_device | while IFS= read -r line; do
        case "$line" in
          ACTION=*) action="''${line#*=}" ;;
          ID_VENDOR=*) vendor="''${line#*=}" ;;
          ID_VENDOR_FROM_DATABASE=*) db_vendor="''${line#*=}" ;;
          ID_MODEL=*) model="''${line#*=}" ;;
          ID_MODEL_FROM_DATABASE=*) db_model="''${line#*=}" ;;
          "")
            name="''${db_vendor:-''${vendor:-}} ''${db_model:-''${model:-USB device}}"
            name="''${name//_/ }"
            case "''${action:-}" in
              add) notify-send --app-name=USB --category=device.added --icon=drive-removable-media "USB connected" "$name" ;;
              remove) notify-send --app-name=USB --category=device.removed --icon=drive-removable-media "USB removed" "$name" ;;
            esac
            action="" vendor="" db_vendor="" model="" db_model=""
            ;;
        esac
      done
    '';
  };

  # external monitor brightness over DDC/CI; ddcutil spends ~0.7s detecting displays, so the bus is cached
  ddc-bright = pkgs.writeShellApplication {
    name = "ddc-bright";
    runtimeInputs = with pkgs; [
      coreutils
      ddcutil
      gawk
    ];
    text = ''
      # ddc-bright get | ddc-bright set N | + N | - N
      cache="''${XDG_RUNTIME_DIR:-/tmp}/ddc-bus"
      run() {
        local bus
        bus="$(cat "$cache" 2>/dev/null)" && [ -n "$bus" ] &&
          ddcutil --bus "$bus" --sleep-multiplier .1 --skip-ddc-checks "$@" 2>/dev/null && return
        # bus changed (replugged/other monitor) or fast timings failed: detect again
        bus="$(ddcutil detect --terse 2>/dev/null | awk -F- '/^Display/ { ok = 1 } ok && /I2C bus/ { print $NF; exit }')"
        [ -n "$bus" ] || { rm -f "$cache"; return 1; }
        echo "$bus" >"$cache"
        ddcutil --bus "$bus" "$@" 2>/dev/null
      }
      case "''${1:-}" in
        get) run -t getvcp 10 | awk '{ print $4 }' ;;
        set) run --noverify setvcp 10 "''${2:?percent}" ;;
        +|-) run --noverify setvcp 10 "$1" "''${2:?step}" ;;
        *) echo "Usage: ddc-bright {get|set N|+ N|- N}" >&2; exit 2 ;;
      esac
    '';
  };

  system-control = pkgs.writeShellApplication {
    name = "system-control";
    runtimeInputs = with pkgs; [
      brightnessctl
      coreutils
      ddc-bright
      dunst
      gammastep
      gawk
      gnugrep
      jq
      libnotify
      procps
      pulseaudio
      swayosd
      util-linux
      xset
    ];
    text = ''
      # $5: text instead of "N%" (e.g. Muted)
      notify_level() {
        local tag="$1"
        local icon="$2"
        local title="$3"
        local value="$4"
        local text="''${5:-$4%}"

        # Hyprland: swayosd bar (exec-once swayosd-server); falls back to dunst when it isn't running
        if [ -n "''${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && pgrep -f swayosd-server >/dev/null &&
          swayosd-client --custom-icon "$icon" --custom-progress-text "$text" \
            --custom-progress "$(awk -v v="$value" 'BEGIN { if (v > 100) v = 100; printf "%.2f", v / 100 }')" 2>/dev/null; then
          return 0
        fi
        notify-send \
          --app-name="System" \
          --expire-time=1500 \
          --icon="$icon" \
          --hint="string:x-canonical-private-synchronous:$tag" \
          --hint="int:value:$value" \
          "$title" "$text"
      }

      # icon follows the actual level, not the key pressed
      notify_volume() {
        local value icon
        value="$(pactl get-sink-volume @DEFAULT_SINK@ | awk 'match($0, /[0-9]+%/) { print substr($0, RSTART, RLENGTH - 1); exit }')"
        if ((value == 0)); then
          icon=audio-volume-muted-symbolic
        elif ((value < 34)); then
          icon=audio-volume-low-symbolic
        elif ((value < 67)); then
          icon=audio-volume-medium-symbolic
        else
          icon=audio-volume-high-symbolic
        fi
        notify_level volume "$icon" "Volume" "$value"
        # i3status-rust/waybar volume block refreshes on SIGRTMIN+1
        pkill -RTMIN+1 i3status-rs || true
        pkill -RTMIN+1 waybar || true
      }

      # $1: brightnessctl value (laptop panel), rest: ddcutil value (external monitor via DDC/CI)
      set_brightness() {
        brightnessctl -q set "$1" || true
        shift
        if ddc-bright "$@"; then
          value="$(ddc-bright get)"
        else
          value="$(brightnessctl -m | awk -F, '{gsub(/%/, "", $4); print $4}')"
        fi
        notify_level brightness display-brightness-symbolic "Brightness" "$value"
      }

      case "''${1:-}" in
        brightness-up)
          set_brightness +5% + 5
          ;;
        brightness-down)
          set_brightness 5%- - 5
          ;;
        brightness-set)
          set_brightness "''${2:?percent}%" set "''${2}"
          ;;
        volume-up)
          pactl set-sink-volume @DEFAULT_SINK@ +5%
          notify_volume
          ;;
        volume-down)
          pactl set-sink-volume @DEFAULT_SINK@ -5%
          notify_volume
          ;;
        volume-mute)
          pactl set-sink-mute @DEFAULT_SINK@ toggle
          if [[ "$(pactl get-sink-mute @DEFAULT_SINK@)" == *yes ]]; then
            notify_level volume audio-volume-muted-symbolic "Volume" 0 Muted
            pkill -RTMIN+1 i3status-rs || true
            pkill -RTMIN+1 waybar || true
          else
            notify_volume
          fi
          ;;
        caps-lock)
          # read the real LED state; a toggled state file drifts when a press is missed
          if [ -n "''${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
            caps="$(hyprctl devices -j | jq 'any(.keyboards[]; .main and .capsLock)')"
          else
            xset q | grep -q 'Caps Lock: *on' && caps=true || caps=false
          fi
          if [[ "$caps" == true ]]; then
            state="On"
            icon="changes-allow-symbolic"
          else
            state="Off"
            icon="changes-prevent-symbolic"
          fi
          notify-send --app-name="System" --expire-time=1500 \
            --hint="string:x-canonical-private-synchronous:caps-lock" \
            --icon="$icon" "Caps Lock" "$state"
          ;;
        night-light | night-warmer | night-cooler)
          # state file holds the current temperature (empty/missing = off)
          state_file="''${XDG_RUNTIME_DIR:-/tmp}/night-light"
          cur="$(cat "$state_file" 2>/dev/null || true)"
          case "$1" in
            night-light) if [[ -e "$state_file" ]]; then t=off; else t=4000; fi ;;
            night-warmer) t=$((''${cur:-4500} - 500)); t=$((t < 2500 ? 2500 : t)) ;;
            night-cooler) t=$((''${cur:-3500} + 500)); t=$((t > 6000 ? 6000 : t)) ;;
          esac
          hint="string:x-canonical-private-synchronous:night-light"
          # Hyprland: gammastep hangs (no gamma on the NVIDIA output); hyprsunset (exec-once) sets the color matrix
          if [ -n "''${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
            if [[ "$t" == off ]]; then hyprctl hyprsunset identity >/dev/null; else hyprctl hyprsunset temperature "$t" >/dev/null; fi
          elif [[ "$t" == off ]]; then
            gammastep -x
          elif ! gammastep -P -O "$t" 2>/dev/null; then
            exec notify-send --app-name="System" --urgency=critical --expire-time=3000 --hint="$hint" \
              --icon=dialog-error-symbolic "Night Light" "Could not change display temperature"
          fi
          if [[ "$t" == off ]]; then
            rm -f "$state_file"
            set -- "Off · 6500K" weather-clear-symbolic
          else
            echo "$t" >"$state_file"
            set -- "On · ''${t}K" weather-clear-night-symbolic
          fi
          if [ -n "''${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
            # hardware cursor plane skips screen_shader/CTM: software cursor while grayscale or night light is on
            r="''${XDG_RUNTIME_DIR:-/tmp}"
            if [ -e "$r/grayscale" ] || [ -e "$r/night-light" ]; then sw=1; else sw=0; fi
            hyprctl keyword cursor:no_hardware_cursors "$sw" >/dev/null
          fi
          # OSD bar = warmth: 6500K (off) → 0%, 2500K → 100%
          k="''${t/off/6500}"
          notify_level night-light "$2" "Night Light" $(((6500 - k) / 40)) "$1"
          ;;
        airplane)
          # any radio still unblocked → block all; otherwise unblock all
          if rfkill -n -o SOFT list | grep -q '^unblocked'; then
            rfkill block all
            set -- "On · Wi-Fi and Bluetooth off" airplane-mode-symbolic
          else
            rfkill unblock all
            set -- "Off" network-wireless-symbolic
          fi
          notify-send --app-name="System" --expire-time=1500 \
            --hint="string:x-canonical-private-synchronous:airplane" \
            --icon="$2" "Airplane Mode" "$1"
          ;;
        dnd)
          if [[ "$(dunstctl is-paused)" == true ]]; then
            dunstctl set-paused false
            state="On"
            icon="notifications-symbolic"
          else
            dunstctl set-paused true
            state="Paused"
            icon="notifications-disabled-symbolic"
          fi
          # stack_tag "dnd" overrides the pause via the dunst rule below
          notify-send --app-name="System" --expire-time=1500 \
            --hint="string:x-dunst-stack-tag:dnd" \
            --icon="$icon" "Notifications" "$state"
          ;;
        *)
          echo "Usage: system-control {brightness-up|brightness-down|brightness-set N|volume-up|volume-down|volume-mute|caps-lock|night-light|night-warmer|night-cooler|airplane|dnd}" >&2
          exit 2
          ;;
      esac
    '';
  };
in {
  home.packages = with pkgs; [
    libnotify
    notification-sound
    system-control
    ddc-bright
    usb-notify
    pulseaudio
  ];

  services.dunst = {
    enable = true;
    settings = {
      global = {
        origin = "bottom-center";
        offset = "10x10";
        corner_radius = 10;
        width = 400;
        timeout = 8;
        timeout_low = 4;
        timeout_critical = 0;
        follow = "mouse";
        icon_position = "left";
        frame_width = 2;
        frame_color = "#89b4fa";
        separator_color = "frame";
        font = "FiraCode Nerd Font Mono 14";
        transparency = 10;
        separator_height = 2;
        notification_limit = 10;
        history_length = 0;
      };
      dnd = {
        stack_tag = "dnd";
        override_pause_level = 100;
      };
      urgency_low = {
        background = "#1e1e2e";
        foreground = "#cdd6f4";
        timeout = 4;
        script = "${notification-sound}/bin/notification-sound";
      };
      urgency_normal = {
        background = "#1e1e2e";
        foreground = "#cdd6f4";
        timeout = 8;
        script = "${notification-sound}/bin/notification-sound";
      };
      urgency_critical = {
        background = "#1e1e2e";
        foreground = "#cdd6f4";
        timeout = 0;
        script = "${notification-sound}/bin/notification-sound";
      };
    };
  };
}
