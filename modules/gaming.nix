# Gaming stack: Steam, Proton-GE, MangoHud/Goverlay, GameMode, Gamescope.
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
  options.my.gaming.enable = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = "Install the Steam gaming stack.";
  };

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

    programs.gamemode = {
      enable = true;
      settings.general.renice = 10;
    };

    # Register vkBasalt as a Vulkan implicit layer. Goverlay's dependency check
    # looks in /etc/vulkan/implicit_layer.d, and the Vulkan loader reads it too.
    environment.etc =
      {
        "vulkan/implicit_layer.d/vkBasalt.json".source = "${pkgs.vkbasalt}/share/vulkan/implicit_layer.d/vkBasalt.json";
      }
      // lib.optionalAttrs pkgs.stdenv.hostPlatform.isx86_64 {
        "vulkan/implicit_layer.d/vkBasalt32.json".source = "${pkgs.vkbasalt}/share/vulkan/implicit_layer.d/vkBasalt32.json";
      };

    boot.kernel.sysctl."vm.max_map_count" = 2147483642;

    environment.systemPackages = with pkgs; [
      mangohud
      goverlay
      vkbasalt
      protonplus
      lutris
      heroic
      winetricks
      protontricks
      vulkan-tools
      mesa-demos
    ];
  };
}
