{
  description = "Portable NixOS flake — pick a CPU/GPU profile for any machine";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

    # Goverlay 2.1.1 is not in the 26.11 pin yet; overlay only goverlay from
    # unstable so the rest of the system stays on 26.11.
    nixpkgs-unstable = {
      url = "github:NixOS/nixpkgs/nixos-unstable";
    };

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
      # Match the NixOS/Home Manager release so Stylix release checks pass.
      url = "github:nix-community/stylix/release-26.11";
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

    # HyperX Cloud III S Wireless - Unofficial (native Linux control panel +
    # PipeWire DSP). Follows nixpkgs so its udev rules and package share the
    # system runtime.
    hyperx-cloud3s = {
      url = "github:zhafribs/HyperX-Cloud-III-S-Wireless-Unofficial";
      inputs.nixpkgs.follows = "nixpkgs";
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
              (final: _prev: let
                unstable = inputs.nixpkgs-unstable.legacyPackages.${final.stdenv.hostPlatform.system};
                # Goverlay/PasCube call 7z; expose modern 7zz under that name.
                alias7z = unstable.runCommand "7zz-7z-alias" {} ''
                  mkdir -p $out/bin
                  ln -s ${unstable._7zz}/bin/7zz $out/bin/7z
                '';
              in {
                luciole = luciole.packages.${final.stdenv.hostPlatform.system}.default;
                # Goverlay 2.1.1 reads lsfg-vk-cli healthcheck output only from
                # stdout (the CLI writes stderr) and accepts layer error text as
                # a version, so an updated lsfg-vk still shows as 2.0.0. Make
                # the downloaded CLI find libvulkan on NixOS too, and replace
                # the bundled p7zip 17.06 with 7zz.
                goverlay = (unstable.goverlay.override {p7zip = alias7z;}).overrideAttrs (old: {
                  patches = (old.patches or []) ++ [./patches/goverlay-lsfg-version.patch];
                  preFixup =
                    (old.preFixup or "")
                    + ''
                      qtWrapperArgs+=(--prefix LD_LIBRARY_PATH : ${unstable.lib.makeLibraryPath [unstable.vulkan-loader]})
                    '';
                });
              })
            ];
          }
          nix-index-database.nixosModules.default
          inputs.hyperx-cloud3s.nixosModules.default
          noctalia.nixosModules.default
          noctalia-greeter.nixosModules.default
          stylix.nixosModules.stylix
          home-manager.nixosModules.home-manager
          ({config, ...}: {
            home-manager.extraSpecialArgs = {
              inherit local noctalia noctalia-official-plugins noctalia-community-plugins;
              inherit (inputs) umbriel;
              niriSettings = inputs.niri-settings;
              hostName = config.networking.hostName;
              gpu = config.my.hardware.gpu;
              keyboardLayout = config.my.keyboardLayout;
            };
          })
        ];
      };

    mkMinimal = modules:
      lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = {inherit local;};
        inherit modules;
      };

    mkMinimalHost = name: mkMinimal [./hosts/${name}/bootstrap.nix];

    hostDirs = lib.filterAttrs (_: type: type == "directory") (builtins.readDir ./hosts);
    minimalHostDirs =
      lib.filterAttrs (
        name: _: builtins.pathExists (./hosts + "/${name}/bootstrap.nix")
      )
      hostDirs;

    nixosConfigurations =
      lib.mapAttrs' (name: _: lib.nameValuePair name (mkHost name)) hostDirs
      // lib.mapAttrs' (name: _: lib.nameValuePair "${name}-minimal" (mkMinimalHost name)) minimalHostDirs;

    system = "x86_64-linux";
    pkgs = nixpkgs.legacyPackages.${system};
    hostConfig = nixosConfigurations.intel-nvidia.config;
    hm = hostConfig.home-manager.users.${hostConfig.my.username};
    noctaliaPkg = noctalia.packages.${system}.default;
    umbrielPkg = inputs.umbriel.packages.${system}.default;
    niriRender = import ./home/niri/render.nix {
      inherit lib;
      keyboardLayout = hostConfig.my.keyboardLayout;
      gpu = hostConfig.my.hardware.gpu;
    };
    inherit
      ((import ./home/noctalia-plugins.nix {
        inherit pkgs;
        inherit (inputs) noctalia-official-plugins noctalia-community-plugins;
      }))
      localPlugins
      ;

    noctaliaConfigDir = pkgs.runCommand "noctalia-config-check-dir" {} ''
      mkdir -p $out/sessions
      cp ${hm.xdg.configFile."noctalia/config.toml".source} $out/config.toml
      cp ${pkgs.writeText "90-plugins.toml" hm.xdg.configFile."noctalia/90-plugins.toml".text} $out/90-plugins.toml
      cp ${pkgs.writeText "session-niri.toml" hm.xdg.configFile."noctalia/sessions/niri.toml".text} $out/sessions/niri.toml
      cp ${pkgs.writeText "session-umbriel.toml" hm.xdg.configFile."noctalia/sessions/umbriel.toml".text} $out/sessions/umbriel.toml
      cp ${pkgs.writeText "session-fallback.toml" hm.xdg.configFile."noctalia/sessions/.toml".text} $out/sessions/.toml
    '';

    niriConfigDir = pkgs.runCommand "niri-config-check-dir" {} ''
      mkdir -p $out
      cp ${pkgs.writeText "config.kdl" niriRender.configText} $out/config.kdl
      cp ${pkgs.writeText "binds.kdl" niriRender.binds} $out/binds.kdl
      cp ${./home/apps/niri/noctalia.kdl} $out/noctalia.kdl
      NIRI_OUTPUTS_TOML=${./home/apps/umbriel/config.d/outputs.toml} \
        NIRI_OUTPUTS_KDL=$out/outputs.kdl \
        ${pkgs.python3}/bin/python3 ${./scripts/desktop/niri-output-save} --render
    '';
  in {
    inherit nixosConfigurations;

    checks.${system} = {
      # Keep the --minimal stage-1 config evaluating in CI as modules change.
      bootstrap-config =
        (mkMinimal [
          ./hosts/intel-nvidia/hardware-configuration.nix
          ./modules/bootstrap.nix
          {
            networking.hostName = "bootstrap-check";
            system.stateVersion = "26.11";
            my = {
              inherit (local) username;
              boot.secureBoot = true;
            };
          }
        ]).config.system.build.toplevel;

      noctalia-config =
        pkgs.runCommand "check-noctalia-config" {
          nativeBuildInputs = [noctaliaPkg];
        } ''
          for desktop in niri umbriel ""; do
            if ! XDG_CURRENT_DESKTOP=$desktop noctalia config validate ${noctaliaConfigDir} >$out 2>&1; then
              cat $out
              exit 1
            fi
          done
        '';

      niri-config =
        pkgs.runCommand "check-niri-config" {
          nativeBuildInputs = [pkgs.niri];
        } ''
          if ! niri validate -c ${niriConfigDir}/config.kdl >$out 2>&1; then
            cat $out
            exit 1
          fi
        '';

      umbriel-config =
        pkgs.runCommand "check-umbriel-config" {
          nativeBuildInputs = [umbrielPkg];
        } ''
          cp -a ${./home/apps/umbriel} umbriel
          chmod -R u+w umbriel
          sed -i "s|/run/current-system/sw/share/umbriel/effects|${umbrielPkg}/share/umbriel/effects|g" umbriel/config.toml
          if ! umbriel config validate -c umbriel/config.toml >$out 2>&1; then
            cat $out
            exit 1
          fi
        '';

      noctalia-plugins =
        pkgs.runCommand "check-noctalia-plugins" {
          nativeBuildInputs = [noctaliaPkg];
        } ''
          if ! noctalia plugins lint ${localPlugins} >$out 2>&1; then
            cat $out
            exit 1
          fi
        '';
    };

    # Locally compiled packages built and pushed by .github/workflows/cachix.yml.
    packages.x86_64-linux = let
      system = "x86_64-linux";
    in {
      umbriel-settings = inputs.umbriel-settings.packages.${system}.default;
      niri-settings = inputs.niri-settings.packages.${system}.default;
      lifting-plan-calculator = lpc.packages.${system}.default;
      proton-drive = inputs.proton-drive.packages.${system}.default;
      hyperx-cloud3s = inputs.hyperx-cloud3s.packages.${system}.default;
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
