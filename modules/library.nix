# The operator's reference library on this machine. Its skill, in the
# operator's own pack, reads the catalogue at
# ~/.local/share/library/CATALOGUE.md and searches /library/originals.
#
# The originals are root's in /var/lib/library/originals, readable by the
# group library alone, and mounted read-only at /library/originals, where
# not even root writes without remounting it. They sit in the guest's /var, outside the home's
# backup and never in the Nix store. Only root adds a book, from the private
# staging directory beside them (README, "The library"). The catalogue is a
# copy of the library's main from this node's storage, refreshed hourly by
# the account's own unit. Nothing here needs root at run time, the account's
# wheel or kvm, or a checkout of the library. python3, which the library's
# bin/catalogue needs, is the sessions' from the supervisor's path.
{ pkgs, ... }:
let
  # pentaxis93-library, a private Radicle repository; its id is not a secret.
  rid = "z3CKpnsm2h5Vp9QC15NMWMfdTUVTS";
  epub-utils = pkgs.callPackage ./library/epub-utils.nix { };
  refresh = pkgs.writeShellApplication {
    name = "library-catalogue";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.git
    ];
    text = builtins.replaceStrings [ "@rid@" ] [ rid ] (builtins.readFile ./library/refresh-catalogue);
  };
in
{
  users.groups.library = { };
  users.users.pentaxis93.extraGroups = [ "library" ];

  systemd.tmpfiles.rules = [
    "d /var/lib/library 0750 root library -"
    "d /var/lib/library/originals 0750 root library -"
    "d /var/lib/library/.staging 0700 root root -"
    "d /library 0755 root root -"
  ];

  # A mount unit, not fstab: its source exists only after tmpfiles has run,
  # and tmpfiles runs after local-fs.target, so the unit leaves
  # local-fs.target's default ordering, which would make a cycle. systemd
  # makes the mount point itself; a tmpfiles rule for it would act on the
  # archive through the mount. The mount comes before any user session, so no
  # session sees the mount point empty.
  systemd.mounts = [
    {
      what = "/var/lib/library/originals";
      where = "/library/originals";
      type = "none";
      options = "bind,ro";
      unitConfig.DefaultDependencies = false;
      wantedBy = [ "multi-user.target" ];
      requires = [ "systemd-tmpfiles-setup.service" ];
      after = [ "systemd-tmpfiles-setup.service" ];
      before = [
        "systemd-user-sessions.service"
        "umount.target"
      ];
      conflicts = [ "umount.target" ];
    }
  ];

  # The tools the catalogue's recipe runs. terminal.nix carries most of them
  # already; listing them here keeps the library whole wherever it is imported.
  environment.systemPackages = [
    epub-utils
    pkgs.ripgrep-all
    pkgs.ripgrep
    pkgs.pandoc
    pkgs.unzip
  ];

  systemd.user.services.library-catalogue = {
    description = "Keep the library's catalogue at its main";
    unitConfig = {
      ConditionUser = "pentaxis93";
      ConditionPathIsDirectory = "%h/.radicle/storage/${rid}";
    };
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${refresh}/bin/library-catalogue";
    };
  };
  systemd.user.timers.library-catalogue = {
    description = "Refresh the library's catalogue hourly";
    unitConfig.ConditionUser = "pentaxis93";
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBootSec = "2min";
      OnUnitActiveSec = "1h";
    };
  };
}
