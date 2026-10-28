{ lib, ... }:
{
  documentation.nixos.enable = lib.mkDefault false;
  fonts.fontconfig.enable = lib.mkDefault false;
  programs.command-not-found.enable = lib.mkDefault false;
  time.timeZone = lib.mkDefault "UTC";
}
