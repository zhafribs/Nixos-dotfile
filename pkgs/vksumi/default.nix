# vkSumi: Vulkan color-grading layer used by Goverlay.
{
  lib,
  stdenv,
  fetchFromGitHub,
  glslang,
  meson,
  ninja,
  pkg-config,
  libx11,
  vulkan-headers,
  vulkan-loader,
}:
stdenv.mkDerivation (finalAttrs: {
  pname = "vksumi";
  version = "0.1.0";

  src = fetchFromGitHub {
    owner = "reakjra";
    repo = "vkSumi";
    tag = "v${finalAttrs.version}";
    hash = "sha256-YgEXoMvqrRytYHPrR1C82KfRxMn6EBF1J9H2Ww0ybT0=";
  };

  nativeBuildInputs = [
    glslang
    meson
    ninja
    pkg-config
  ];
  buildInputs = [
    libx11
    vulkan-headers
    vulkan-loader
  ];

  meta = {
    description = "Vulkan layer for runtime color grading on Linux";
    homepage = "https://github.com/reakjra/vkSumi";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
  };
})
