{
  lib,
  appimageTools,
  fetchurl,
  runCommand,
}:

let
  pname = "artcraft-launcher";
  version = "0.20.7";

  src = fetchurl {
    url = "https://github.com/storytold/craft-launcher/releases/download/v${version}/artcraft-launcher-${version}-linux-x86_64.AppImage";
    hash = "sha256-AaRAeB1YaljFViTn6LFTbRPdxDOfHeuzltdrr3ynnEI=";
  };

  app = appimageTools.wrapType2 {
    inherit pname version src;

    extraPkgs =
      pkgs: with pkgs; [
        mesa
        libGL
        libglvnd
        vulkan-loader
        libxkbcommon
        wayland
        libX11
        fontconfig
        freetype
      ];
  };

  extracted = appimageTools.extract { inherit pname version src; };

  desktop = "ai.storyteller.artcraft-launcher.desktop";
  icon = "ai.storyteller.artcraft-launcher.png";
in
runCommand "${pname}-${version}"
  {
    meta = with lib; {
      description = "ArtCraft Launcher — install, update and launch the Craft App Suite";
      homepage = "https://getartcraft.com";
      license = licenses.asl20;
      platforms = [ "x86_64-linux" ];
      mainProgram = "artcraft-launcher";
      sourceProvenance = [ sourceTypes.binaryNativeCode ];
    };
  }
  ''
    mkdir -p $out/bin $out/share/applications $out/share/icons/hicolor/256x256/apps

    ln -s ${app}/bin/artcraft-launcher $out/bin/artcraft-launcher
    cp ${extracted}/${desktop} $out/share/applications/
    cp ${extracted}/${icon} $out/share/icons/hicolor/256x256/apps/

    sed -i "s|^Exec=.*|Exec=${app}/bin/artcraft-launcher|" $out/share/applications/${desktop}
    sed -i "s|^TryExec=.*|TryExec=${app}/bin/artcraft-launcher|" $out/share/applications/${desktop}
  ''
