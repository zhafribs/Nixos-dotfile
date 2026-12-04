# Niri keybinds: voice
{...}: [
  {
    name = "Voice";
    binds = {
      # Grabbed from apps on purpose: games would otherwise never send it to us.
      "Alt+F4" = {
        title = "Switch mic: Discord / TeamSpeak";
        action = ''spawn-sh "mic-toggle"'';
        opts = "allow-inhibiting=false";
      };
    };
  }
]
