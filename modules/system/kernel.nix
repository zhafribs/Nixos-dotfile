# Kernel policy and boot-menu fallbacks.
{
  config,
  lib,
  pkgs,
  ...
}: let
  kernelPackages = {
    lts = pkgs.linuxPackages;
    stable = pkgs.linuxPackages_latest;
    zen = pkgs.linuxPackages_zen;
  };

  kernelLabels = {
    lts = "LTS";
    stable = "Stable";
    zen = "Zen";
  };

  kernelPolicies = {
    legacy = {
      default = "lts";
      fallbacks = [];
    };
    balanced = {
      default = "stable";
      fallbacks = ["lts"];
    };
    performance = {
      default = "zen";
      fallbacks = ["stable" "lts"];
    };
  };

  policy = kernelPolicies.${config.my.kernelPolicy};
in {
  config = {
    boot.kernelPackages = kernelPackages.${policy.default};

    system.nixos.tags = lib.mkDefault [kernelLabels.${policy.default}];

    # Limine always labels the base entry "Default"; these are the named
    # fallbacks shown under each generation.
    specialisation = lib.listToAttrs (map (name:
      lib.nameValuePair kernelLabels.${name} {
        configuration = {
          system.nixos.tags = lib.mkForce [kernelLabels.${name}];
          boot.kernelPackages = lib.mkForce kernelPackages.${name};
        };
      })
    policy.fallbacks);
  };
}
