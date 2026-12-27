# GameMode, MangoHud/Goverlay, and vkBasalt.
{
  config,
  lib,
  pkgs,
  ...
}: let
  vksumi = pkgs.callPackage ../../pkgs/vksumi {};
  lowLatencyLayer = pkgs.callPackage ../../pkgs/vulkan-low-latency-layer {};
in {
  config = lib.mkIf config.my.gaming.enable {
    programs.gamemode = {
      enable = true;
      settings.general.renice = 10;
    };

    # Register Vulkan implicit layers in /etc/vulkan/implicit_layer.d: Goverlay's
    # dependency check reads that path, and so does the Vulkan loader.
    environment.etc =
      {
        "vulkan/implicit_layer.d/vkBasalt.json".source = "${pkgs.vkbasalt}/share/vulkan/implicit_layer.d/vkBasalt.json";
        "vulkan/implicit_layer.d/vksumi.json".source = "${vksumi}/share/vulkan/implicit_layer.d/vksumi.json";
        "vulkan/implicit_layer.d/low_latency_layer.json".source = "${lowLatencyLayer}/share/vulkan/implicit_layer.d/low_latency_layer.json";
      }
      // lib.optionalAttrs pkgs.stdenv.hostPlatform.isx86_64 {
        "vulkan/implicit_layer.d/vkBasalt32.json".source = "${pkgs.vkbasalt}/share/vulkan/implicit_layer.d/vkBasalt32.json";
      };

    boot.kernel.sysctl."vm.max_map_count" = 2147483642;

    # Goverlay/MangoHud read Intel RAPL energy_uj for CPU power stats; sysfs
    # exposes it root-only by default and Goverlay's own udev fix cannot write
    # into NixOS's read-only /etc.
    services.udev.extraRules = ''
      ACTION=="add|change", SUBSYSTEM=="powercap", KERNEL=="intel-rapl*", RUN+="${pkgs.coreutils}/bin/chmod o+r /sys/%p/energy_uj"
    '';

    environment.systemPackages = with pkgs; [
      mangohud
      goverlay
      vkbasalt
      vksumi
      lowLatencyLayer
      qt6Packages.libqtpas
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
