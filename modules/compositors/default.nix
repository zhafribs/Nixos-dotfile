# Wayland compositor modules (Umbriel enabled; Niri opt-in per host).
{...}: {
  imports = [
    ./common.nix
    ./niri.nix
    ./umbriel.nix
  ];
}
