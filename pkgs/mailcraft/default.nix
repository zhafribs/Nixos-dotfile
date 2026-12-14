# MailCraft, packaged from the upstream .deb (the AppImage runtime ignores
# --appimage-extract, so appimageTools cannot unpack it).
{
  lib,
  stdenv,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  makeWrapper,
  libxkbcommon,
  libGL,
  vulkan-loader,
  wayland,
  libx11,
  libxcursor,
  libxi,
  libxrandr,
  libxcb,
  xdg-utils,
}:
stdenv.mkDerivation rec {
  pname = "mailcraft";
  version = "0.18.0";

  src = fetchurl {
    url = "https://github.com/UCSLabs/mailcraft/releases/download/v${version}/mailcraft-${version}-linux-x86_64.deb";
    hash = "sha256-qptN+ZDhivRUV+xN9AWaylBRPSyEtmfkrPfHP5u10jE=";
  };

  nativeBuildInputs = [
    dpkg
    autoPatchelfHook
    makeWrapper
  ];

  # The binary dlopens Vulkan, Wayland and X11 at runtime, so put them on
  # LD_LIBRARY_PATH instead of relying on the host's loader path.
  buildInputs = [
    stdenv.cc.cc.lib
    libxkbcommon
    libGL
    vulkan-loader
    wayland
    libx11
    libxcursor
    libxi
    libxrandr
    libxcb
  ];

  unpackPhase = "dpkg -x $src .";

  installPhase = ''
    runHook preInstall
    mkdir -p $out
    cp -r usr/* $out/

    for bin in mailcraft mailcraft-cli; do
      wrapProgram $out/bin/$bin \
        --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath [
      stdenv.cc.cc.lib
      libxkbcommon
      libGL
      vulkan-loader
      wayland
      libx11
      libxcursor
      libxi
      libxrandr
      libxcb
    ]} \
        --prefix PATH : ${lib.makeBinPath [xdg-utils]}
    done
    runHook postInstall
  '';

  meta = {
    description = "Open-source native mail, calendar, contacts and tasks program";
    homepage = "https://mailcraft.work/";
    downloadPage = "https://github.com/UCSLabs/mailcraft/releases";
    license = lib.licenses.mit;
    sourceProvenance = [lib.sourceTypes.binaryNativeCode];
    platforms = ["x86_64-linux"];
    mainProgram = "mailcraft";
  };
}
