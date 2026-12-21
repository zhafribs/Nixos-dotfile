{
  description = "Portable NixOS flake — pick a CPU/GPU profile for any machine";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    nixos-hardware = {
      url = "github:NixOS/nixos-hardware";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Luciole file manager (Noctalia family). Keep its own nixpkgs so the
    # Noctalia binary cache matches; the cachix branch tracks cached commits.
    luciole = {
      url = "github:noctalia-dev/luciole/cachix";
    };

    # Noctalia shell + greeter, tracking upstream's cached branches. Keep
    # their own nixpkgs so the Noctalia binary cache matches.
    noctalia = {
      url = "github:noctalia-dev/noctalia/cachix";
    };
    noctalia-greeter = {
      url = "github:noctalia-dev/noctalia-greeter/cachix";
    };

    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    stylix = {
      url = "github:nix-community/stylix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # ArtCraft suite (photocraft, cadcraft, deckcraft, ...): prebuilt apps,
    # packaged by the community repo with desktop entries and icons.
    artcraft = {
      url = "github:Devitek/artcraft-nixos";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Proton Drive desktop (GUI + sync engine), your own flake. Keeps its own
    # nixpkgs so its repo Cachix workflow matches.
    proton-drive = {
      url = "github:zhafribs/Proton-Drive-Linux-Cli";
    };

    # Lifting Plan Calculator (Tauri app), packaged by its own repo. Keeps its
    # own nixpkgs so its repo Cachix workflow matches.
    lifting-plan-calculator = {
      url = "github:zhafribs/lifting-plan-calculator";
    };

    # Umbriel Settings GUI (zhafribs fork: per-machine display overrides).
    # Keeps its own nixpkgs so its repo Cachix workflow matches.
    umbriel-settings = {
      url = "github:zhafribs/umbriel-settings";
    };

    # Umbriel compositor + portal, tracking upstream's cached branch. Keep its
    # own nixpkgs so the Noctalia binary cache matches for both packages.
    umbriel = {
      url = "github:noctalia-dev/umbriel/cachix";
    };

    # Niri Settings GUI (GTK4; full Niri config schema). Keeps its own nixpkgs
    # so its repo Cachix workflow matches.
    niri-settings = {
      url = "github:zhafribs/niri-settings";
    };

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

  outputs = inputs @ {
    self,
    nixpkgs,
    nixos-hardware,
    luciole,
    noctalia,
    noctalia-greeter,
    nix-index-database,
    home-manager,
    stylix,
    artcraft,
    proton-drive,
    noctalia-official-plugins,
    noctalia-community-plugins,
    ...
  }: let
    inherit (nixpkgs) lib;
    local = import ./local.nix;
    lpc = inputs.lifting-plan-calculator;

    mkHost = name:
      lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = {
          inherit nixos-hardware artcraft proton-drive local lpc;
          inherit (inputs) umbriel;
          umbrielSettings = inputs.umbriel-settings;
          niriSettings = inputs.niri-settings;
        };
        modules = [
          ./hosts/${name}
          ./modules
          {
            nixpkgs.overlays = [
              (final: _prev: {
                luciole = luciole.packages.${final.stdenv.hostPlatform.system}.default;
              })
            ];
          }
          nix-index-database.nixosModules.default
          noctalia.nixosModules.default
          noctalia-greeter.nixosModules.default
          stylix.nixosModules.stylix
          home-manager.nixosModules.home-manager
          ({config, ...}: {
            home-manager.extraSpecialArgs = {
              inherit local noctalia noctalia-official-plugins noctalia-community-plugins;
              inherit (inputs) umbriel;
              hostName = config.networking.hostName;
            };
          })
        ];
      };

    hostDirs = lib.filterAttrs (_: type: type == "directory") (builtins.readDir ./hosts);
  in {
    nixosConfigurations = lib.mapAttrs' (name: _: lib.nameValuePair name (mkHost name)) hostDirs;

    # Locally compiled packages built and pushed by .github/workflows/cachix.yml.
    packages.x86_64-linux = let
      system = "x86_64-linux";
    in {
      umbriel-settings = inputs.umbriel-settings.packages.${system}.default;
      niri-settings = inputs.niri-settings.packages.${system}.default;
      lifting-plan-calculator = lpc.packages.${system}.default;
      proton-drive = inputs.proton-drive.packages.${system}.default;
    };

    formatter.x86_64-linux = let
      pkgs = nixpkgs.legacyPackages.x86_64-linux;
    in
      pkgs.writeShellScriptBin "nix-fmt" ''
        if [ "$#" -eq 0 ]; then set -- .; fi
        exec ${pkgs.alejandra}/bin/alejandra "$@"
      '';

    devShells.x86_64-linux.default = nixpkgs.legacyPackages.x86_64-linux.mkShell {
      packages = with nixpkgs.legacyPackages.x86_64-linux; [
        alejandra
        statix
        deadnix
        nh
        nix-output-monitor
        glow
        gitleaks
      ];
    };
  };
}
