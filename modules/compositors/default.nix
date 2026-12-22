# Wayland compositor modules (Umbriel and Niri enabled by default).
{...}: {
  imports = [
    ./common.nix
    ./niri.nix
    ./umbriel.nix
  ];
}
