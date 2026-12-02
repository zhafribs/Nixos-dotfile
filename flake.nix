{
  description = "Portable NixOS flake — pick a CPU/GPU profile for any machine";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    nixos-hardware.url = "github:NixOS/nixos-hardware";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # ArtCraft suite (photocraft, cadcraft, deckcraft, ...): prebuilt apps,
    # packaged by the community repo with desktop entries and icons.
    artcraft = {
      url = "github:Devitek/artcraft-nixos";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Proton Drive desktop (GUI + sync engine), your own flake.
    proton-drive = {
      url = "github:zhafribs/Proton-Drive-Linux-Cli";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Noctalia desktop shell. The `cachix` branch points at the latest commit
    # that already has prebuilt binaries on the Noctalia Cachix cache.
    noctalia.url = "github:noctalia-dev/noctalia/cachix";

    # Pinned Noctalia plugin repositories (flake = false: plain source trees).
    noctalia-official-plugins = {
      url = "github:noctalia-dev/official-plugins";
      flake = false;
    };
    noctalia-community-plugins = {
      url = "github:noctalia-dev/community-plugins";
      flake = false;
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      nixos-hardware,
      home-manager,
      artcraft,
      proton-drive,
      noctalia,
      noctalia-official-plugins,
      noctalia-community-plugins,
      ...
    }:
    let
      inherit (nixpkgs) lib;

      mkHost =
        name:
        lib.nixosSystem {
          system = "x86_64-linux";
          specialArgs = { inherit nixos-hardware artcraft proton-drive; };
          modules = [
            ./hosts/${name}
            ./modules
            home-manager.nixosModules.home-manager
            noctalia.nixosModules.default
            {
              home-manager.extraSpecialArgs = {
                inherit noctalia-official-plugins noctalia-community-plugins;
              };
            }
          ];
        };

      hostDirs = lib.filterAttrs (_: type: type == "directory") (builtins.readDir ./hosts);
    in
    {
      nixosConfigurations = lib.mapAttrs' (name: _: lib.nameValuePair name (mkHost name)) hostDirs;
    };
}
