# OBS and Wayland/GPU capture plugins.
{pkgs, ...}: {
  programs.obs-studio = {
    enable = true;
    plugins =
      (with pkgs.obs-studio-plugins; [
        wlrobs
        obs-vaapi
        obs-vkcapture
        obs-pipewire-audio-capture
        obs-backgroundremoval
      ])
      ++ [
        (pkgs.callPackage ../../pkgs/live-backgroundremoval-lite {})
      ];
  };
}
