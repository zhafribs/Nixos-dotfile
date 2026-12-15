# XDG user directories and MIME defaults.
#
# The portal mapping is already set by the NixOS niri module
# (gnome;gtk, FileChooser=gtk, Secret=gnome-keyring), so it is not repeated
# here. MIME defaults live in home/apps/mimeapps.list (owned by umbriel-settings).
{...}: {
  xdg.enable = true;

  xdg.userDirs = {
    enable = true;
    createDirectories = true;
  };
}
