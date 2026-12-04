# PTW generator. The project and its data stay in ~/Documents/PTW; Nix only
# provides the runtime (Python + lxml, LibreOffice, poppler, kdialog).
{
  config,
  pkgs,
  ...
}: let
  ptw = pkgs.callPackage ../pkgs/ptw {home = config.home.homeDirectory;};
in {
  home.packages = [ptw];

  xdg.desktopEntries.ptw = {
    name = "PTW Generator";
    comment = "Generate weekly permit packets from subcons.csv";
    exec = "ptw";
    icon = "x-office-document";
    terminal = false;
    categories = ["Office"];
    startupNotify = true;
  };
}
