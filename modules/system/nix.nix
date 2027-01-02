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

        # nixpkgs#607229: Python 3.14.11's Sphinx config resolves
        # html_search_scorer relative to CWD, but sphinx-hook runs from the
        # source root. Symlink Doc/tools so the docs build can find it.
        python3 =
          prev.python3
          // {
            doc = prev.python3.doc.overrideAttrs (_old: {
              preBuildSphinx = ''
                [ -e tools ] || ln -s Doc/tools tools
              '';
            });
          };

        # GNOME#878 / MR!384: fix gvfsd-fuse crashes, deadlocks, and stale mounts.
        gvfs = prev.gvfs.overrideAttrs (oldAttrs: {
          patches =
            (oldAttrs.patches or [])
            ++ [
              (prev.fetchpatch {
                name = "gvfs-878-startup-fix.patch";
                url = "https://gitlab.gnome.org/GNOME/gvfs/-/commit/44ad56ed56e48a48636358a1e950c8893ca6eb1c.patch";
                hash = "sha256-vavWXsUBnwArBhiPp729KV5LRhIgQiNBh7VJTcrFq04=";
              })
              (prev.fetchpatch {
                name = "gvfs-878-unmount-fix.patch";
                url = "https://gitlab.gnome.org/GNOME/gvfs/-/commit/3c3b25cc49dd8259d602345538385e433dec1577.patch";
                hash = "sha256-yWzL4ZM5yYMzBX33YrFR0ZFGrSYMWAAG4CCFJZevM7w=";
              })
            ];
        });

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
