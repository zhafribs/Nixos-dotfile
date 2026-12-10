# sops-nix: secrets are encrypted in the repo and decrypted at activation.
#
# Recipients live in ../../.sops.yaml. The private age key is outside the repo
# at ~/.config/sops/age/keys.txt; copy it to any other machine that should
# decrypt. Host SSH keys can be added as recipients too (see .sops.yaml).
{config, ...}: {
  sops = {
    defaultSopsFile = ../../secrets/secrets.yaml;
    defaultSopsFormat = "yaml";
    age.keyFile = "/home/${config.my.username}/.config/sops/age/keys.txt";
    # age.sshKeyPaths = ["/etc/ssh/ssh_host_ed25519_key"];

    # Secrets become /run/secrets/<name>. Add real ones here.
    secrets.example = {};

    # Non-interactive Tailscale login (optional): add `tailscale_authkey` to
    # secrets/secrets.yaml, then uncomment these and the matching lines in
    # modules/system/network.nix:
    # secrets.tailscale_authkey = {};
  };
}
