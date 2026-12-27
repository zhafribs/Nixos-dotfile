# Korthos low latency layer (vulkan-low-latency-layer), used by Goverlay.
{
  lib,
  stdenv,
  fetchFromGitHub,
  cmake,
  ninja,
  vulkan-headers,
  vulkan-loader,
  vulkan-utility-libraries,
}:
stdenv.mkDerivation (finalAttrs: {
  pname = "vulkan-low-latency-layer";
  version = "0.2.0";

  src = fetchFromGitHub {
    owner = "Korthos-Software";
    repo = "low_latency_layer";
    tag = "v${finalAttrs.version}";
    hash = "sha256-mnGAH0m19wOkWEowpcPRHXQSc6HGYW+CFYxjPF2onk4=";
  };

  nativeBuildInputs = [
    cmake
    ninja
  ];
  buildInputs = [
    vulkan-headers
    vulkan-loader
    vulkan-utility-libraries
  ];

  meta = {
    description = "Hardware-agnostic Vulkan low latency layer";
    homepage = "https://github.com/Korthos-Software/low_latency_layer";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
  };
})
