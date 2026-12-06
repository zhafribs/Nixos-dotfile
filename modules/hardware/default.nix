{...}: {
  imports = [
    ./options.nix
    ./gpu.nix
    ./nvidia.nix
  ];

  # i2c-dev + udev access (uaccess and the i2c group) for DDC/CI monitors.
  hardware.i2c.enable = true;
}
