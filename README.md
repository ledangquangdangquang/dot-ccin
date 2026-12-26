<h1 align="center">dot-ccin</h1>
<p align="center">
  <a href="https://nixos.org"><img src="https://img.shields.io/badge/Nix%202.35-5277C3?style=flat&logo=nixos&logoColor=white"></a>
  <a href="https://github.com/nix-community/home-manager"><img src="https://img.shields.io/badge/Home%20Manager%2025.11-4a6fa5?style=flat&logo=nixos&logoColor=white"></a>
  <a href="https://hypr.land"><img src="https://img.shields.io/badge/Hyprland%200.53-58E1FF?style=flat&logo=hyprland&logoColor=black"></a>
  <a href="https://i3wm.org"><img src="https://img.shields.io/badge/i3%204.25-1793D1?style=flat&logo=i3&logoColor=white"></a>
  <a href="https://github.com/catppuccin/catppuccin"><img src="https://img.shields.io/badge/Catppuccin%20Mocha-cba6f7?style=flat"></a>
</p>

> A keyboard-driven Hyprland + i3 rice for plain Ubuntu (no NixOS), themed Catppuccin Mocha end to end. One Nix flake + Home Manager command rebuilds the whole desktop, and dotfiles are symlinked so edits apply instantly.

![Demo: tiling, dashboard, quick settings, popups, menus, start page](assets/demo.webp)

## Highlights

- **Two sessions, same keys.** Hyprland (Wayland) and i3 (X11) share their shortcuts and scripts. Pick one at login.
- **Dashboard and quick settings** built with Quickshell: calendar, weather, system rings, lofi, tasks, sliders, and toggles, one click from the bar.
- **Homemade Rust TUIs**: clipboard history with image preview, tasks + pomodoro, lofi player, Vietnamese lunar calendar.
- **The Daily Tab.** A newspaper-style Firefox start page: Hacker News, GitHub trending, world and tech news, weather, shortcuts.
- **Focus mode.** `Mod+f` blocks feeds, videos, and games in Firefox and shows your focus time and notes instead.
- **Maintenance menu.** `Mod+Shift+u` runs health checks, rebuilds, updates, and NVIDIA driver sync.

## Screenshots

| Tiling: btop, Neovim, fastfetch | Clean |
| --- | --- |
| ![Tiled desktop](assets/desktop-busy.png) | ![Clean desktop](assets/desktop-clean.png) |
| **Dashboard** (click the clock) | **Quick settings** (click the power icon) |
| ![Dashboard](assets/dashboard.png) | ![Quick settings](assets/quick-settings.png) |
| **The Daily Tab** (Firefox start page) | **Focus mode** (`Mod+f`) |
| ![Firefox start page](assets/firefox-newtab.png) | ![Focus mode](assets/focus-mode.png) |
| **Power menu** (`Mod+x`) | **Maintenance menu** (`Mod+Shift+u`) |
| ![Power menu](assets/rofi-power.png) | ![Maintenance menu](assets/rofi-maint.png) |

### Popups

| Clipboard (`Mod+v`) | Tasks + pomodoro (`Mod+t`) | Lofi (`Mod+m`) |
| --- | --- | --- |
| ![Clipboard history](assets/clipboard.png) | ![Tasks and pomodoro](assets/pomodoro.png) | ![Lofi player](assets/lofi.png) |
| **Lunar calendar** (`Mod+c`) | **Yazi** (`Mod+e`) | **Wallpaper picker** (`Mod+p`) |
| ![Lunar calendar](assets/calendar.png) | ![Yazi](assets/yazi.png) | ![Wallpaper picker](assets/rofi-wallpaper.png) |

## Shortcuts to try first

`Mod` is the Super/Windows key. `Mod+i` lists every shortcut.

