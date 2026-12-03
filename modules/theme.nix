{
  config,
  lib,
  pkgs,
  menu,
  ...
}: let
  # Desktop color files for every Catppuccin flavor, generated from the official palette.
  # theme-switch copies one flavor into ~/.config/theme/, which the apps import:
  # alacritty, kitty, rofi, waybar + swayosd, quickshell, dunst, Hyprland + hyprlock,
  # i3 (X resources) and i3status-rust. GTK, Firefox, nvim, starship... stay Mocha.
  palette = lib.importJSON "${config.catppuccin.sources.palette}/palette.json";
  flavors = ["mocha" "macchiato" "frappe" "latte"];
  names = builtins.attrNames palette.mocha.colors;
  themeDir = "${config.xdg.configHome}/theme";

  files = flavor: let
    p = palette.${flavor}.colors;
    c = n: p.${n}.hex;
    bare = n: lib.removePrefix "#" (c n);
    rgb = n: "${toString p.${n}.rgb.r}, ${toString p.${n}.rgb.g}, ${toString p.${n}.rgb.b}";
    lines = f: lib.concatMapStrings (n: f n + "\n") names;
    # terminal black/white: Latte (light) swaps them to keep contrast
    light = flavor == "latte";
    black = c (
      if light
      then "subtext1"
      else "surface1"
    );
    brightBlack = c (
      if light
      then "subtext0"
      else "surface2"
    );
    white = c (
      if light
      then "surface2"
      else "subtext1"
    );
    brightWhite = c (
      if light
      then "surface1"
      else "subtext0"
    );
  in {
    "alacritty.toml" = ''
      [colors.primary]
      background = "${c "base"}"
      foreground = "${c "text"}"
      dim_foreground = "${c "overlay1"}"
      bright_foreground = "${c "text"}"

      [colors.cursor]
      text = "${c "base"}"
      cursor = "${c "rosewater"}"

      [colors.vi_mode_cursor]
      text = "${c "base"}"
      cursor = "${c "lavender"}"

      [colors.search.matches]
      foreground = "${c "base"}"
      background = "${c "subtext0"}"

      [colors.search.focused_match]
      foreground = "${c "base"}"
      background = "${c "green"}"

      [colors.footer_bar]
      foreground = "${c "base"}"
      background = "${c "subtext0"}"

      [colors.hints.start]
      foreground = "${c "base"}"
      background = "${c "yellow"}"

      [colors.hints.end]
      foreground = "${c "base"}"
      background = "${c "subtext0"}"

      [colors.selection]
      text = "${c "base"}"
      background = "${c "rosewater"}"

      [colors.normal]
      black = "${black}"
      red = "${c "red"}"
      green = "${c "green"}"
      yellow = "${c "yellow"}"
      blue = "${c "blue"}"
      magenta = "${c "pink"}"
      cyan = "${c "teal"}"
      white = "${white}"

      [colors.bright]
      black = "${brightBlack}"
      red = "${c "red"}"
      green = "${c "green"}"
      yellow = "${c "yellow"}"
      blue = "${c "blue"}"
      magenta = "${c "pink"}"
      cyan = "${c "teal"}"
      white = "${brightWhite}"

      [[colors.indexed_colors]]
      index = 16
      color = "${c "peach"}"

      [[colors.indexed_colors]]
      index = 17
      color = "${c "rosewater"}"
    '';

    "kitty.conf" = ''
      foreground              ${c "text"}
      background              ${c "base"}
      selection_foreground    ${c "base"}
      selection_background    ${c "rosewater"}
      cursor                  ${c "rosewater"}
      cursor_text_color       ${c "base"}
      scrollbar_handle_color  ${c "overlay2"}
      scrollbar_track_color   ${c "surface1"}
      url_color               ${c "rosewater"}
      active_border_color     ${c "lavender"}
      inactive_border_color   ${c "overlay0"}
      bell_border_color       ${c "yellow"}
      wayland_titlebar_color  system
      active_tab_foreground   ${c "crust"}
      active_tab_background   ${c "mauve"}
      inactive_tab_foreground ${c "text"}
      inactive_tab_background ${c "mantle"}
      tab_bar_background      ${c "crust"}
      mark1_foreground ${c "base"}
      mark1_background ${c "lavender"}
      mark2_foreground ${c "base"}
      mark2_background ${c "mauve"}
      mark3_foreground ${c "base"}
      mark3_background ${c "sapphire"}
      color0  ${black}
      color8  ${brightBlack}
      color1  ${c "red"}
      color9  ${c "red"}
      color2  ${c "green"}
      color10 ${c "green"}
      color3  ${c "yellow"}
      color11 ${c "yellow"}
      color4  ${c "blue"}
      color12 ${c "blue"}
      color5  ${c "pink"}
      color13 ${c "pink"}
      color6  ${c "teal"}
      color14 ${c "teal"}
      color7  ${white}
      color15 ${brightWhite}
    '';

    "rofi.rasi" = ''
      * {
      ${lines (n: "    ${n}: rgba(${rgb n}, ${
        if n == "base"
        then "90"
        else "100"
      }%);")}    selected-background: rgba(${rgb "surface0"}, 55%);
      }
    '';

    "waybar.css" = lines (n: "@define-color ${n} ${c n};");

    "quickshell.json" = builtins.toJSON (lib.genAttrs names c);

    # Firefox new tab page (served as /theme.css by modules/firefox/newtab-server.py)
    "newtab.css" = ":root {\n  color-scheme: ${
      if light
      then "light"
      else "dark"
    };\n${lines (n: "  --${n}: ${c n};")}}\n";

    "dunst.conf" = ''
      [global]
      frame_color = "${c "blue"}"
      highlight = "${c "blue"}"

      [urgency_low]
      background = "${c "base"}"
      foreground = "${c "text"}"

      [urgency_normal]
      background = "${c "base"}"
      foreground = "${c "text"}"

      [urgency_critical]
      background = "${c "base"}"
      foreground = "${c "text"}"
      frame_color = "${c "peach"}"
    '';

    "hypr.conf" = lines (n: "\$${n} = rgb(${bare n})");

    "Xresources" = lines (n: "ctp.${n}: ${c n}");

    "i3status.toml" = ''
      idle_bg = "${c "surface0"}"
      idle_fg = "${c "text"}"
      info_bg = "${c "blue"}"
      info_fg = "${c "base"}"
      good_bg = "${c "green"}"
      good_fg = "${c "base"}"
      warning_bg = "${c "yellow"}"
      warning_fg = "${c "base"}"
      critical_bg = "${c "red"}"
      critical_fg = "${c "base"}"
      separator = ""
      separator_bg = "auto"
      separator_fg = "auto"
    '';
  };

  themeFiles = lib.listToAttrs (lib.concatMap (flavor:
    lib.mapAttrsToList (name: text: {
      name = "ccin-theme/${flavor}/${name}";
      value.text = text;
    }) (files flavor))
  flavors);

  # theme-switch [FLAVOR]: no argument opens a picker; `apply` re-copies the current flavor (activation)
  themeSwitch = pkgs.writeShellApplication {
    name = "theme-switch";
    runtimeInputs = [menu pkgs.coreutils pkgs.diffutils pkgs.dunst pkgs.libnotify pkgs.procps pkgs.xrdb];
    text = ''
      src="${config.xdg.dataHome}/ccin-theme"
      dest="${themeDir}"
      flavor="''${1:-}"
      quiet=0
      if [ "$flavor" = apply ]; then
        flavor="$(cat "$dest/flavor" 2>/dev/null || echo mocha)"
        quiet=1
      fi
      if [ -z "$flavor" ]; then
        flavor="$(printf '%s\n' ${lib.concatStringsSep " " flavors} | menu --prompt='Theme ❯ ' --lines=4 --width=24)" || exit 0
      fi
      if [ ! -d "$src/$flavor" ]; then
        echo "Usage: theme-switch [${lib.concatStringsSep "|" flavors}|apply]" >&2
        exit 2
      fi
      mkdir -p "$dest"
      # write in place (not ln/mv): inotify watchers (alacritty, quickshell) see the change
      # unchanged files are skipped and the rest replaced atomically: Hyprland auto-reloads a sourced file
      # the moment it is truncated and would lose every $color
      for f in "$src/$flavor"/*; do
        out="$dest/''${f##*/}"
        cmp -s "$f" "$out" && continue
        cat "$f" >"$out.tmp"
        mv -f "$out.tmp" "$out"
      done
      echo "$flavor" >"$dest/flavor"
      [ "$quiet" = 1 ] && exit 0

      pkill -USR1 kitty || true # kitty: reload config
      pkill -USR2 waybar || true # waybar: reload config + style (no -x: comm is .waybar-wrapped)
      dunstctl reload || true
      if [ -n "''${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
        hyprctl reload >/dev/null || true # stale signature: Hyprland not running
        # swayosd reads its CSS only at start
        if pkill -x '\.?swayosd-server'; then # nix wrapper: comm is .swayosd-server
          setsid -f swayosd-server >/dev/null 2>&1
        fi
      elif pgrep -x i3 >/dev/null; then
        xrdb -merge "$dest/Xresources"
        i3-msg reload >/dev/null
      fi
      notify-send -a Theme -t 2000 -h string:x-dunst-stack-tag:theme "Theme" "Catppuccin $flavor"
    '';
  };
in {
  home.packages = [themeSwitch];

  xdg.dataFile = themeFiles;

  xdg.configFile = {
    # dunst has no include: drop-ins after dunstrc override its colors
    "dunst/dunstrc.d/99-theme.conf".source = config.lib.file.mkOutOfStoreSymlink "${themeDir}/dunst.conf";
    # i3status-rust looks up `theme = "current"` here
    "i3status-rust/themes/current.toml".source = config.lib.file.mkOutOfStoreSymlink "${themeDir}/i3status.toml";
  };

  # i3: set_from_resource reads these (Ubuntu's Xsession merges ~/.Xresources at login)
  home.file.".Xresources".text = ''
    #include "${themeDir}/Xresources"
  '';

  # replaced by the drop-in above
  catppuccin.dunst.enable = false;

  home.activation.themeApply = lib.hm.dag.entryAfter ["linkGeneration"] ''
    run ${themeSwitch}/bin/theme-switch apply
  '';
}
