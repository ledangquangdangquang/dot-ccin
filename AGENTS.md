# Repository Guidelines

## Project Structure & Module Organization

This repository manages Ubuntu dotfiles with Nix flakes and Home Manager.

The active window manager is i3. Treat `dotfiles/i3/` as the window manager configuration. A Hyprland (Wayland) session runs alongside it: `dotfiles/hypr/` (same keys, plus hyprlock/hypridle) and `dotfiles/waybar/` (port of the i3status-rust bar). Hyprland, hyprlock, hypridle and hyprpolkitagent come from apt; kanshi (monitor profiles from `hostMain.kanshi`) hyprsunset (night light), swayosd (volume/brightness OSD, `dotfiles/swayosd`) and hyprpicker (`Mod+Shift+c`) come from Nix. Shared scripts branch on `$HYPRLAND_INSTANCE_SIGNATURE` (Wayland tools: grim/slurp, wl-clipboard, swaybg via `wallpaper-set`, hyprctl); keep both branches working. This project configures supporting tools (rofi, dunst, power menu, etc.); the window manager itself is installed externally.

**App configuration priority**: Add packages to `modules/packages.nix` first. For app configuration files, create `dotfiles/<app>/` and link it via `configApps` in `modules/dotfiles.nix`. Home Manager declarative modules (e.g., `programs.rofi`, `services.dunst`) should only be used when they offer deep integration that a simple config file cannot replicate (e.g., systemd services, generated configs).

**Custom TUIs**: When a rofi menu is too limiting (multi-step or stateful UI), write a Rust TUI with `ratatui` instead (example: `modules/pomodoro/`). Layout: `modules/<name>/{Cargo.toml,Cargo.lock,src/,default.nix}`, with `default.nix` using `pkgs.rustPlatform.buildRustPackage` + `cargoLock.lockFile = ./Cargo.lock`. Cargo is not installed: run it via `nix shell --inputs-from . nixpkgs#cargo nixpkgs#rustc nixpkgs#gcc -c cargo ...` with `CARGO_TARGET_DIR` outside the repo. Use Catppuccin Mocha colors. Launch it as a floating popup with `float-term <class> <cmd>` and add the class to the floating `for_window` rule in `dotfiles/i3/config`.

