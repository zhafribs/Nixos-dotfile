# System-wide CLI and developer tools.
{pkgs, ...}: {
  environment.systemPackages = with pkgs; [
    opencode
    openssh
    git
    gh
    nodejs_22
    python3
    uv
    pnpm
    glib
    dconf
    pciutils
    usbutils
    efibootmgr
    lm_sensors
    nvtopPackages.full
    curl
    wget
    unzip
    file
    btop
    gitleaks
  ];
}
