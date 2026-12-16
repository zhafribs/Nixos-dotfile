# XDG user directories and MIME defaults.
#
# The portal mapping is already set by the NixOS niri module
# (gnome;gtk, FileChooser=gtk, Secret=gnome-keyring), so it is not repeated
# here. MIME defaults live in home/apps/mimeapps.list (owned by umbriel-settings).
{pkgs, ...}: {
  xdg.enable = true;

  # Breeze-Dark has no folder-projects icon; without this the Adwaita blue
  # fallback wins instead of a Breeze icon that follows the Noctalia palette.
  xdg.dataFile."icons/hicolor/scalable/places/folder-projects.svg".source = "${pkgs.kdePackages.breeze-icons}/share/icons/breeze-dark/places/64/folder-git.svg";

  xdg.userDirs = {
    enable = true;
    createDirectories = true;
  };
}
