{
  description = "A very basic flake adapted for Ubuntu (Non-NixOS)";
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs?ref=nixos-unstable";
    catppuccin = {
      url = "github:catppuccin/nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = inputs @ {
    nixpkgs,
    home-manager,
    ...
  }: let
    system = "x86_64-linux";
    user = "quang";
    hostMain = {
      stateVersion = "25.11";
      # Machine-specific; written to ~/.config/i3/host.conf by modules/display.nix
      # Applied only while xrandrOutput is connected, so the only screen never gets turned off
      xrandrOutput = "HDMI-1-0";
      xrandrLayout = "--output eDP-1 --off --output HDMI-1-0 --auto";
      # Hyprland twin (~/.config/hypr/host.conf): Wayland names the HDMI port HDMI-A-1
      # NVIDIA (card2, owns HDMI) renders first; Intel-first copies every frame across GPUs (stutters below 100Hz).
      # shortcut: card numbers come from /dev/dri/by-path; if Hyprland won't start after a kernel/driver change, recheck them
      hyprHost = ''
        env = AQ_DRM_DEVICES,/dev/dri/card2:/dev/dri/card1
      '';
      # Hyprland monitor profiles (~/.config/kanshi/config): applied on HDMI plug/unplug
      kanshi = ''
        profile docked {
          output eDP-1 disable
          output HDMI-A-1 enable
        }
        profile laptop {
          output eDP-1 enable
        }
      '';
      # NVIDIA userspace for Nix GPU apps (modules/gpu.nix). MUST equal the host driver: cat /sys/module/nvidia/version
      # After Ubuntu updates the driver: set version, get sha256 with
      #   nix store prefetch-file https://download.nvidia.com/XFree86/Linux-x86_64/<version>/NVIDIA-Linux-x86_64-<version>.run
      # then rebuild and rerun: sudo "$(readlink -f ~/.nix-profile/bin/non-nixos-gpu-setup)"
      # null = no NVIDIA (Mesa only, e.g. Intel/AMD machines)
      nvidiaDriver = {
        version = "595.99.02";
        sha256 = "sha256-6HR3lYv3YwcFSTJL1a1slI66btIQ5EAFs+/4SUD24ew=";
      };
      gitName = "ledangquangdangquang";
      gitEmail = "quang.ld224113@sis.hust.edu.vn";
    };
    pkgs = import nixpkgs {
      inherit system;
      config.allowUnfree = true;
      # NVIDIA userspace libs for Nix (hostMain.nvidiaDriver): same driver/license Ubuntu already installed
      config.nvidia.acceptLicense = true;
    };

    mkHome = targetUser:
      home-manager.lib.homeManagerConfiguration {
        inherit pkgs;
        extraSpecialArgs = {
          inherit inputs hostMain;
          user = targetUser;
        };
        modules = [
          ./home.nix
        ];
      };
  in {
    formatter.${system} = pkgs.writeShellApplication {
      name = "nix-fmt";
      runtimeInputs = [pkgs.alejandra];
      text = ''
        if [ "$#" -eq 0 ]; then
          exec alejandra .
        else
          exec alejandra "$@"
        fi
      '';
    };

    homeConfigurations."${user}" = mkHome user;
  };
}
