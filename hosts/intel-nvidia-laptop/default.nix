# HP OMEN 15-ce0xx
# CPU: Intel Core i7-7700HQ (Kaby Lake)
# GPU: Intel HD 630 + NVIDIA GTX 1050 Mobile (Pascal, Optimus, no MUX)
#
# Username comes from ../../local.nix; the hostname is per host.
{lib, ...}: {
  imports = [
    ./hardware-configuration.nix
    ./profile.nix
    ./printing.nix
  ];

  networking.hostName = "nixos-work";
  system.stateVersion = "26.11";

  my = {
    gaming.enable = true;
    compositors.niri.enable = true;

    # Sign Limine for Secure Boot. The first rebuild on the laptop enrolls
    # keys only while the firmware is in Setup Mode (clear the Secure Boot
    # keys first); later rebuilds only re-sign.
    boot.secureBoot = true;

    # Kaby Lake: Intel's legacy OpenCL runtime.
    hardware.intelComputeRuntime = "legacy";

    # GTX 1050 is Pascal: 580 is the last proprietary branch and nvidia-open
    # does not support it. Pin the generation so a regenerated profile or a
    # failed probe ("auto") cannot select the open modules or a newer branch.
    hardware.nvidia.generation = lib.mkForce "pascal";
  };

  # Kaby Lake i915 tuning (from nixos-hardware's kaby-lake profile).
  boot.kernelParams = [
    "i915.enable_guc=2"
    "i915.enable_fbc=1"
    "i915.enable_psr=2"
    # Synaptics touchpad supports SMBus/RMI4; PS/2 mode causes libinput to
    # discard fast movements as touch jumps.
    "psmouse.synaptics_intertouch=1"
  ];

  # Avahi is this host's mDNS responder; stop systemd-resolved from running
  # a second one (Avahi logs a warning about the duplicate stack).
  services.resolved.settings.Resolve.MulticastDNS = false;
}