| Key | Action |
| --- | --- |
| `Mod+Return` / `` Mod+` `` | Terminal / drop-down terminal |
| `Mod+Space` / `Mod+Shift+Space` | App launcher / file search |
| `Mod+n` | Sticky note |
| `Mod+w` / `Mod+Shift+w` | Wi-Fi / Bluetooth |
| `Mod+Shift+m` / `Mod+Shift+o` | Displays / audio output |
| `F8` / `Ctrl+F8` / `Alt+F8` | Screenshot: edit / copy / read text (OCR, Vietnamese + English) |
| `Mod+Shift+F8` / `Mod+Ctrl+F8` | Record a region to mp4 / gif |
| `Mod+Shift+c` | Color picker (Hyprland) |
| `F9` / `Mod+Ctrl+c` | Night light / grayscale |

## Philosophy

- **Performance first.** A window manager instead of a full desktop environment. Wi-Fi and Bluetooth are TUIs opened on demand (the two GTK applets they replace used ~500 MB). Firefox ships with telemetry, studies, and background AI models off.
- **Simple to use.** Every action is a key. Daily tasks are one menu away. One command rebuilds the desktop.
- **No bloatware.** One small tool per job, terminal first. The Nix store is garbage-collected weekly.

## What's installed

| Category | Hyprland | i3 |
| --- | --- | --- |
| Window manager (from apt) | Hyprland | i3 + picom |
| Bar | Waybar + Quickshell dropdowns | i3status-rust |
| Launcher | Look | Rofi |
| Lock screen | hyprlock + hypridle | i3lock + xss-lock |
| Displays | kanshi profiles | xrandr |
| Screenshot / recording | grim, slurp, Satty / wf-recorder | maim, Satty / ffmpeg |

| Shared | Tools |
| --- | --- |
| Shell | Zsh + Starship, tmux (resurrect, continuum) |
| Terminal | Alacritty, Kitty |
| Editor | Neovim (LazyVim) + fuzzyvim (`Ctrl+F` file picker with preview) |
| Files | Yazi, Thunar + xarchiver |
| Browser | Firefox (Catppuccin CSS, managed extensions, own start page) |
| Menus | Rofi: power, display, audio, wallpaper, maintenance |
| Notifications | dunst (sound + volume ducking), USB and audio output alerts |
| Network | wifitui, bluetui, and a local Wi-Fi/IP web page |
| Input method | Fcitx5 + Lotus (Vietnamese) |
| Media | VLC, mpv, kew |

## Architecture

![Architecture: flake.nix → home.nix → modules/, which builds commands and links dotfiles into ~/.config](assets/architecture.svg)

Details in [docs/architecture.md](docs/architecture.md).

## Structure

```
.
├── flake.nix       # flake inputs, user, hostMain (stateVersion, machine-specific values)
├── home.nix        # minimal Home Manager entry point
├── modules/        # focused Home Manager modules
│   └── default.nix # imports all modules
├── dotfiles/       # app configs symlinked into ~/.config
├── Wallpapers/     # wallpaper assets
├── docs/           # architecture notes
├── INSTALL.md      # step-by-step install guide
├── flake.lock      # locked dependency versions
└── README.md       # this file
```

## How to use

1. **Add a package** → edit `modules/packages.nix`
2. **Add an app config** → create `dotfiles/<app>/`, then add `"<app>"` to `configApps` in `modules/dotfiles.nix`
3. **Add Home Manager logic** → create a new file under `modules/`, import it from `modules/default.nix`
4. **Apply** → `rebuild` (from any folder: `nix flake check` + switch)

Config files in `dotfiles/` are symlinked directly — edit and see changes immediately, no rebuild needed.

## Common commands

```bash
rebuild                                        # check + apply config
nix run --inputs-from . home-manager -- switch --flake ".#$USER"  # apply without the alias
nix flake check                               # validate before switching
nix fmt                                        # format Nix files
nix store gc                                   # clean /nix/store
```

## Install

See [INSTALL.md](INSTALL.md) for step-by-step setup and troubleshooting.

## Notes

- All shortcuts: `Mod+i` (see `dotfiles/i3/keyshortcuts.txt`)
- Screenshots: `bash assets/capture.sh` (Hyprland) retakes every README image and the demo video with made-up data
- Extra apps outside this config: recommended to install with Ubuntu's default tools (`apt`, App Center) to avoid conflicts
- Shell aliases: `modules/zsh.nix`
- Do not commit secrets, SSH keys, browser sessions, or generated logs
- Audio: PipeWire (PulseAudio-compatible, controlled via `pactl`/`wpctl`)
- Monitor: Hyprland switches kanshi profiles on plug/unplug (`hostMain.kanshi`). On i3, HDMI is preferred (`hostMain.xrandrLayout` in `flake.nix` turns the laptop panel off, only while `hostMain.xrandrOutput` is connected when i3 starts). HDMI unplugged mid-session and black screen → `Mod+Shift+m`, `↓`, `Enter`
- Brightness: `F6`/`F7` set 5% / 80%, media keys ±5%. Laptop panel via `brightnessctl`, external monitor via `ddcutil` (DDC/CI, needs the one-time i2c setup in [INSTALL.md](INSTALL.md#6-external-monitor-brightness-optional))
