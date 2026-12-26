{
  config,
  lib,
  ...
}: let
  # Catppuccin Mocha color files in ~/.config/theme/, generated from the official palette. Imported by
  # alacritty, kitty, rofi, waybar + swayosd, quickshell, dunst, Hyprland + hyprlock, i3 (X resources),
  # i3status-rust and the Firefox new tab page.
  p = (lib.importJSON "${config.catppuccin.sources.palette}/palette.json").mocha.colors;
  names = builtins.attrNames p;
  themeDir = "${config.xdg.configHome}/theme";
  c = n: p.${n}.hex;
  bare = n: lib.removePrefix "#" (c n);
  rgb = n: "${toString p.${n}.rgb.r}, ${toString p.${n}.rgb.g}, ${toString p.${n}.rgb.b}";
  lines = f: lib.concatMapStrings (n: f n + "\n") names;

  files = {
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
      black = "${c "surface1"}"
      red = "${c "red"}"
      green = "${c "green"}"
      yellow = "${c "yellow"}"
      blue = "${c "blue"}"
      magenta = "${c "pink"}"
      cyan = "${c "teal"}"
      white = "${c "subtext1"}"

      [colors.bright]
      black = "${c "surface2"}"
      red = "${c "red"}"
      green = "${c "green"}"
      yellow = "${c "yellow"}"
      blue = "${c "blue"}"
      magenta = "${c "pink"}"
      cyan = "${c "teal"}"
      white = "${c "subtext0"}"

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
      color0  ${c "surface1"}
      color8  ${c "surface2"}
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
      color7  ${c "subtext1"}
      color15 ${c "subtext0"}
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
    "newtab.css" = ":root {\n  color-scheme: dark;\n${lines (n: "  --${n}: ${c n};")}}\n";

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
in {
  xdg.configFile =
    # force: replaces the plain copies the removed theme-switch left there
    lib.mapAttrs' (name: text:
      lib.nameValuePair "theme/${name}" {
        inherit text;
        force = true;
      })
    files
    // {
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
}
