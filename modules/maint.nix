{
  pkgs,
  menu,
  ...
}: let
  # maint-run ACTION: one maintenance job, run inside the float-term popup that maint-menu opens
  maintRun = pkgs.writeShellApplication {
    name = "maint-run";
    runtimeInputs = with pkgs; [coreutils curl gawk git gnugrep gnused jq procps util-linux];
    text = ''
      repo="$HOME/dot-ccin"
      ok() { printf '\033[32m✓\033[0m %s\n' "$*"; }
      bad() { printf '\033[31m✗\033[0m %s\n' "$*"; }
      step() { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }
      hypr() { [ -n "''${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; }
      # Nix-wrapped programs run as .NAME-wrapped (comm is cut to 15 chars)
      running() { pgrep -x "$1" >/dev/null || pgrep -x "$(printf '.%s-wrapped' "$1" | cut -c1-15)" >/dev/null; }

      rebuild() {
        cd "$repo"
        # flakes ignore untracked files: a new module would silently be missing
        untracked="$(git status --porcelain -- modules dotfiles flake.nix home.nix | grep '^??' || true)"
        if [ -n "$untracked" ]; then
          bad "untracked files (git add them first or they are ignored):"
          printf '%s\n' "$untracked"
          return 1
        fi
        step "nix flake check"
        nix flake check
        step "Home Manager switch"
        nix run --inputs-from . home-manager -- switch --flake ".#$USER"
      }

      gpu_setup() {
        step "GPU drivers for Nix apps (sudo)"
        sudo "$(readlink -f "$HOME/.nix-profile/bin/non-nixos-gpu-setup")"
      }

      # flake.nix value of hostMain.nvidiaDriver.version
      flake_nvidia() { sed -n '/nvidiaDriver = {/,/};/s/.*version = "\([^"]*\)".*/\1/p' "$repo/flake.nix"; }

      nvidia_sync() {
        running="$(cat /sys/module/nvidia/version 2>/dev/null || true)"
        [ -n "$running" ] || { ok "no NVIDIA kernel module, nothing to do"; return 0; }
        installed="$(dpkg-query -W -f "\''${Version}" "libnvidia-gl-''${running%%.*}" 2>/dev/null | cut -d- -f1 || true)"
        pinned="$(flake_nvidia)"
        echo "running: $running  apt userspace: ''${installed:-?}  flake.nix: ''${pinned:-none}"
        if [ -n "$installed" ] && [ "$installed" != "$running" ]; then
          bad "apt installed $installed but $running is still loaded: reboot first, then run this again"
          return 1
        fi
        if [ "$pinned" = "$running" ]; then
          ok "flake.nix already matches the running driver"
          return 0
        fi
        step "Download NVIDIA $running (~400 MB) and hash it"
        url="https://download.nvidia.com/XFree86/Linux-x86_64/$running/NVIDIA-Linux-x86_64-$running.run"
        hash="$(nix store prefetch-file --json "$url" | jq -r .hash)"
        sed -i "/nvidiaDriver = {/,/};/{s/version = \"[^\"]*\"/version = \"$running\"/;s|sha256 = \"[^\"]*\"|sha256 = \"$hash\"|}" "$repo/flake.nix"
        ok "flake.nix: nvidiaDriver = $running $hash"
        rebuild
        gpu_setup
        ok "done: log out and back in so running apps pick up the new libs"
      }

      doctor() {
        step "Health check"
        running="$(cat /sys/module/nvidia/version 2>/dev/null || true)"
        if [ -n "$running" ]; then
          if [ "$(flake_nvidia)" = "$running" ]; then ok "NVIDIA $running matches flake.nix"; else bad "NVIDIA $running, flake.nix has $(flake_nvidia): run 'Sync NVIDIA driver'"; fi
          if [ -e "/run/opengl-driver/lib/libnvidia-glcore.so.$running" ]; then ok "/run/opengl-driver has NVIDIA $running"; else bad "/run/opengl-driver lacks NVIDIA $running: run 'GPU driver setup'"; fi
        fi
        if [ -e /run/opengl-driver ]; then ok "/run/opengl-driver present"; else bad "/run/opengl-driver missing: run 'GPU driver setup'"; fi
        if hypr; then
          errs="$(hyprctl configerrors 2>/dev/null | grep -v '^\s*$' || true)"
          if [ -z "$errs" ]; then ok "Hyprland config has no errors"; else bad "Hyprland config errors:"; printf '%s\n' "$errs"; fi
          for p in waybar swaybg hypridle; do if running "$p"; then ok "$p running"; else bad "$p not running"; fi; done
        elif command -v i3 >/dev/null; then
          if i3 -C -c "$HOME/.config/i3/config" >/dev/null 2>&1; then ok "i3 config valid"; else bad "i3 config invalid: i3 -C -c ~/.config/i3/config"; fi
        fi
        for p in dunst fcitx5; do if running "$p"; then ok "$p running"; else bad "$p not running: try 'Restart desktop services'"; fi; done
        if [ -L "$HOME/.look/config" ]; then ok "Look config (.look/config) linked to the repo"; else bad "Look config .look/config is not a symlink (Look rewrote it): copy it to dotfiles/look/config, delete it, rebuild"; fi
        failed="$(systemctl --user --failed --plain --no-legend | awk '{print $1}')"
        if [ -z "$failed" ]; then ok "no failed user services"; else bad "failed user services: $failed (journalctl --user -u <name>)"; fi
        dirty="$(git -C "$repo" status --porcelain | wc -l)"
        if [ "$dirty" = 0 ]; then ok "repo clean"; else echo "• repo has $dirty uncommitted change(s)"; fi
        recent="$(journalctl -k --since -1day --no-pager 2>/dev/null | grep -c segfault || true)"
        if [ "$recent" = 0 ]; then ok "no segfaults in the last day"; else bad "$recent segfault(s) in the last day: journalctl -k | grep segfault"; fi
      }

      # Look launcher: .deb from GitHub releases (not in Ubuntu's archive)
      look_update() {
        step "Look launcher"
        have="$(dpkg-query -W -f "\''${Version}" lookapp 2>/dev/null || true)"
        rel="$(curl -fsSL https://api.github.com/repos/kunkka19xx/look/releases/latest)"
        latest="$(jq -r .tag_name <<< "$rel")"
        latest="''${latest#v}"
        echo "installed: ''${have:-none}  latest: $latest"
        if [ "$have" = "$latest" ]; then
          ok "Look is up to date"
          return 0
        fi
        url="$(jq -r '.assets[].browser_download_url | select(endswith("_amd64.deb"))' <<< "$rel" | head -1)"
        tmp="$(mktemp -d)"
        curl -fsSLo "$tmp/look.deb" "$url"
        sudo apt install -y "$tmp/look.deb"
        rm -rf "$tmp"
        # an update can rewrite ~/.look/config in place of the repo symlink
        if [ ! -L "$HOME/.look/config" ]; then bad "Look replaced .look/config: copy new keys into dotfiles/look/config, delete it, rebuild"; fi
        pkill -x lookapp || true
        if hypr; then hyprctl dispatch exec "env LC_MEASUREMENT=en_GB.UTF-8 lookapp --hidden" >/dev/null; fi
        ok "Look $latest installed and restarted"
      }

      restart_services() {
        step "Restart desktop services"
        systemctl --user restart dunst && ok dunst
        setsid -f fcitx5 -r -d >/dev/null 2>&1 && ok fcitx5
        pkill -f '/bin/clipboard-watcher' || true
        setsid -f clipboard-watcher >/dev/null 2>&1 && ok clipboard-watcher
        if hypr; then
          # the exec-once loop in hyprland.conf starts it again
          pkill -x .waybar-wrapped || true
          ok "waybar"
          hyprctl reload >/dev/null && ok "Hyprland config reloaded"
        else
          i3-msg -q restart && ok "i3 (and its bar) restarted"
        fi
      }

      case "''${1:-}" in
        doctor) doctor ;;
        rebuild) rebuild ;;
        update) step "Update flake inputs"; cd "$repo"; nix flake update; rebuild ;;
        nvidia) nvidia_sync ;;
        gpu) gpu_setup ;;
        look) look_update ;;
        apt) step "Ubuntu packages (sudo)"; sudo apt update && sudo apt full-upgrade; nvidia_sync ;;
        services) restart_services ;;
        clean) step "Nix cleanup (weekly timer, now)"; systemctl --user start nix-cleanup.service; journalctl --user -u nix-cleanup.service -n 5 --no-pager ;;
        firmware) step "Firmware (fwupd)"; fwupdmgr refresh --force || true; fwupdmgr get-updates || true; read -rp "Install updates? [y/N] " a; [ "$a" = y ] && sudo fwupdmgr update ;;
        *) echo "usage: maint-run {doctor|rebuild|update|nvidia|gpu|look|apt|services|clean|firmware}" >&2; exit 2 ;;
      esac
    '';
  };

  # Mod+Shift+u: pick a job; it runs in a popup so sudo can ask and output stays readable
  maintMenu = pkgs.writeShellApplication {
    name = "maint-menu";
    runtimeInputs = [menu maintRun];
    text = ''
      choice="$({
        printf '󰓙  Health check\tdoctor\n'
        printf '󰑓  Rebuild (flake check + switch)\trebuild\n'
        printf '󰚰  Update flake inputs + rebuild\tupdate\n'
        printf '󰏗  Ubuntu upgrade (apt) + NVIDIA sync\tapt\n'
        printf '󰢮  Sync NVIDIA driver to flake.nix\tnvidia\n'
        printf '󰍹  GPU driver setup (sudo)\tgpu\n'
        printf '󰍉  Update Look launcher\tlook\n'
        printf '󰜉  Restart desktop services\tservices\n'
        printf '󰃢  Clean Nix store\tclean\n'
        printf '󰍛  Firmware updates\tfirmware\n'
      } | menu --dmenu --with-nth=1 --prompt='Maintenance ❯ ' --lines=10 --width=44)" || exit 0
      IFS=$'\t' read -r _ action <<< "$choice"
      [ -n "$action" ] || exit 0
      # the trailing read keeps the popup open on errors too, so the output can be read
      exec float-term --size 110x32 maint bash -c "maint-run $action; printf '\n[exit %s] Enter to close ' \$?; read -r _"
    '';
  };
in {
  home.packages = [maintRun maintMenu];
}
