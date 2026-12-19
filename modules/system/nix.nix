# Nix daemon, overlays, caches, and store maintenance.
{
  config,
  artcraft,
  proton-drive,
  ...
}: {
  config = {
    nixpkgs.config.allowUnfree = true;
    # Ventoy 1.1.18 carries vendor binary blobs that nixpkgs marks insecure.
    # It is installed deliberately for USB creation/updating.
    nixpkgs.config.permittedInsecurePackages = [
      "ventoy-1.1.18"
      "ventoy-qt5-1.1.18"
    ];

    nixpkgs.overlays = [
      artcraft.overlays.default

      (final: prev: {
        # Match the package pushed by proton-drive's own Cachix workflow.
        proton-drive = proton-drive.packages.${final.stdenv.hostPlatform.system}.default;

        # localsend 1.18.0: the generated wrapper quotes the zlib path inside
        # LD_LIBRARY_PATH, so libz.so.1 is not found and the app never starts.
        # Wrap the wrapper with a correct library path in front.
        localsend = final.symlinkJoin {
          name = "localsend-${prev.localsend.version}";
          paths = [prev.localsend];
          nativeBuildInputs = [final.makeWrapper];
          postBuild = ''
            wrapProgram $out/bin/localsend_app \
              --prefix LD_LIBRARY_PATH : "${final.zlib}/lib"
          '';
        };
      })
    ];

    nix.settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      trusted-users = [
        "root"
        config.my.username
      ];

      # Nix's 64 MiB default underfills fast links.
      download-buffer-size = 268435456;

      # Noctalia shell binaries and the personal cache for locally compiled
      # packages (see flake.nix and .github/workflows/cachix.yml).
      extra-substituters = [
        "https://noctalia.cachix.org"
        "https://zhafribs.cachix.org"
      ];
      extra-trusted-public-keys = [
        "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
        "zhafribs.cachix.org-1:+F+tSZIUyRiT0Voa/nRTTpDE357As8soTg5GEQ9alGY="
      ];
    };

    # Store optimisation once a week instead of after every rebuild
    # transaction; same disk savings, faster switches.
    nix.optimise = {
      automatic = true;
      dates = "weekly";
    };

    programs.nh = {
      enable = true;
      clean = {
        enable = true;
        dates = "weekly";
        extraArgs = "--keep-since 7d --keep 3";
      };
    };

    programs.nix-ld.enable = true;
    programs.nix-index-database.comma.enable = true;
  };
}
