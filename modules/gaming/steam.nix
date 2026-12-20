# Steam, Proton, and Gamescope.
#
# On hybrid laptops the nixos-hardware PRIME module provides
# `nvidia-offload`; Steam is wrapped with the same variables so the client and
# every game it launches render on the discrete GPU automatically.
{
  config,
  lib,
  pkgs,
  ...
}: let
  offloadEnv = lib.optionalAttrs config.hardware.nvidia.prime.offload.enable {
    __NV_PRIME_RENDER_OFFLOAD = "1";
    __NV_PRIME_RENDER_OFFLOAD_PROVIDER = "NVIDIA-G0";
    __GLX_VENDOR_LIBRARY_NAME = "nvidia";
    __VK_LAYER_NV_optimus = "NVIDIA_only";
  };

  # Proton-CachyOS SLR and Proton 10 already handle Wayland/WoW64. Set
  # PROTON_USE_WAYLAND/PROTON_USE_WOW64 per game only when a title needs them.
  protonEnv = {
    WINEPIPEWIRE_RT = "1";
  };
in {
  config = lib.mkIf config.my.gaming.enable {
    programs.steam = {
      enable = true;

      remotePlay.openFirewall = true;
      dedicatedServer.openFirewall = false;
      localNetworkGameTransfers.openFirewall = true;

      # Gaming Mode session disabled for now; Steam itself stays enabled.
      gamescopeSession.enable = false;
      gamescopeSession.env = offloadEnv // protonEnv;

      # Proton-GE and Proton-CachyOS (SLR) appear in Steam's compatibility
      # drop-down. nixpkgs picks the x86_64/aarch64 build for the system.
      extraCompatPackages = [pkgs.proton-ge-bin pkgs.proton-cachyos-bin];

      # Available inside Steam's FHS sandbox for launch options such as
      # `mangohud %command%` and `gamemoderun %command%`.
      extraPackages = with pkgs; [
        mangohud
        gamemode
        gamescope
        vkbasalt
      ];

      package = pkgs.steam.override {
        extraEnv = offloadEnv // protonEnv;
      };
    };

    programs.gamescope.enable = true;

    # Steam Controller udev rules; harmless without one.
    hardware.steam-hardware.enable = true;

    # Game library drive: any partition labelled "games" mounts where Steam
    # and udisks expect it. No UUID, nofail + automount so hosts without the
    # drive still boot.
    fileSystems."/run/media/${config.my.username}/games" = {
      label = "games";
      fsType = "auto";
      options = ["nofail" "x-systemd.automount" "x-systemd.device-timeout=5"];
    };
    systemd.tmpfiles.rules = [
      "d /run/media/${config.my.username}/games 0755 root root -"
    ];
  };
}
