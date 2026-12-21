# LocalSend's device name follows the NixOS hostname on every host.
{
  lib,
  pkgs,
  hostName,
  ...
}: {
  home.activation.localsendAlias = lib.hm.dag.entryAfter ["writeBoundary"] ''
    ${pkgs.python3}/bin/python3 ${../scripts/desktop/localsend-alias} ${lib.escapeShellArg hostName}
  '';
}