- `flake.nix` defines inputs, the user-named Home Manager configuration, and shared arguments. Machine-specific values (`hostMain`: state version, xrandr layout) live here.
- `home.nix` is the minimal Home Manager entrypoint. It sets the user, home directory, state version, Catppuccin integration, and imports `./modules`.
- `modules/default.nix` is the module index. Register every new Home Manager module there.
- `modules/packages.nix` contains the shared package list. Feature-specific packages should remain in their owning module.
- `modules/dotfiles.nix` maps selected folders from `dotfiles/` into `~/.config`. Its `configApps` list is the place to register newly linked application folders.
- `modules/fcitx.nix` configures Fcitx5, the Lotus input method (`fcitx5-lotus`, config in `dotfiles/lotus/lotus.conf`; its root uinput server is installed by the one-shot sudo script `lotus-setup`), and input-method environment variables.
- Wi-Fi and Bluetooth use on-demand TUIs `wifitui` (`Mod+w`) and `bluetui` (`Mod+Shift+w`) in floating Alacritty windows (via `float-term`), bound in `dotfiles/i3/config`; no tray applets run.
- `modules/gpu.nix` gives Nix apps the NVIDIA userspace libs (`targets.genericLinux.gpu.nvidia`) from `hostMain.nvidiaDriver`; the version must equal the host driver (`/sys/module/nvidia/version`), the switch warns when Ubuntu moved it (update steps in INSTALL.md step 4).
- `modules/lock.nix` provides `lock-screen` (blurred wallpaper + Ubuntu's `/usr/bin/i3lock`), triggered by `xss-lock`.
- `modules/notifications.nix` configures dunst notification daemon, `ddc-bright` (external monitor brightness, cached I2C bus) and `system-control` (volume, brightness, night light toggle/warmer/cooler, airplane mode via rfkill, DND).
- `modules/touchpad.nix` provides `touchpad-setup` (tap to click, natural scrolling, 2-finger right click, pointer speed), run by i3.
- `modules/screenshot.nix` provides the maim + Satty screenshot workflow, `screenrec` (region to mp4/gif via wf-recorder or ffmpeg x11grab, `Mod+Shift/Ctrl+F8`, waybar REC on signal 9) and `color-pick` (hyprpicker with a format menu).
- `modules/focus.nix` provides `focus-mode` (`Mod+f`), which toggles a flag file; `modules/firefox/focus-block.js` (site list, self-check `test-focus-block.js`) watches it and sends entertainment tabs and the new tab page to `dotfiles/newtab/focus.html`.
- `modules/fuzzyvim.nix` provides the Fzf-based project/file picker.
- `modules/default-apps.nix` sets MIME defaults, Thunar prefs (xfconf), and the terminal used by Thunar/GLib (`xdg-terminal-exec` → Alacritty).
- `modules/look.nix` links Look launcher settings (`~/.look/config` → `dotfiles/look/config`; `lookapp` itself is from apt) and provides `look-toggle`/`look-nav` and `look-submap` (exec-once, follows Look's layer events), which drive the Hyprland `look` submap (Ctrl+J/K move through results while Look is open).
- `modules/maint.nix` provides `maint-menu` (`Mod+Shift+u`, i3 and Hyprland): rofi list of jobs run by `maint-run` in a `float-term` popup (health check, rebuild, flake update, apt upgrade, NVIDIA driver sync to `hostMain.nvidiaDriver`, GPU setup, Look update, restart services, Nix cleanup, firmware). Add new fixes there.
- `modules/menu-util.nix` defines the shared rofi `menu` wrapper (passed to modules as the `menu` arg); `modules/menu.nix` installs it with `menu-launcher`.
- `modules/theme.nix` generates desktop color files for all four Catppuccin flavors from the official palette (`~/.local/share/ccin-theme/<flavor>/`) and provides `theme-switch` (`Mod+Shift+p`), which copies one flavor into `~/.config/theme/` and reloads apps. alacritty, kitty, rofi, waybar, swayosd, quickshell, the Firefox new tab page (`/theme.css` for its Catppuccin option, next to Newsprint and a WebGL Balatro swirl, picked in its gear settings popover; `/balatro/` is a separate Balatro start page), dunst (drop-in), Hyprland/hyprlock (`source`), i3 (`set_from_resource` via `~/.Xresources`) and i3status-rust (`themes/current.toml`) read it; GTK, Firefox, nvim, starship, btop, bat, yazi, tmux stay Mocha.
- `modules/display.nix` provides `display-menu` (xrandr extend/duplicate/only), `popup-toggle` (second launch closes the window), `float-term` (toggling floating Alacritty popups that stay centered across monitors with different DPI), `dropterm` (`Mod+grave` drop-down terminal: Hyprland special workspace, i3 scratchpad), and writes `~/.config/i3/host.conf` from `hostMain`.
- `modules/clipboard/` (cliphist watcher + Rust TUI history), `wallpaper.nix`, `power.nix`, `pomodoro/` (Rust TUI task list), `lofi/` (mpv script + Rust TUI player), `calendar/` (Rust TUI lunar calendar), `vlc.nix`, and `yazi.nix` provide their respective commands/config.
- `dotfiles/quickshell/` (Hyprland, started by `exec-once = qs`) holds the waybar dropdowns, toggled with `qs ipc call dropdown toggle dashboard|power`; an outside click closes them (HyprlandFocusGrab). `dashboard` (clock): profile, calendar, Open-Meteo weather, CPU/RAM/GPU/disk rings, lofi, pomodoro tasks (`pomodoro-task start N`); `power`: GNOME-style quick settings (battery, screenshot/settings/lock/power actions, volume + brightness sliders, toggle tiles for Wi-Fi, Bluetooth, power profile, night light, DND, airplane, grayscale, Vietnamese input; state and toggles in `scripts/quick`). Data comes from `scripts/` (JSON). Waybar's pomodoro/lofi modules show only while active (pomodoro's `show` is the timer ticker).
- `modules/wifimanager/` runs `app.py` (nmcli web UI, `python3 test_app.py` self-check) as a user service on `127.0.0.1:8765`, opened from the WiFi link on the Firefox new tab.
- `modules/grub.nix` provides `grub-catppuccin`, a one-shot sudo script that installs the Catppuccin Mocha GRUB theme (system-level, not applied by the switch).
- `modules/gdm.nix` provides `gdm-catppuccin`, the same kind of one-shot sudo script for the login screen; re-run it after GNOME upgrades.
- `modules/tmux.nix`, `zsh.nix`, `git.nix`, `gtk.nix`, `bash.nix`, and `nix-cleanup.nix` contain their respective focused Home Manager configuration.
- `modules/firefox/` contains the Firefox Home Manager module, policies, profile settings, CSS, and related assets.
- `dotfiles/` stores application configuration directories, for example `i3/`, `rofi/`, `alacritty/`, `nvim/`, `fastfetch/`, and `yazi/`.
- `Wallpapers/` contains desktop image assets.

Keep `home.nix` minimal. Add packages, generated scripts, session variables, and application logic to a focused file under `modules/`, then import it from `modules/default.nix`. Add application-owned configuration under `dotfiles/<app>/`; if the folder should be linked, add its name to `configApps` in `modules/dotfiles.nix`.

## Build, Test, and Development Commands

- `nix flake check` validates the flake outputs.
- `nix fmt` formats Nix files with the flake formatter.
- `nix run --inputs-from . home-manager -- switch --flake ".#$USER"` applies the Home Manager configuration. The `home-manager` CLI is not installed on this system; never use bare `home-manager switch`.
- `rebuild` (alias in `modules/zsh.nix`/`bash.nix` for `maint-run rebuild`, works from any folder) stops on untracked files, then runs `nix flake check` and the switch above.

New files must be git-tracked (`git add <file>`) before `nix flake check`/switch: flakes ignore untracked files.

Run validation before switching when editing `flake.nix`, `home.nix`, or `modules/*.nix`.

Editing a file under `dotfiles/` needs no rebuild/switch: Home Manager symlinks these paths into `~/.config`, so changes apply immediately. Rebuild only when changing what's linked (`modules/dotfiles.nix`) or `modules/*.nix`/`home.nix`/`flake.nix`.

## Coding Style & Naming Conventions

Use two-space indentation in Nix files and keep attribute sets compact but readable. Prefer descriptive lower-case names for local variables, matching existing examples such as `dotfiles`, `configApps`, and `hostMain`. Keep modules focused: shell aliases belong in `modules/zsh.nix`, Git settings in `modules/git.nix`, and app-specific files in `dotfiles/<app>/`.

When adding or changing a keybinding (i3, tmux, etc.), update `dotfiles/i3/keyshortcuts.txt` (shown by `Mod+i`).

## Testing Guidelines

There is no dedicated test suite. Treat `nix flake check` and Home Manager evaluation as the main safety checks. For dotfile-only edits, verify the target application still parses the file, such as opening Kitty, Fastfetch, or Neovim after switching.

## Catppuccin Mocha Theming

This rice is centered around the Catppuccin Mocha palette. Desktop apps follow the flavor picked by `theme-switch`: in their configs, use palette names from `~/.config/theme/` (e.g. `@base`, `$lavender`, `var(surface0)`), not hex values; add new formats to `modules/theme.nix`. All themable apps (rofi, dunst, fastfetch, alacritty, kitty, etc.) should use Catppuccin Mocha colors consistently:
- `background` (#1e1e2e / `base`)
- `foreground` (#cdd6f4 / `text`)
- `red` (#f38ba8), `blue` (#89b4fa), `green` (#a6e3a1), `yellow` (#f9e2af), `mauve` (#cba6f7), `peach` (#fab387), `teal` (#94e2d5), `sapphire` (#74c7ec)
- Surfaces: `surface0` (#313244), `surface1` (#45475a), `surface2` (#585b70)
- Subtext: `subtext1` (#bac2de), `subtext0` (#a6adc8)
- `overlay0` (#6c7086), `overlay1` (#7f849c), `overlay2` (#9399b2)

When adding app themes, ensure the colors are actual Catppuccin Mocha values (not Solarized or other palettes). Rasi theme files go in `dotfiles/<app>/` and are linked via `configApps`. Dunst config is declarative in `modules/notifications.nix` using `services.dunst`.

## Commit & Pull Request Guidelines

The Git history uses short, direct commit messages such as `eza and alias update`, `firefox css fix bookmark bar`, and `foot catppuccin mocha`. Follow that style: summarize the changed area and outcome in one concise line.

Pull requests should include a brief description, any commands run, and screenshots for visible UI changes such as themes, Firefox CSS, terminal styling, or wallpapers. Mention whether the switch (`rebuild`) was tested.

## Security & Configuration Tips

Do not commit private keys, tokens, machine-specific secrets, or browser session data. Review Firefox extension backups and generated config exports before adding them. Keep username- or host-specific assumptions centralized in `flake.nix` and `home.nix`.

## Communication Style

- User has ADHD. Be extremely concise and direct.
- Skip preamble, summaries, and explanations unless explicitly asked.
- Just do the thing. One-line answers preferred.
