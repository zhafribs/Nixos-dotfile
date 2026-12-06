{
  lib,
  stdenv,
  fetchurl,
  unzip,
  autoPatchelfHook,
  makeWrapper,
  zlib,
  openssl,
  icu,
}:
stdenv.mkDerivation rec {
  pname = "phonebox-agent";
  version = "0.10.13";

  src = fetchurl {
    url = "https://github.com/ersinkoc/phonebox/releases/download/v${version}/PhoneBoxAgent-${version}-linux-x64.zip";
    hash = "sha256-qxHjqWmbSBj3Meys2GeKH7Qq6qQ2S8hf2IjfFFu431g=";
  };

  nativeBuildInputs = [
    unzip
    autoPatchelfHook
    makeWrapper
  ];
  buildInputs = [
    stdenv.cc.cc.lib
    zlib
    openssl
    icu
  ];

  dontBuild = true;
  dontStrip = true;

  unpackPhase = ''
    runHook preUnpack
    unzip -q "$src"
    runHook postUnpack
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p $out/share/phonebox $out/bin
    cp -r . $out/share/phonebox/
    chmod +x $out/share/phonebox/PhoneBoxAgent
    makeWrapper $out/share/phonebox/PhoneBoxAgent $out/bin/PhoneBoxAgent \
      --chdir $out/share/phonebox \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath [stdenv.cc.cc.lib zlib openssl icu]}
    runHook postInstall
  '';

  meta = {
    description = "PhoneBox desktop agent (prebuilt release)";
    homepage = "https://github.com/ersinkoc/phonebox";
    license = lib.licenses.mit;
    platforms = ["x86_64-linux"];
    mainProgram = "PhoneBoxAgent";
  };
}
