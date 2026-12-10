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
      proton-drive.overlays.default

      (final: prev: {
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
      auto-optimise-store = true;
      trusted-users = [
        "root"
        config.my.username
      ];

      # Prebuilt Noctalia shell binaries (see flake.nix).
      # Official NixOS CUDA cache: prebuilt CUDA/cuDNN/cuTENSOR packages.
      # zhafribs.cachix.org is deliberately absent: the OBS CUDA ONNX Runtime
      # is shared as the Google Drive tarball fetched by
      # scripts/obs-cuda-cache.sh (see README), not from Cachix.
      extra-substituters = [
        "https://noctalia.cachix.org"
        "https://cache.nixos-cuda.org"
      ];
      extra-trusted-public-keys = [
        "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
        "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="
      ];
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
