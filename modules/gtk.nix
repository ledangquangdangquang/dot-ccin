{
  pkgs,
  config,
  ...
}: {
  fonts.fontconfig.enable = true;
  home.packages = [
    pkgs.twemoji-color-font
    pkgs.noto-fonts-color-emoji
    pkgs.nerd-fonts.noto
    pkgs.nerd-fonts.jetbrains-mono
    pkgs.nerd-fonts.departure-mono
    pkgs.unifont.out # waybar + quickshell text: pixel font with Vietnamese (default outputs lack the fonts)
    pkgs.nerd-fonts.googlesanscode # waybar + quickshell icons
  ];

  catppuccin.gtk = {
    icon = {
      enable = true;
      flavor = "mocha";
    };
  };
  gtk = {
    enable = true;
    theme = {
      name = "catppuccin-mocha-blue-standard";
      package = pkgs.catppuccin-gtk.override {variant = "mocha";};
    };
    gtk4.theme = config.gtk.theme;
    font = {
      name = "FiraCode Nerd Font";
      size = 11;
    };
    cursorTheme = {
      name = "Bibata-Modern-Ice";
      package = pkgs.bibata-cursors;
      size = 24;
    };
    gtk3 = {
      extraConfig = {
        gtk-application-prefer-dark-theme = 1;
      };
    };
  };

  home.pointerCursor = {
    enable = true;
    name = "Bibata-Modern-Ice";
    package = pkgs.bibata-cursors;
    size = 24;
  };
}
