# Umbriel compositor and its portal routing.
{
  config,
  lib,
  ...
}: {
  options.my.compositors.umbriel.enable = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = "Enable the Umbriel Wayland compositor and its XDG portal backend.";
  };

  config = lib.mkIf config.my.compositors.umbriel.enable {
    programs.umbriel.enable = true;

    xdg.portal.config.umbriel = {
      default = ["umbriel" "gtk"];
      "org.freedesktop.impl.portal.FileChooser" = ["luciole" "gtk"];
    };
  };
}
