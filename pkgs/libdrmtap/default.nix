# libdrmtap with the EGL/GLES2 detiling backend enabled.
#
# The official rustdesk-unattended-wayland .deb ships a CPU-only libdrmtap
# (no EGL in NEEDED). NVIDIA's blocklinear scanout has no CPU deswizzler, so
# the DRM consumer always failed and fell back to the portal. Build the
# library with EGL and point RustDesk's hardcoded path at it.
{
  lib,
  stdenv,
  fetchFromGitHub,
  meson,
  ninja,
  pkg-config,
  libdrm,
  libGL,
  libglvnd,
  libva,
}:
stdenv.mkDerivation {
  pname = "libdrmtap";
  version = "0.5.12";

  src = fetchFromGitHub {
    owner = "fxd0h";
    repo = "libdrmtap";
    rev = "v0.5.12";
    hash = "sha256-k/1fW97XhtK9LGJMDpyTuJ5dENIN2Z2gLNjawnwsq74=";
  };

  postPatch = ''
    substituteInPlace src/gpu_egl.c \
      --replace-fail '"libEGL.so.1"' '"${libglvnd}/lib/libEGL.so.1"' \
      --replace-fail '"libGLESv2.so.2"' '"${libglvnd}/lib/libGLESv2.so.2"'
  '';

  nativeBuildInputs = [meson ninja pkg-config];
  buildInputs = [libdrm libGL libglvnd libva];

  mesonFlags = [
    # RustDesk uses the library from its already-privileged root service.
    "-Dhelper=disabled"
    "-Degl=enabled"
  ];

  meta = {
    description = "DRM/KMS framebuffer capture library (EGL detiling enabled)";
    homepage = "https://github.com/fxd0h/libdrmtap";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
  };
}
