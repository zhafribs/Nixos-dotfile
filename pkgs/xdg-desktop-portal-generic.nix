# xdg-desktop-portal-generic 2.0.4: the nixpkgs version (1.3.0) fails to queue
# frames into PipeWire ("No buffer available from PipeWire stream"), which
# leaves RustDesk on "Connected, waiting for image...".
{
  lib,
  rustPlatform,
  fetchFromGitHub,
  pkg-config,
  pipewire,
  wayland,
  libxkbcommon,
}:

rustPlatform.buildRustPackage rec {
  pname = "xdg-desktop-portal-generic";
  version = "2.0.4";

  src = fetchFromGitHub {
    owner = "lamco-admin";
    repo = "xdg-desktop-portal-generic";
    rev = "v${version}";
    hash = "sha256-6uLv1uu9Zr1mO+7cTs3NTlBupHxxKupbb6QZhaETCok=";
  };

  cargoLock.lockFile = "${src}/Cargo.lock";

  nativeBuildInputs = [
    pkg-config
    rustPlatform.bindgenHook
  ];

  buildInputs = [
    pipewire
    wayland
    libxkbcommon
  ];

  postPatch = ''
    substituteInPlace \
      data/org.freedesktop.impl.portal.desktop.generic.service \
      data/xdg-desktop-portal-generic.service \
      --replace-fail '/usr/libexec/' '${placeholder "out"}/libexec/'
  '';

  postInstall = ''
    install -Dm644 data/generic.portal -t $out/share/xdg-desktop-portal/portals
    install -Dm644 data/org.freedesktop.impl.portal.desktop.generic.service \
      -t $out/share/dbus-1/services
    install -Dm644 data/xdg-desktop-portal-generic.service -t $out/share/systemd/user

    mkdir -p $out/libexec
    mv $out/bin/xdg-desktop-portal-generic $out/libexec/
    rmdir $out/bin
  '';

  meta = {
    description = "Generic XDG Desktop Portal backend for Wayland compositors";
    homepage = "https://github.com/lamco-admin/xdg-desktop-portal-generic";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
    mainProgram = "xdg-desktop-portal-generic";
  };
}
