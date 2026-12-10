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

    # Demo: `owner` makes it readable by the login user, so
    # `cat /run/secrets/demo_secret` works without sudo.
    secrets.demo_secret = {owner = config.my.username;};

    # Replace the Xs in secrets/secrets.yaml before rebuilding.
    # Tailscale auth key: root-only; tailscaled-autoconnect reads it.
    secrets.tailscale_authkey = {};
    # GitHub token: readable by the login user for gh/git.
    secrets.github_token = {owner = config.my.username;};
  };
}
