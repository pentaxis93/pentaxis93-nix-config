inputs:
{ lib, ... }:
{
  imports = [
    (lib.modules.importApply ../../modules/common.nix inputs)
    ../../modules/server.nix
  ];

  networking.hostName = "babbie";
  system.stateVersion = "26.05";
}
