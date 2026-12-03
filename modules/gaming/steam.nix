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
in {
  config = lib.mkIf config.my.gaming.enable {
    programs.steam = {
      enable = true;

      remotePlay.openFirewall = true;
      dedicatedServer.openFirewall = false;

      gamescopeSession.enable = true;
      gamescopeSession.env = offloadEnv;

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
        extraEnv = offloadEnv;
      };
    };

    programs.gamescope.enable = true;
  };
}
