{
  lib,
  stdenv,
  fetchFromGitHub,
  fetchurl,
  cmake,
  pkg-config,
  autoPatchelfHook,
  obs-studio,
  onnxruntime,
  cudaPackages,
}: let
  model = fetchurl {
    url = "https://github.com/PeterL1n/RobustVideoMatting/releases/download/v1.0.0/rvm_mobilenetv3_fp16.onnx";
    hash = "sha256-ag1c5swXcCYTvlSFWYebRSHtQkz+FN3EjRrKpE1hb2Q=";
  };
in
  stdenv.mkDerivation rec {
    pname = "obs-frackground";
    version = "0.1.0-alpha.2";

    src = fetchFromGitHub {
      owner = "infectedresearch";
      repo = "obs-frackground";
      tag = "v${version}";
      hash = "sha256-gUbl3WUAvWDrpTBENmersiJCiJUtCAgWOk6LSZmBD8c=";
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

    preConfigure = ''
      mkdir -p models
      cp ${model} models/rvm_mobilenetv3_fp16.onnx
    '';

    cmakeFlags = [
      "-DCMAKE_BUILD_TYPE=Release"
      "-DONNXRUNTIME_LIBRARY=${onnxruntime}/lib/libonnxruntime.so"
    ];

    # libobs.pc exposes .../include, while the headers live in .../include/obs.
    NIX_CFLAGS_COMPILE = "-I${onnxruntime.dev}/include/onnxruntime -I${obs-studio}/include/obs";

    runtimeDependencies = [
      cudaPackages.cudnn.lib
    ];

    appendRunpaths = [
      "${cudaPackages.cudnn.lib}/lib"
    ];

    meta = {
      description = "Linux-first OBS background removal with RVM and CUDA";
      homepage = "https://github.com/infectedresearch/obs-frackground";
      license = lib.licenses.gpl3Plus;
      platforms = ["x86_64-linux"];
    };
  }
