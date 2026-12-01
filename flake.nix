{
  description = "Portable NixOS flake — HP OMEN 15-ce0xx and other machines";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixos-hardware.url = "github:NixOS/nixos-hardware";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Noctalia desktop shell. The `cachix` branch points at the latest commit
    # that already has prebuilt binaries on the Noctalia Cachix cache.
    noctalia.url = "github:noctalia-dev/noctalia/cachix";

    # ZapFast (WhatsApp client), builds from its own flake.
    zapfast.url = "github:crmne/zapfast/v0.21.3";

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
      noctalia,
      noctalia-official-plugins,
      noctalia-community-plugins,
      zapfast,
      ...
    }:
    let
      inherit (nixpkgs) lib;

      mkHost =
        name:
        lib.nixosSystem {
          system = "x86_64-linux";
          specialArgs = { inherit nixos-hardware zapfast; };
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
