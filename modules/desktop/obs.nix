# OBS Studio plus the Wayland/GPU capture plugins. No AI matting or CUDA
# ONNX Runtime override; those pulled in a multi-hour local build.
{pkgs, ...}: {
  programs.obs-studio = {
    enable = true;
    plugins = with pkgs.obs-studio-plugins; [
      wlrobs
      obs-vaapi
      obs-vkcapture
      obs-pipewire-audio-capture
    ];
  };
}
