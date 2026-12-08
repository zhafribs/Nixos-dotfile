# Microsoft Office fonts that nixpkgs' mscorefonts does not ship:
# Calibri, Aptos and Times New Roman. User-supplied files; MS EULA applies.
{
  lib,
  stdenv,
}:
stdenv.mkDerivation {
  pname = "ms-office-fonts";
  version = "2024";

  src = ./.;

  dontBuild = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/share/fonts/truetype
    cp *.ttf $out/share/fonts/truetype/
    runHook postInstall
  '';

  meta = {
    description = "Calibri, Aptos and Times New Roman fonts";
    license = lib.licenses.unfree;
    platforms = lib.platforms.all;
  };
}
