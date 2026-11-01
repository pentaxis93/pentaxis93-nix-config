inputs:
{ lib, ... }:
{
  imports = [
    (lib.modules.importApply ../../modules/common.nix inputs)
    ../../modules/server.nix
    ../../modules/builder.nix
    ../../modules/beads.nix
    ../../modules/gascity.nix
  ];

  pentaxis93.workspace = {
    scratch = "/var/mnt/scratch";
    worktrees = "/var/mnt/worktrees";
  };
  systemd.tmpfiles.rules = [
    "d /var/mnt/scratch 0755 pentaxis93 users -"
    "d /var/mnt/worktrees 0755 pentaxis93 users -"
    # Gas City's layout: cities and checkouts in the home, and the weforge
    # city's worktrees on the bounded dataset through a link that gc init
    # keeps (the gascity-pilot spike).
    "d /var/home/pentaxis93/cities 0755 pentaxis93 users -"
    "d /var/home/pentaxis93/src 0755 pentaxis93 users -"
    "d /var/mnt/worktrees/weforge 0755 pentaxis93 users -"
    "d /var/home/pentaxis93/cities/weforge 0755 pentaxis93 users -"
    "d /var/home/pentaxis93/cities/weforge/.gc 0700 pentaxis93 users -"
    "L /var/home/pentaxis93/cities/weforge/.gc/worktrees - - - - /var/mnt/worktrees/weforge"
  ];

  networking.hostName = "babbie";
  system.stateVersion = "26.05";
}
