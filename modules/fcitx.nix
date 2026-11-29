{
  config,
  pkgs,
  ...
}: let
  # XIM sync mode deadlocks when a client destroys its IC mid key-forward
  # (Alacritty vi mode toggle) -> all keys swallowed until restart. fcitx/fcitx5#1641
  fcitx5 = pkgs.fcitx5.overrideAttrs (old: {
    postPatch =
      (old.postPatch or "")
      + ''
        substituteInPlace src/frontend/xim/xim.cpp \
          --replace-fail 'xcb_im_set_use_sync_mode(im_.get(), true)' 'xcb_im_set_use_sync_mode(im_.get(), false)'
      '';
  });
  lotus = pkgs.fcitx5-lotus;
in {
  # Out-of-store so changes made in fcitx5-lotus-settings land back in the repo
  xdg.configFile."fcitx5/conf/lotus.conf".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dot-ccin/dotfiles/lotus/lotus.conf";

  home.sessionVariables = {
    XMODIFIERS = "@im=fcitx";
    GTK_IM_MODULE = "fcitx";
    QT_IM_MODULE = "fcitx";
    SDL_IM_MODULE = "fcitx";
    MOZ_USE_XINPUT2 = "1";
  };

  home.packages = [
    (pkgs.qt6Packages.fcitx5-with-addons.override {
      inherit fcitx5;
      addons = [lotus];
    })
    lotus
    # Lotus needs a root uinput server, outside Home Manager: run once by hand,
    # and again after a flake update changes the lotus store path.
    # Undo: sudo systemctl disable --now fcitx5-lotus-server@$USER; sudo rm /etc/systemd/system/fcitx5-lotus-server@.service /etc/udev/rules.d/99-lotus.rules /etc/modules-load.d/fcitx5-lotus.conf /nix/var/nix/gcroots/fcitx5-lotus
    (pkgs.writeShellApplication {
      name = "lotus-setup";
      text = ''
        u="$(id -un)"
        sudo ln -sfn ${lotus} /nix/var/nix/gcroots/fcitx5-lotus
        sudo install -Dm644 ${lotus}/lib/sysusers.d/lotus.conf /etc/sysusers.d/lotus.conf
        sudo systemd-sysusers /etc/sysusers.d/lotus.conf
        sudo install -Dm644 ${lotus}/lib/udev/rules.d/99-lotus.rules /etc/udev/rules.d/99-lotus.rules
        sudo install -Dm644 ${lotus}/lib/modules-load.d/fcitx5-lotus.conf /etc/modules-load.d/fcitx5-lotus.conf
        sudo install -Dm644 ${lotus}/lib/systemd/system/fcitx5-lotus-server@.service /etc/systemd/system/fcitx5-lotus-server@.service
        sudo modprobe uinput
        sudo udevadm control --reload-rules
        sudo udevadm trigger
        sudo systemctl daemon-reload
        sudo systemctl enable "fcitx5-lotus-server@$u"
        sudo systemctl restart "fcitx5-lotus-server@$u"
        fcitx5 -rd >/dev/null 2>&1 || true
        echo "lotus ready"
      '';
    })
  ];
}
