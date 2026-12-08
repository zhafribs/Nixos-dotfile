{
  stdenv,
  lib,
  fetchurl,
  dpkg,
  makeWrapper,
  perl,
  bbe,
  cups,
  ghostscript,
  which,
  gnused,
  gnugrep,
  coreutils-full,
  a2ps,
  file,
  gawk,
  autoPatchelfHook,
}: let
  driverModel = "mfcj3540dw";
  driverVersion = "3.5.0-1";
  driverPrinterDir = "opt/brother/Printers";
  driverArch = "x86_64";
  driverInfDir = "${driverPrinterDir}/${driverModel}/inf";
  driverLpDir = "${driverPrinterDir}/${driverModel}/lpd";
  driverCupsWrapper = "${driverPrinterDir}/${driverModel}/cupswrapper";
in
  stdenv.mkDerivation {
    pname = "cups-brother-${driverModel}";
    version = driverVersion;

    src = fetchurl {
      url = "https://download.brother.com/welcome/dlf105460/${driverModel}pdrv-${driverVersion}.i386.deb";
      hash = "sha256-huZ6ay7HGyeWh5puJcYh+/TRG/NgerIBYDi/utARljM=";
    };

    unpackPhase = ''
      dpkg -x $src .
    '';

    nativeBuildInputs = [
      autoPatchelfHook
      bbe
      dpkg
      makeWrapper
      perl
    ];

    buildInputs = [
      a2ps
      coreutils-full
      cups
      file
      gawk
      ghostscript
      gnugrep
      gnused
      perl
      stdenv.cc.libc
      which
    ];

    strictDeps = true;
    __structuredAttrs = true;
    dontBuild = true;

    patchPhase = ''
      WRAPPER=${driverCupsWrapper}/brother_lpdwrapper_${driverModel}

      substituteInPlace $WRAPPER \
        --replace-fail "basedir =~" "basedir = \"$out/${driverPrinterDir}/${driverModel}\"; #" \
        --replace-fail "PRINTER =~" "PRINTER = \"${driverModel}\"; #" \
        --replace-fail 'my $LPDFILTER   =$basedir."lpd/filter_".$PRINTER;' 'my $LPDFILTER   =$basedir."/lpd/filter_".$PRINTER;'

      # Keep only the PDF cupsFilter so CUPS routes PostScript and other input
      # through cups-filters' universal filter to PDF first; that reproduces
      # printing a PDF file instead of the vendor's direct PostScript path.
      substituteInPlace ${driverCupsWrapper}/brother_${driverModel}_printer_en.ppd \
        --replace-fail '*cupsFilter: "application/vnd.cups-postscript 0 brother_lpdwrapper_${driverModel}"' \
                       '*% PostScript input is converted to PDF by cups-filters (universal).'

      substituteInPlace ${driverLpDir}/filter_${driverModel} \
        --replace-fail 'PRINTER =~' 'PRINTER = "${driverModel}"; #' \
        --replace-fail "BR_PRT_PATH =~ " "BR_PRT_PATH = \"$out/${driverPrinterDir}/${driverModel}\"; #" \
        --replace-fail "my \$BRCONV=" "my \$BRCONV=\"$out/${driverLpDir}/br${driverModel}filter\"; #" \
        --replace-fail "\$PAPERINF=" "\$PAPERINF=\"$out/${driverInfDir}/paperinfij2\" ;#" \
        --replace-fail "\$IMAGABLE=" "\$IMAGABLE=\"$out/${driverInfDir}/ImagingArea\" ;#"

      files=(${driverLpDir}/${driverArch}/br${driverModel}filter ${driverLpDir}/${driverArch}/brprintconf_${driverModel})
      search="/opt/brother/Printers/"
      replace="lopt/brother/Printers/"
      for f in "''${files[@]}"; do
        bbe -e "s|$search|$replace|" "$f" -o "$f.tmp" && mv "$f.tmp" "$f"
        chmod +x "$f"
      done
    '';

    installPhase = ''
      runHook preInstall

      mkdir -p $out
      cp -rp ./opt $out/
      rm -rf $out/${driverLpDir}/i686
      ln -s $out/opt $out/lopt

      mkdir -p $out/lib/cups/filter $out/share/cups/model/Brother $out/bin

      makeWrapper $out/${driverCupsWrapper}/brother_lpdwrapper_${driverModel} \
        $out/lib/cups/filter/brother_lpdwrapper_${driverModel} \
        --prefix PATH : ${coreutils-full}/bin \
        --prefix PATH : ${gnused}/bin \
        --prefix PATH : ${gnugrep}/bin

      wrapProgram $out/${driverLpDir}/filter_${driverModel} \
        --prefix PATH : ${ghostscript}/bin \
        --prefix PATH : ${which}/bin \
        --prefix PATH : ${a2ps}/bin \
        --prefix PATH : ${file}/bin \
        --prefix PATH : ${gawk}/bin \
        --prefix PATH : ${coreutils-full}/bin \
        --prefix PATH : ${gnused}/bin \
        --prefix PATH : ${gnugrep}/bin

      ln -s $out/${driverCupsWrapper}/brother_${driverModel}_printer_en.ppd \
        $out/share/cups/model/Brother/

      makeWrapper $out/${driverLpDir}/${driverArch}/br${driverModel}filter \
        $out/${driverLpDir}/br${driverModel}filter \
        --chdir $out

      makeWrapper $out/${driverLpDir}/${driverArch}/brprintconf_${driverModel} \
        $out/${driverLpDir}/brprintconf_${driverModel} \
        --chdir $out

      ln -s $out/${driverLpDir}/brprintconf_${driverModel} \
        $out/bin/brprintconf_${driverModel}

      runHook postInstall
    '';

    meta = {
      description = "Brother MFC-J3540DW printer driver";
      downloadPage = "https://support.brother.com/g/b/downloadlist.aspx?c=id&flang=English&lang=en&os=128&prod=mfcj3540dw_eu_as_cn";
      homepage = "https://www.brother.com/";
      sourceProvenance = [lib.sourceTypes.binaryNativeCode];
      license = lib.licenses.unfree;
      platforms = ["x86_64-linux"];
    };
  }
