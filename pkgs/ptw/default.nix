{
  lib,
  writeShellApplication,
  python3,
  libreoffice,
  poppler-utils,
  kdePackages,
  home,
}: let
  python = python3.withPackages (ps: [ps.lxml]);
in
  writeShellApplication {
    name = "ptw";
    runtimeInputs = [python libreoffice poppler-utils kdePackages.kdialog];
    text = ''
      cd "${home}/Documents/PTW"
      exec ${python}/bin/python3 ./ptw.py "$@"
    '';
    meta = {
      description = "Generate weekly PTW permit packets";
      platforms = lib.platforms.linux;
    };
  }
