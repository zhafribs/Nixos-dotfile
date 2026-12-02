# Unofficial Proton Drive desktop for Linux (GUI + Rust sync engine) from
# github.com/zhafribs/Proton-Drive-Linux-Cli, built from source.
#
# The GUI drives Proton's official CLI, which this package installs next to it
# (`$out/bin/proton-drive`); the GUI and engine find it beside themselves.
{
  lib,
  stdenv,
  fetchFromGitHub,
  fetchurl,
  rustPlatform,
  autoPatchelfHook,
  makeWrapper,
  libGL,
  libx11,
  libxcursor,
  libxi,
  libxkbcommon,
  libxrandr,
  wayland,
}:

let
  # Official Proton Drive CLI 0.9.0, linux-x64 (sha512 from upstream.lock).
  protonCli = fetchurl {
    url = "https://proton.me/download/drive/cli/0.9.0/linux-x64/proton-drive";
    hash = "sha256-T2b5hLY2EITUZWe49P1IUfQnHrn3fl0YHh7/PIozJQE=";
  };

  # winit dlopens these at runtime, so they need to be on LD_LIBRARY_PATH.
  guiLibs = [
    libGL
    libx11
    libxcursor
    libxi
    libxkbcommon
    libxrandr
    wayland
  ];
in
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "proton-drive-gui";
  version = "3.33.13";

  src = fetchFromGitHub {
    owner = "zhafribs";
    repo = "Proton-Drive-Linux-Cli";
    tag = "v0.9.0-gui3.33.13";
    hash = "sha256-8Z+paKr+0uuR8zWzTEMuqQfTjQatE3ddhVx7ezc+qyI=";
  };

  cargoLock.lockFile = "${finalAttrs.src}/Cargo.lock";

  # The repo pins a target dir for its AppImage build; let cargo use the
  # default so buildRustPackage finds the artifacts.
  postPatch = ''
    rm -f .cargo/config.toml
  '';

  # Tests pull in wgpu/kittest dev-deps and render headlessly; skip them.
  doCheck = false;

  nativeBuildInputs = [
    autoPatchelfHook
    makeWrapper
  ];

  buildInputs = guiLibs ++ [ stdenv.cc.cc.lib ];

  postInstall = ''
    install -Dm755 ${protonCli} $out/bin/proton-drive

    install -Dm644 src/io.github.zhafribs.protondrivecli.desktop \
      $out/share/applications/proton-drive.desktop
    sed -i \
      -e 's|^Exec=.*|Exec=proton-drive-gui|' \
      -e '/^X-AppImage-/d' \
      $out/share/applications/proton-drive.desktop

    install -Dm644 gui/src/icon-256.png \
      $out/share/icons/hicolor/256x256/apps/proton-drive.png
    install -Dm644 gui/src/icon-64.png \
      $out/share/icons/hicolor/64x64/apps/proton-drive.png
  '';

  postFixup = ''
    wrapProgram $out/bin/proton-drive-gui \
      --prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath guiLibs}"
  '';

  meta = {
    description = "Unofficial Proton Drive desktop for Linux (GUI + Rust sync engine)";
    homepage = "https://github.com/zhafribs/Proton-Drive-Linux-Cli";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" ];
    mainProgram = "proton-drive-gui";
  };
})
