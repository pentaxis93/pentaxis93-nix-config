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
#
# A held directory whose owner renames a directory above it keeps its mount:
# the kernel moves the mount with it, and its held original moves beside it,
# so it stays in use under the new name until the next boot. systemd takes
# the moved mount up as the later path's, and the user manager, which
# requires the mounts, runs on. That boot must find the copy where the new
# path says, since a held directory is never copied anew. So a path may be
# declared with the earlier path of the same directory: both get a mount,
# each skipped where its own held original is absent, and the copier first
# renames the copy to the path that now exists, in either direction. Until
# that boot neither path's mount can be started anew, since neither has both
# its held original and its copy. A directory found at both paths, or with a
# copy under each name, is held at neither, since which of the two is the
# record cannot be told.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  local = config.pentaxis93.local;
  paths = config.pentaxis93.localPaths;
  earlier = config.pentaxis93.localPathsEarlier;
  held = paths ++ builtins.attrValues earlier;
  # The copier takes each pair after --, a path and then its earlier path.
  pairs = lib.concatLists (
    lib.mapAttrsToList (path: before: [
      path
      before
    ]) earlier
  );
  arguments = [ root ] ++ held ++ lib.optionals (pairs != [ ]) ([ "--" ] ++ pairs);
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

  options.pentaxis93.localPathsEarlier = lib.mkOption {
    type = lib.types.attrsOf (lib.types.strMatching "/.+[^/]");
    default = { };
    example = {
      "/var/home/pentaxis93/cities/later/.beads/dolt" = "/var/home/pentaxis93/cities/earlier/.beads/dolt";
    };
    description = ''
      For a path of pentaxis93.localPaths, the earlier path of the same
      directory: one directory under an earlier and a later name, held at
      whichever of the two exists. A directory moved by its owner's rename
      of a directory above it keeps its mount until the next boot, which
      moves its copy on the local volume to the path that exists, in either
      direction. A directory at both paths, or with a copy under each name,
      is held at neither. Remove the pair only once a boot has moved the
      copy to the later path on every machine that held the earlier one.
    '';
  };

  # On held rather than paths, so that a pair declared alone is refused by
  # the assertions rather than ignored.
  config = lib.mkIf (held != [ ]) {
    assertions = [
      {
        assertion = lib.all (path: lib.elem path paths) (builtins.attrNames earlier);
        message = "pentaxis93.localPathsEarlier pairs only paths of pentaxis93.localPaths.";
      }
      {
        assertion = lib.unique held == held;
        message = "pentaxis93.localPathsEarlier names an earlier path that is declared elsewhere, or twice.";
      }
    ];

    systemd.services.pentaxis93-local-paths = {
      description = "Copy each declared directory to the local filesystem once";
      unitConfig = {
        DefaultDependencies = false;
        RequiresMountsFor = [ local ] ++ map builtins.dirOf held;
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
        ExecStart = "${move}/bin/pentaxis93-local-paths ${lib.escapeShellArgs arguments}";
        TimeoutStartSec = "15min";
      };
    };

    # Mount units, not fstab: their sources exist only after the copy, which
    # runs after local-fs.target. Ordered before the user manager, they are
    # also unmounted only after it has stopped. Each also needs its source:
    # after a rename and before the next boot the later path has its held
    # original but its copy is still under the earlier name, so a fresh start
    # then, by a restarted user manager or a unit that needs the path, is
    # skipped rather than binding a source that is not there.
    systemd.mounts = map (path: {
      what = root + path;
      where = path;
      type = "none";
      options = "bind";
      unitConfig = {
        DefaultDependencies = false;
        ConditionPathExists = [
          "${path}.held-locally"
          (root + path)
        ];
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
    }) held;
  };
}
