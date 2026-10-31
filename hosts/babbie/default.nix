inputs:
{ lib, ... }:
{
  imports = [
    (lib.modules.importApply ../../modules/common.nix inputs)
    ../../modules/server.nix
    ../../modules/builder.nix
    ../../modules/beads.nix
  ];

  pentaxis93.workspace = {
    scratch = "/var/mnt/scratch";
    worktrees = "/var/mnt/worktrees";
  };
  systemd.tmpfiles.rules = [
    "d /var/mnt/scratch 0755 pentaxis93 users -"
    "d /var/mnt/worktrees 0755 pentaxis93 users -"
  ];

  networking.hostName = "babbie";
  system.stateVersion = "26.05";
}
