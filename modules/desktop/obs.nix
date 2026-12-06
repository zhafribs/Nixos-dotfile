# OBS and Wayland/GPU capture plugins.
{
  config,
  lib,
  pkgs,
  ...
}: let
  hardware = config.my.hardware;
  # CUDA 13 supports Turing and newer. Pascal/Volta use the CPU plugin.
  cudaCapable =
    hardware.gpu
    == "nvidia"
    && builtins.elem hardware.nvidia.generation [
      "auto"
      "turing"
      "ampere"
      "ada-lovelace"
      "blackwell"
    ];

  onnxruntime-cuda = pkgs.onnxruntime.override {
    cudaSupport = true;
    inherit (pkgs) cudaPackages;
    ncclSupport = false;
    tensorrtSupport = false;
  };

  obs-backgroundremoval =
    if cudaCapable
    then
      (pkgs.obs-studio-plugins.obs-backgroundremoval.override {
        onnxruntime = onnxruntime-cuda;
      })
      .overrideAttrs (_: {
        version = "1.5.0";
        src = pkgs.fetchFromGitHub {
          owner = "occ-ai";
          repo = "obs-backgroundremoval";
          tag = "1.5.0";
          hash = "sha256-ekZMiKl68r576v/tXvu5eMgDTaE7QAaIHa+I/GqIxBA=";
        };
      })
    else pkgs.obs-studio-plugins.obs-backgroundremoval;

  obs-ai-matting = pkgs.callPackage ../../pkgs/obs-ai-matting {
    onnxruntime = onnxruntime-cuda;
  };

  obs-frackground = pkgs.callPackage ../../pkgs/obs-frackground {
    onnxruntime = onnxruntime-cuda;
  };
in {
  programs.obs-studio = {
    enable = true;
    plugins =
      (with pkgs.obs-studio-plugins; [
        wlrobs
        obs-vaapi
        obs-vkcapture
        obs-pipewire-audio-capture
      ])
      ++ [obs-backgroundremoval]
      ++ lib.optionals cudaCapable [obs-ai-matting obs-frackground];
  };

  # Keep the 2.5 h CUDA/ONNX Runtime build alive across `nh clean`/GC.
  systemd.tmpfiles.rules = lib.optionals cudaCapable [
    "L+ /nix/var/nix/gcroots/obs-cuda-ort - - - - ${onnxruntime-cuda}"
    "L+ /nix/var/nix/gcroots/obs-backgroundremoval - - - - ${obs-backgroundremoval}"
    "L+ /nix/var/nix/gcroots/obs-ai-matting - - - - ${obs-ai-matting}"
    "L+ /nix/var/nix/gcroots/obs-frackground - - - - ${obs-frackground}"
  ];
}
