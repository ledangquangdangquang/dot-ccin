{
  config,
  lib,
  pkgs,
  menu,
  hostMain,
  ...
}: let
  gpuLinks = lib.imap0 (i: _: "gpu${toString i}") hostMain.hyprGpus;
  baseInputs = with pkgs; [
    coreutils
    feh
    gawk
    jq
    xrandr
  ];

  scriptInputs = baseInputs ++ [connectedOutputs];

  # Drop display-duplicate's mirror keywords: kanshi skips a profile it thinks is already applied.
  # An unmirrored output keeps a broken xdg-output (no position: kitty/glfw hangs at start),
  # so let kanshi turn the others off; the caller's kanshictl switch turns them back on.
  unmirror = ''
    if hyprctl monitors all -j | jq -e 'any(.[]; .mirrorOf != "none")' >/dev/null; then
      for out in "''${outputs[@]}"; do hyprctl keyword monitor "$out,preferred,auto,1" >/dev/null; done
      kanshictl switch "only-''${outputs[0]}" 2>/dev/null || true
    fi
  '';

  # Re-apply wallpaper so the background follows the new layout
  applyWallpaper = ''
    feh --bg-fill --no-fehbg "$(cat "$HOME/.wallpaper" 2>/dev/null || echo "$HOME/dot-ccin/Wallpapers/wallpaper.png")"
  '';

  # List of connected outputs via xrandr
  connectedOutputs = pkgs.writeShellApplication {
    runtimeInputs = baseInputs;
    name = "display-outputs";
    text = ''
      if [ -n "''${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
        hyprctl monitors all -j | jq -r '.[].name'
        exit 0
      fi
      xrandr --query | awk '/ connected /{print $1}'
    '';
  };

  # Set primary output
  setPrimary = pkgs.writeShellApplication {
    runtimeInputs = scriptInputs;
    name = "display-set-primary";
    text = ''
      primary="$1"
      # Hyprland has no primary output: just focus it
      if [ -n "''${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
        exec hyprctl dispatch focusmonitor "$primary" >/dev/null
      fi
      xrandr --output "$primary" --primary
      ${applyWallpaper}
    '';
  };

  # Extend: primary stays primary, every other connected output to the right
  extendScript = pkgs.writeShellApplication {
    runtimeInputs = scriptInputs;
    name = "display-extend";
    text = ''
      mapfile -t outputs < <(display-outputs)
      primary="''${outputs[0]}"
      if [ -n "''${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
        ${unmirror}
        # kanshi owns the layout (outputs it disabled ignore monitor keywords); remember it for config reloads
        kanshictl switch extend 2>/dev/null && echo extend > "$XDG_RUNTIME_DIR/kanshi-profile" && exit 0
        # Left to right, laptop panel first (it sits left of the HDMI monitor); "auto" put it on the right
        batch=""
        x=0
        while read -r out w; do
          batch+="keyword monitor $out,preferred,''${x}x0,1 ; "
          x=$((x + w))
        done < <(hyprctl monitors all -j | jq -r 'sort_by(.name | test("^(eDP|LVDS)") | not) | .[] | "\(.name) \(.availableModes[0] | split("x")[0])"')
        hyprctl --batch "$batch" >/dev/null
        exit 0
      fi
      for out in "''${outputs[@]}"; do
        if [[ "$out" == "$primary" ]]; then
          xrandr --output "$out" --primary --auto --pos 0x0
        else
          xrandr --output "$out" --auto --right-of "$primary"
        fi
      done
      ${applyWallpaper}
    '';
  };

  # Duplicate: mirror every output to the primary resolution and position
  duplicateScript = pkgs.writeShellApplication {
    runtimeInputs = scriptInputs;
    name = "display-duplicate";
    text = ''
      mapfile -t outputs < <(display-outputs)
      primary="''${outputs[0]}"
      if [ -n "''${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
        # kanshi has no mirror: enable both through it (keywords skip outputs it disabled), then mirror
        kanshictl switch extend 2>/dev/null && echo duplicate > "$XDG_RUNTIME_DIR/kanshi-profile"
        hyprctl keyword monitor "$primary,preferred,auto,1" >/dev/null
        for out in "''${outputs[@]:1}"; do
          hyprctl keyword monitor "$out,preferred,auto,1,mirror,$primary" >/dev/null
        done
        exit 0
      fi
      mode="$(xrandr --query | awk -v out="$primary" '$0 ~ "^" out " connected" {getline; print $1; exit}')"
      xrandr --output "$primary" --mode "$mode" --pos 0x0
      for out in "''${outputs[@]:1}"; do
        xrandr --output "$out" --mode "$mode" --pos 0x0
      done
      ${applyWallpaper}
    '';
  };

  # Only: turn everything off except the chosen output
  onlyScript = pkgs.writeShellApplication {
    runtimeInputs = scriptInputs;
    name = "display-only";
    text = ''
      target="$1"
      mapfile -t outputs < <(display-outputs)
      if [ -n "''${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
        ${unmirror}
        kanshictl switch "only-$target" 2>/dev/null && echo "only-$target" > "$XDG_RUNTIME_DIR/kanshi-profile" && exit 0
        hyprctl keyword monitor "$target,preferred,auto,1" >/dev/null
        for out in "''${outputs[@]}"; do
          [[ "$out" == "$target" ]] || hyprctl keyword monitor "$out,disable" >/dev/null
        done
        exit 0
      fi
      for out in "''${outputs[@]}"; do
        if [[ "$out" == "$target" ]]; then
          xrandr --output "$out" --primary --auto
        else
          xrandr --output "$out" --off
        fi
      done
      ${applyWallpaper}
    '';
  };

  # Interactive menu: Extend / Duplicate / Only / Pick primary
  displayMenu = pkgs.writeShellApplication {
    name = "display-menu";
    runtimeInputs =
      (with pkgs; [
        menu
        xrandr
      ])
      ++ [
        connectedOutputs
        setPrimary
        extendScript
        duplicateScript
        onlyScript
      ];
    text = ''
      choice="$({
        printf '󰧑  Extend\textend\n'
        printf '󰧑  Duplicate\tduplicate\n'
        printf '󰧑  Only...\tonly\n'
        printf '󰧑  Set primary...\tprimary\n'
      } | menu --dmenu --with-nth=1 --prompt='Display ❯ ' --lines=4 --width=36)" || exit 0

      IFS=$'\t' read -r _ action <<< "$choice"

      case "$action" in
        extend)
          display-extend
          ;;
        duplicate)
          display-duplicate
          ;;
        only|primary)
          target="$(display-outputs | menu --dmenu --prompt='Output ❯ ' --lines=5 --width=24)" || exit 0
          [[ -z "$target" ]] && exit 0
          if [[ "$action" == "only" ]]; then
            display-only "$target"
          else
            display-set-primary "$target"
          fi
          ;;
      esac
    '';
  };
  # popup-toggle CLASS CMD...: close the window with that i3 class if open, else run CMD
  popupToggle = pkgs.writeShellApplication {
    runtimeInputs = [pkgs.jq];
    name = "popup-toggle";
    text = ''
      class="$1"
      shift
      # hyprctl/i3-msg come from the externally installed Hyprland/i3
      if [ -n "''${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
        ws="$(hyprctl activeworkspace -j | jq .id)"
        on="$(hyprctl clients -j | jq -r --arg c "$class" 'first(.[] | select(.class == $c) | .workspace.id) // empty')"
        if [ "$on" = "$ws" ]; then
          exec hyprctl dispatch closewindow "class:^$class\$" >/dev/null
        elif [ -n "$on" ]; then
          # Elsewhere (e.g. its workspace moved off a disabled monitor): bring it here instead of closing it unseen
          exec hyprctl --batch "dispatch movetoworkspace $ws,class:^$class\$ ; dispatch focuswindow class:^$class\$ ; dispatch centerwindow" >/dev/null
        fi
        exec "$@"
      fi
      if i3-msg -t get_tree | jq -e --arg c "$class" 'any(.. | .window_properties?.class? // empty; . == $c)' >/dev/null; then
        exec i3-msg "[class=\"^$class\$\"] kill" >/dev/null
      fi
      exec "$@"
    '';
  };

  # Floating Alacritty popup (toggles): float-term [--size COLSxLINES] CLASS CMD...
  # --size sizes the window in cells so it fits the content on any monitor; its i3
  # for_window rule must then skip "resize set".
  # winit rescales a window when i3 moves it to a monitor with another DPI, shrinking it
  # off-center after i3's "move position center". Pin the scale to 1 so popups keep
  # the same pixel size on every monitor.
  floatTerm = pkgs.writeShellApplication {
    runtimeInputs = [popupToggle];
    name = "float-term";
    text = ''
      size=()
      if [ "$1" = "--size" ]; then
        size=(-o "window.dimensions.columns=''${2%x*}" -o "window.dimensions.lines=''${2#*x}")
        shift 2
      fi
      class="$1"
      shift
      WINIT_X11_SCALE_FACTOR=1 exec popup-toggle "$class" alacritty --class "$class" -o font.size=15 "''${size[@]}" -e "$@"
    '';
  };

  # Drop-down terminal: hidden (not closed) on toggle, so the shell keeps its state.
  # Hyprland: special workspace "dropterm"; i3: scratchpad (rules in hyprland.conf / i3 config)
  dropTerm = pkgs.writeShellApplication {
    runtimeInputs = [pkgs.jq];
    name = "dropterm";
    text = ''
      export WINIT_X11_SCALE_FACTOR=1
      if [ -n "''${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
        hyprctl dispatch togglespecialworkspace dropterm >/dev/null
        if ! hyprctl clients -j | jq -e 'any(.[]; .class == "dropterm")' >/dev/null; then
          exec alacritty --class dropterm
        fi
        exit 0
      fi
      if ! i3-msg -t get_tree | jq -e 'any(.. | .window_properties?.class? // empty; . == "dropterm")' >/dev/null; then
        exec alacritty --class dropterm
      fi
      exec i3-msg '[class="^dropterm$"] scratchpad show, move position center' >/dev/null
    '';
  };
in {
  home.packages = [
    popupToggle
    floatTerm
    dropTerm
    connectedOutputs
    setPrimary
    extendScript
    duplicateScript
    onlyScript
    displayMenu
  ];

  xdg.configFile =
    {
      # Included by dotfiles/i3/config; keeps machine-specific values in flake.nix
      "i3/host.conf".text = ''
        exec --no-startup-id xrandr | grep -q '^${hostMain.xrandrOutput} connected' && xrandr ${hostMain.xrandrLayout}
      '';
      # Sourced by dotfiles/hypr/hyprland.conf; Wayland names outputs differently (HDMI-A-1)
      "hypr/host.conf".text = "env = AQ_DRM_DEVICES,${lib.concatMapStringsSep ":" (n: "${config.xdg.configHome}/hypr/${n}") gpuLinks}\n";
      "kanshi/config".text = hostMain.kanshi;
    }
    # AQ_DRM_DEVICES splits on ':', so by-path names (with colons) go through ~/.config/hypr/gpu<N> links
    // lib.listToAttrs (lib.zipListsWith (n: pci: {
        name = "hypr/${n}";
        value.source = config.lib.file.mkOutOfStoreSymlink "/dev/dri/by-path/${pci}-card";
      })
      gpuLinks
      hostMain.hyprGpus);
}
