{config, ...}: let
  dotfiles = "${config.home.homeDirectory}/dot-ccin/dotfiles";
  createSymlink = path: config.lib.file.mkOutOfStoreSymlink path;
  configApps = [
    "rofi"
    "zathura"
    "i3"
    "hypr"
    "i3status-rust"
    "fcitx5"
    "weathr"
    "fastfetch"
    "btop"
    "bat"
    "kitty"
    "alacritty"
    "starship"
    "picom"
    "zsh"
    "wireplumber"
    "Thunar"
    "bluetui"
  ];
in {
  xdg.configFile =
    builtins.listToAttrs (map (app: {
        name = app;
        value = {
          source = createSymlink "${dotfiles}/${app}/";
          recursive = true;
        };
      })
      configApps)
    // {
      "i3/keyshortcuts.txt".source = createSymlink "${dotfiles}/i3/keyshortcuts.txt";
      "i3/show-keyshortcuts.sh".source = createSymlink "${dotfiles}/i3/show-keyshortcuts.sh";
      # Non-recursive: a single whole-directory symlink so new files under
      # dotfiles/nvim/ appear immediately, without the build-time snapshot
      # that `recursive = true` bakes in (it won't pick up added files
      # without a nix-store rebuild-cache workaround).
      "nvim".source = createSymlink "${dotfiles}/nvim";
      # Same reason: new tab page assets (fonts) are added over time.
      "newtab".source = createSymlink "${dotfiles}/newtab";
      "swayosd".source = createSymlink "${dotfiles}/swayosd";
      "waybar".source = createSymlink "${dotfiles}/waybar";
      "quickshell".source = createSymlink "${dotfiles}/quickshell";
    };
}
