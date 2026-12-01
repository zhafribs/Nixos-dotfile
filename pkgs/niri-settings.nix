# PyQt6 GUI for niri: appearance/input settings, a shortcut editor, and a
# config editor with validation and automatic backups. Not in nixpkgs.
{
  lib,
  stdenv,
  fetchFromGitHub,
  python3Packages,
  makeWrapper,
  qt6,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "niri-settings";
  version = "26.09";

  src = fetchFromGitHub {
    owner = "stefonarch";
    repo = "niri-settings";
    rev = "a018163bff22bab40eab1ebee1ab9118a0143a04";
    hash = "sha256-3GcUKLxGsXu/kCGhlMCXGhd0cvN1KYlrAZNdqOyxs8U=";
  };

  nativeBuildInputs = [ makeWrapper ];

  dontBuild = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/lib/niri-settings $out/bin \
      $out/share/applications $out/share/icons/hicolor/scalable/apps \
      $out/share/niri-settings

    cp -r niri_settings.py ui translations basicsettings.kdl $out/lib/niri-settings/
    cp niri-settings.svg $out/share/icons/hicolor/scalable/apps/
    cp -r translations $out/share/niri-settings/
    install -Dm644 niri-settings.desktop $out/share/applications/niri-settings.desktop
    sed -i "s|^Exec=.*|Exec=$out/bin/niri-settings|" $out/share/applications/niri-settings.desktop

    makeWrapper ${python3Packages.python}/bin/python3 $out/bin/niri-settings \
      --add-flags "$out/lib/niri-settings/niri_settings.py" \
      --prefix PYTHONPATH : "${python3Packages.pyqt6}/${python3Packages.python.sitePackages}" \
      --prefix PYTHONPATH : "${python3Packages.pyqt6-sip}/${python3Packages.python.sitePackages}" \
      --prefix QT_PLUGIN_PATH : "${qt6.qtbase}/lib/qt-6/plugins" \
      --prefix QT_PLUGIN_PATH : "${qt6.qtwayland}/lib/qt-6/plugins" \
      --prefix XDG_DATA_DIRS : "$out/share"

    runHook postInstall
  '';

  meta = {
    description = "PyQt GUI for configuring niri, including a shortcut editor";
    homepage = "https://github.com/stefonarch/niri-settings";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
    mainProgram = "niri-settings";
  };
})
