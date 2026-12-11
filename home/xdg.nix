# XDG user directories and MIME defaults.
#
# The portal mapping is already set by the NixOS niri module
# (gnome;gtk, FileChooser=gtk, Secret=gnome-keyring), so it is not repeated
# here. This file only owns the user-level MIME and directory defaults.
{...}: {
  xdg.enable = true;

  xdg.userDirs = {
    enable = true;
    createDirectories = true;
  };

  xdg.mimeApps = {
    enable = true;

    associations.added = {
      "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet" = [
        "onlyoffice-desktopeditors.desktop"
        "ai.storyteller.gridcraft.desktop"
      ];
      "application/vnd.openxmlformats-officedocument.wordprocessingml.document" = [
        "onlyoffice-desktopeditors.desktop"
        "ai.storyteller.wordcraft.desktop"
      ];
    };

    defaultApplications = {
      "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet" = ["onlyoffice-desktopeditors.desktop"];
      "application/vnd.openxmlformats-officedocument.wordprocessingml.document" = ["onlyoffice-desktopeditors.desktop"];
      "audio/flac" = ["mpv.desktop"];
      "audio/mpeg" = ["mpv.desktop"];
      "audio/ogg" = ["mpv.desktop"];
      "image/gif" = ["com.interversehq.qView.desktop"];
      "image/jpeg" = ["com.interversehq.qView.desktop"];
      "image/jxl" = ["com.interversehq.qView.desktop"];
      "image/png" = ["com.interversehq.qView.desktop"];
      "image/webp" = ["com.interversehq.qView.desktop"];
      "inode/directory" = ["dev.noctalia.luciole.desktop"];
      "text/plain" = ["org.gnome.TextEditor.desktop"];
      "video/mp4" = ["mpv.desktop"];
      "video/quicktime" = ["mpv.desktop"];
      "video/webm" = ["mpv.desktop"];
      "video/x-matroska" = ["mpv.desktop"];
      "x-scheme-handler/http" = ["firefox.desktop"];
      "x-scheme-handler/https" = ["firefox.desktop"];
    };
  };
}
