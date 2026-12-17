# MSI home desktop
# CPU: Intel Core i5-12400F (Alder Lake, no iGPU)
# GPU: NVIDIA GeForce RTX 4060 (AD107, Ada Lovelace, 8 GB)
#
# Username comes from ../../local.nix; the hostname is per host.
{...}: {
  imports = [
    ./hardware-configuration.nix
    ./filesystems.nix
    ./profile.nix
  ];

  networking.hostName = "nixos-home";
  system.stateVersion = "26.11";

  # Kernel policy is automatic: desktop + Ada -> performance (Zen/Stable/LTS).
  my = {
    gaming.enable = true;
    compositors.niri.enable = true;
  };

  # The open module panicked in mapIterRange_IMPL via _semsurfEventCallback
  # (NVIDIA/open-gpu-kernel-modules#1691); test the proprietary module.
  hardware.nvidia.open = false;

  # Match the machine-local HDMI mode so the greeter and Umbriel use the same
  # 75 Hz refresh rate instead of switching at login.
  services.displayManager.noctalia-greeter.settings.output.refresh_rate = "HDMI-A-1:75.003";
}
