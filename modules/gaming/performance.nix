# GameMode, MangoHud/Goverlay, and vkBasalt.
{
  config,
  lib,
  pkgs,
  ...
}: {
  config = lib.mkIf config.my.gaming.enable {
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
