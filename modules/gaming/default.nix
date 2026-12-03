# Gaming stack.
{lib, ...}: {
  imports = [
    ./steam.nix
    ./performance.nix
  ];

  options.my.gaming.enable = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = "Install the Steam gaming stack.";
  };
}
