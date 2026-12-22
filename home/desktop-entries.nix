# Desktop entries that need to override an app's stock launcher.
{
  lib,
  gpu,
  ...
}: {
  # ZapFast's stock entry takes the broken Intel/Wayland GL path, and the
  # Intel/XWayland workaround fails after a reboot (GLX BadConfig), so use
  # the NVIDIA launcher. See modules/desktop/apps.nix.
  xdg.desktopEntries.zapfast = lib.mkIf (gpu == "nvidia") {
    name = "ZapFast";
    genericName = "WhatsApp Client";
    comment = "A native WhatsApp client";
    exec = "zapfast-nvidia %U";
    icon = "zapfast";
    terminal = false;
    categories = [
      "Network"
      "InstantMessaging"
      "Chat"
    ];
    mimeType = [
      "x-scheme-handler/whatsapp"
      "x-scheme-handler/wa"
    ];
    settings.StartupWMClass = "zapfast";
  };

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
