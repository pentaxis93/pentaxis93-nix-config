# Directories held on the local filesystem (pentaxis93.local) instead of the
# one they appear in, each bound over its own path before the operator's user
# manager starts. On a host whose /var is shared from outside, this is for
# the directories whose access cost slows everything that reads them.
#
# The first boot that declares a path copies the directory there, whole, and
# only then moves the original aside to <path>.held-locally, leaving at the
# path an empty directory only root may enter. The held original records the
# move on the path's own filesystem: from then on every boot binds the copy
# without copying again, a moved path whose copy is lost fails rather than
# being copied anew, and a configuration without the mount finds the path
# unusable instead of serving the original's stale contents. The user
# manager requires every mount, so no session starts after a failed copy or
# on a moved path whose mount failed. A path that does not exist is left
# alone, and its mount is skipped rather than failed. A path that nests with
# a held or declared one is refused, since its copy would erase that one's,
# and so is one spelled other than as it resolves.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  local = config.pentaxis93.local;
  paths = config.pentaxis93.localPaths;
  root = "${local}/paths";
  user = "user@${toString config.users.users.pentaxis93.uid}.service";
  move = pkgs.writeShellApplication {
    name = "pentaxis93-local-paths";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.findutils
      pkgs.procps
      pkgs.util-linux
    ];
    text = builtins.readFile ./local-paths.sh;
  };
in
{
  options.pentaxis93.localPaths = lib.mkOption {
    type = lib.types.listOf (lib.types.strMatching "/.+[^/]");
    default = [ ];
    description = "Absolute directories held on pentaxis93.local and bound over their own paths before the operator's user manager starts.";
  };

  config = lib.mkIf (paths != [ ]) {
    systemd.services.pentaxis93-local-paths = {
      description = "Copy each declared directory to the local filesystem once";
      unitConfig = {
        DefaultDependencies = false;
        RequiresMountsFor = [ local ] ++ map builtins.dirOf paths;
      };
      after = [
        "local-fs.target"
        "systemd-tmpfiles-setup.service"
      ];
      # Before the operator's first process, which the copy refuses to run
      # under.
      before = [
        "home-manager-pentaxis93.service"
        "umount.target"
      ];
      conflicts = [ "umount.target" ];
      # The mounts require this unit, so stopping it would unmount the paths
      # under the sessions using them; a changed unit waits for the next boot.
      restartIfChanged = false;
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStart = "${move}/bin/pentaxis93-local-paths ${lib.escapeShellArgs ([ root ] ++ paths)}";
        TimeoutStartSec = "15min";
      };
    };

    # Mount units, not fstab: their sources exist only after the copy, which
    # runs after local-fs.target. Ordered before the user manager, they are
    # also unmounted only after it has stopped.
    systemd.mounts = map (path: {
      what = root + path;
      where = path;
      type = "none";
      options = "bind";
      unitConfig = {
        DefaultDependencies = false;
        ConditionPathExists = "${path}.held-locally";
      };
      requires = [ "pentaxis93-local-paths.service" ];
      after = [ "pentaxis93-local-paths.service" ];
      before = [
        "systemd-user-sessions.service"
        user
        "umount.target"
      ];
      conflicts = [ "umount.target" ];
      requiredBy = [ user ];
      wantedBy = [ "multi-user.target" ];
    }) paths;
  };
}
