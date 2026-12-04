# Keybinds as data. Each group lives in its own file; this file renders them.
{lib}: let
  sections = builtins.concatLists [
    (import ./applications.nix {})
    (import ./noctalia.nix {})
    (import ./windows.nix {})
    (import ./columns.nix {})
    (import ./workspaces.nix {})
    (import ./screenshots.nix {})
    (import ./tools.nix {})
    (import ./system.nix {})
    (import ./hardware.nix {})
    (import ./voice.nix {})
    (import ./other.nix {})
  ];

  renderBind = key: b: "    ${key}${lib.optionalString (b ? opts) " ${b.opts}"} hotkey-overlay-title=\"${b.title}\" { ${b.action}; }";

  renderSection = s:
    "    // #\"${s.name}\"\n"
    + lib.concatStringsSep "\n" (lib.mapAttrsToList renderBind s.binds);
in ''
  binds {
  ${lib.concatStringsSep "\n\n" (map renderSection sections)}
  }
''
