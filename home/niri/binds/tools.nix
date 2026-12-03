# Niri keybinds: tools
{...}: [
  {
    name = "Tools";
    binds = {
      "Mod+Shift+O" = {
        title = "OCR region to clipboard";
        action = ''spawn-sh "ocr-grab"'';
      };
      "Mod+Shift+G" = {
        title = "Scan QR code";
        action = ''spawn-sh "qr-scan"'';
      };
      "Mod+Shift+C" = {
        title = "Pick colour";
        action = ''spawn-sh "color-pick"'';
      };
      "Mod+Shift+M" = {
        title = "Recognise playing music";
        action = ''spawn-sh "songrec-grab"'';
      };
    };
  }
]
