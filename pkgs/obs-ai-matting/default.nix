{
  lib,
  stdenv,
  fetchFromGitHub,
  cmake,
  pkg-config,
  autoPatchelfHook,
  obs-studio,
  onnxruntime,
  cudaPackages,
}:
stdenv.mkDerivation rec {
  pname = "obs-ai-matting";
  version = "0.2.0-unstable-2026-10-19";

  src = fetchFromGitHub {
    owner = "ale200x";
    repo = "obs-ai-matting";
    rev = "c89438674701d4c6fe565d6f40129caeb7882977";
    hash = "sha256-csvEzI9Npk9fPFxZLtD3ZeJ6/WGcsa5NLpwjnpXwtBE=";
  };

  nativeBuildInputs = [
    cmake
    pkg-config
    autoPatchelfHook
  ];
  buildInputs = [
    obs-studio
    onnxruntime
    onnxruntime.dev
    cudaPackages.cudnn
  ];

  cmakeFlags = [
    "-DSYSTEM_INSTALL=ON"
    "-DCMAKE_BUILD_TYPE=Release"
  ];

  # libobs.pc exposes .../include, while the headers live in .../include/obs.
  NIX_CFLAGS_COMPILE = "-I${obs-studio}/include/obs";

  # The plugin dlopen()s libcudnn.so.9 itself, so it has no NEEDED entry.
  runtimeDependencies = [
    cudaPackages.cudnn.lib
  ];

  appendRunpaths = [
    "${cudaPackages.cudnn.lib}/lib"
  ];

  meta = {
    description = "OBS filter: real-time RVM background matting on NVIDIA CUDA";
    homepage = "https://github.com/ale200x/obs-ai-matting";
    license = lib.licenses.gpl2Only;
    platforms = ["x86_64-linux"];
  };
}
