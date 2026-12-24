# Umbriel compositor and its portal routing.
{
  config,
  lib,
  pkgs,
  umbriel,
  ...
}: {
  options.my.compositors.umbriel.enable = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = "Enable the Umbriel Wayland compositor and its XDG portal backend.";
  };

  config = lib.mkIf config.my.compositors.umbriel.enable {
    programs.umbriel.enable = true;
    # Flake input: uses its upstream nixpkgs so the Noctalia cache matches.
    # Local patch: sloppy hover refocus after focus keybinds and layout moves.
    programs.umbriel.package =
      umbriel.packages.${pkgs.stdenv.hostPlatform.system}.default.overrideAttrs (old: {
        patches = (old.patches or []) ++ [../../patches/umbriel-sloppy-hover-focus.patch];
      });
    programs.umbriel.portalPackage =
      umbriel.packages.${pkgs.stdenv.hostPlatform.system}.xdg-desktop-portal-umbriel;

    xdg.portal.config.umbriel = {
      default = ["umbriel" "gtk"];
      "org.freedesktop.impl.portal.FileChooser" = ["luciole" "gtk"];
    };
  };
}
