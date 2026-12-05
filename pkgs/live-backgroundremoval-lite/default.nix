{
  lib,
  stdenv,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  obs-studio,
  qt6,
  curl,
}:
stdenv.mkDerivation rec {
  pname = "live-backgroundremoval-lite";
  version = "4.0.1";

  src = fetchurl {
    url = "https://github.com/kaito-tokyo/live-backgroundremoval-lite/releases/download/${version}/${pname}-${version}-x86_64-linux-gnu.deb";
    hash = "sha256-4E8SzzzCVSZYIzdzvQcjygY1ifAB0DZEPfKuaQP7fXM=";
  };

  nativeBuildInputs = [
    dpkg
    autoPatchelfHook
  ];
  buildInputs = [
    obs-studio
    qt6.qtbase
    curl
    stdenv.cc.cc.lib
  ];

  dontBuild = true;
  dontStrip = true;
  dontWrapQtApps = true;

  unpackPhase = ''
    runHook preUnpack
    dpkg-deb -x "$src" .
    runHook postUnpack
  '';

  installPhase = ''
    runHook preInstall
    install -Dm755 usr/local/lib/x86_64-linux-gnu/obs-plugins/live-backgroundremoval-lite.so \
      "$out/lib/obs-plugins/live-backgroundremoval-lite.so"
    mkdir -p "$out/share/obs/obs-plugins"
    cp -r usr/local/share/obs/obs-plugins/live-backgroundremoval-lite \
      "$out/share/obs/obs-plugins/"
    runHook postInstall
  '';

  meta = {
    description = "Lightweight live background removal plugin for OBS Studio";
    homepage = "https://github.com/kaito-tokyo/live-backgroundremoval-lite";
    license = lib.licenses.gpl3Only;
    platforms = ["x86_64-linux"];
    sourceProvenance = [lib.sourceTypes.binaryNativeCode];
  };
}
