{
  stdenv,
  lib,
  fetchurl,
  dpkg,
  makeWrapper,
  autoPatchelfHook,
  sane-backends,
  bash,
  coreutils,
  gnused,
  gnugrep,
  which,
  xdg-utils,
  imagemagick,
  tesseract,
}:
stdenv.mkDerivation {
  pname = "brscan-skey";
  version = "0.3.6-0";

  src = fetchurl {
    url = "https://download.brother.com/pub/com/linux/linux/packages/brscan-skey-0.3.6-0.amd64.deb";
    hash = "sha256-JrSA50emFZLkAez5AP0i3mm8aAy4ChMOei6GZRgM83w=";
  };

  nativeBuildInputs = [
    autoPatchelfHook
    dpkg
    makeWrapper
  ];

  buildInputs = [
    sane-backends
    stdenv.cc.libc
  ];

  unpackPhase = ''
    dpkg-deb -x $src .
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p $out
    cp -rp opt $out/

    # Higher default than Brother's 100 dpi for printer-initiated scans.
    for cfg in scantofile scantoimage scantoocr; do
      substituteInPlace $out/opt/brother/scanner/brscan-skey/$cfg.config \
        --replace-fail "resolution=100" "resolution=300" || true
    done

    # Brother's script falls back to gimp; use the desktop default viewer.
    substituteInPlace $out/opt/brother/scanner/brscan-skey/script/scantoimage.sh \
      --replace-fail "APL=gimp" "APL=xdg-open" || true

    makeWrapper $out/opt/brother/scanner/brscan-skey/brscan-skey $out/bin/brscan-skey \
      --prefix PATH : ${
      lib.makeBinPath [
        bash
        coreutils
        gnused
        gnugrep
        which
        xdg-utils
        imagemagick
        tesseract
      ]
    }

    runHook postInstall
  '';

  meta = {
    description = "Brother scan-key-tool (scan from the printer's panel)";
    homepage = "https://www.brother.com/";
    sourceProvenance = [lib.sourceTypes.binaryNativeCode];
    license = lib.licenses.unfree;
    platforms = ["x86_64-linux"];
  };
}
