# Desktop entries that need to override an app's stock launcher.
{...}: {
  xdg.desktopEntries.pdf-compress = {
    name = "Compress PDF";
    genericName = "PDF compressor";
    comment = "Reduce PDF size with Ghostscript";
    exec = "pdf-compress-gui";
    icon = "application-pdf";
    terminal = false;
    categories = [
      "Utility"
      "Office"
    ];
  };
}
