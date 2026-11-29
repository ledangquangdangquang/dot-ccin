{
  lib,
  hostMain,
  ...
}: let
  nvidia = hostMain.nvidiaDriver;
in
  lib.mkIf (nvidia != null) {
    # Nix ships Mesa only: without this, Nix apps that draw with the GPU (GTK4, satty, Look) show black
    # or crash whenever NVIDIA renders (Hyprland with AQ_DRM_DEVICES NVIDIA-first). The libs must match the
    # running kernel module exactly, so a driver update from Ubuntu breaks them until hostMain is bumped.
    targets.genericLinux.gpu.nvidia = {
      enable = true;
      inherit (nvidia) version sha256;
    };

    # Loud reminder on every switch when Ubuntu moved the driver on
    home.activation.checkNvidiaDriverVersion = lib.hm.dag.entryAfter ["writeBoundary"] ''
      host="$(cat /sys/module/nvidia/version 2>/dev/null || true)"
      if [ -n "$host" ] && [ "$host" != "${nvidia.version}" ]; then
        warnEcho "NVIDIA driver is $host but hostMain.nvidiaDriver.version is ${nvidia.version}: Nix GPU apps will fail. Update flake.nix (see the comment there), rebuild, rerun non-nixos-gpu-setup."
      fi
    '';
  }
