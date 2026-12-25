{pkgs, ...}: {
  _module.args.menu = (import ./menu-util.nix {inherit pkgs;}).menu;

  imports = [
    # --- File ---
    ./gtk.nix
    ./git.nix
    ./zsh.nix
    ./bash.nix
    ./tmux.nix
    ./nix-cleanup.nix
    ./dotfiles.nix
    ./default-apps.nix
    ./vlc.nix
    ./packages.nix
    ./fcitx.nix
    ./fuzzyvim.nix
    ./screenshot.nix
    ./notes.nix
    ./pomodoro
    ./lofi
    ./calendar
    ./wallpaper.nix
    ./notifications.nix
    ./power.nix
    ./lock.nix
    ./display.nix
    ./gpu.nix
    ./touchpad.nix
    ./audio.nix
    ./clipboard
    ./wifimanager
    ./menu.nix
    ./maint.nix
    ./look.nix
    ./yazi.nix
    ./grayscale.nix
    ./focus.nix
    ./theme.nix
    ./grub.nix
    ./gdm.nix
    # --- Folder ---
    ./firefox
  ];
}
