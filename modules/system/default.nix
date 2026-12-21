{...}: {
  imports = [
    ./kernel.nix
    ./boot.nix
    ./network.nix
    ./nix.nix
    ./users.nix
    ./locale.nix
    ./services.nix
    ./packages.nix
    ./power.nix
  ];
}
