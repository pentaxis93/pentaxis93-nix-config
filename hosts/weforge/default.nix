inputs:
{
  config,
  lib,
  pkgs,
  ...
}:
{
  imports = [
    (lib.modules.importApply ../../modules/common.nix inputs)
    ../../modules/server.nix
    ../../modules/builder.nix
    ../../modules/beads.nix
    ../../modules/gascity.nix
    ../../modules/library.nix
    ../../modules/gold-reference.nix
    (lib.modules.importApply ../../modules/weforge-method.nix inputs)
    ../../modules/device-tasks.nix
    (lib.modules.importApply ../../modules/song-release.nix inputs)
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
    # keeps (the gascity-pilot spike). The link's target sits under cities/,
    # apart from the hand worktrees of the weforge repository, and L+ moves a
    # link made for an earlier target.
    "d /var/home/pentaxis93/cities 0755 pentaxis93 users -"
    "d /var/home/pentaxis93/src 0755 pentaxis93 users -"
    "d /var/mnt/worktrees/cities 0755 pentaxis93 users -"
    "d /var/mnt/worktrees/cities/weforge 0755 pentaxis93 users -"
    "d /var/home/pentaxis93/cities/weforge 0755 pentaxis93 users -"
    "d /var/home/pentaxis93/cities/weforge/.gc 0700 pentaxis93 users -"
    "L+ /var/home/pentaxis93/cities/weforge/.gc/worktrees - - - - /var/mnt/worktrees/cities/weforge"
  ];

  # The devices' recurring tasks (change device-keys). The consumer gives
  # each task its device's addresses, and the second copy its program.
  # Each key is the device's public half, committed here when the device
  # has made it; until then the task admits nobody.
  pentaxis93.deviceTasks = {
    sealing = {
      key = ./device-keys/oreb-sealing.pub;
      program = lib.getExe (pkgs.callPackage ../../modules/device-tasks/sealing/package.nix { });
    };
    second-copy.key = ./device-keys/mani-second-copy.pub;
  };

  networking.hostName = config.pentaxis93.name;
  system.stateVersion = "26.05";
}
