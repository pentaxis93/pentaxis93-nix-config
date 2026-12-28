# The operator's second reference collection on this machine, beside the
# library. Its readers search the text kept at /gold-reference/text and open
# the originals at /gold-reference/originals.
#
# The archive is root's in /var/lib/gold-reference, readable by the group
# gold-reference alone, and its two parts are mounted read-only under
# /gold-reference, where not even root writes without remounting them. It
# sits in the guest's /var, outside the home's backup and never in the Nix
# store. Only root adds to it, from its private staging directory (README,
# "The reference"). The readers' copy of the reference's main is kept at
# ~/.local/share/gold-reference from this node's storage, refreshed hourly
# by the account's own unit, as the library's catalogue is. The account
# works in incoming, where drawn text waits for root, and in scratch, which
# is emptied at every boot; both are the account's alone, reached through
# the group's traverse of the archive's root. The account asks for an
# import without root: `gold-reference-import-ask` opens a socket only it
# may, and a service of root's runs the import.
{ lib, pkgs, ... }:
let
  # pentaxis93-gold-reference, a private Radicle repository; its id is not a
  # secret.
  rid = "z4CFipUnJ4Rro8efS5ypuJMK9Xwrx";
  refresh = pkgs.writeShellApplication {
    name = "gold-reference-catalogue";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.git
    ];
    text = builtins.replaceStrings [ "@rid@" ] [ rid ] (
      builtins.readFile ./gold-reference/refresh-reference
    );
  };
  importProgram = pkgs.callPackage ./gold-reference/import/package.nix { };
  socket = "/run/gold-reference-import.sock";
  ask = pkgs.writeShellApplication {
    name = "gold-reference-import-ask";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.netcat
    ];
    text = builtins.replaceStrings [ "@socket@" ] [ socket ] (
      builtins.readFile ./gold-reference/gold-reference-import-ask
    );
  };
  # One asked-for run: nothing is read from the caller, and the answer is
  # the import's status, then what it printed. It is held until the import
  # ends, so a caller that goes away stops no import part way.
  serve = pkgs.writeShellScript "gold-reference-import-serve" ''
    status=0
    out=$(${lib.getExe importProgram} 2>&1) || status=$?
    printf '%s\n%s\n' "$status" "$out"
  '';
  # The bind mounts, each as the library's: a mount unit, not fstab, since
  # its source exists only after tmpfiles has run; before any user session,
  # so no session sees a mount point empty (library.nix says why).
  readOnly = part: {
    what = "/var/lib/gold-reference/${part}";
    where = "/gold-reference/${part}";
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
  };
in
{
  users.groups.gold-reference = { };
  users.users.pentaxis93.extraGroups = [ "gold-reference" ];

  systemd.tmpfiles.rules = [
    "d /var/lib/gold-reference 0750 root gold-reference -"
    "d /var/lib/gold-reference/originals 0750 root gold-reference -"
    "d /var/lib/gold-reference/text 0750 root gold-reference -"
    "d /var/lib/gold-reference/.staging 0700 root root -"
    "d /var/lib/gold-reference/incoming 0700 pentaxis93 users -"
    "D /var/lib/gold-reference/scratch 0700 pentaxis93 users -"
    "d /gold-reference 0755 root root -"
  ];

  systemd.mounts = [
    (readOnly "originals")
    (readOnly "text")
  ];

  # The tools that draw text from a PDF and recognize it from a page's image,
  # on the system's path, which the sessions' path joins; and the import,
  # which root runs once per arrival, with the command that asks it to
  # (README, "The reference").
  environment.systemPackages = [
    pkgs.poppler-utils
    (pkgs.tesseract.override { enableLanguages = [ "eng" ]; })
    importProgram
    ask
  ];

  systemd.sockets.gold-reference-import = {
    description = "The reference's import, asked for";
    wantedBy = [ "sockets.target" ];
    listenStreams = [ socket ];
    socketConfig = {
      Accept = true;
      SocketUser = "pentaxis93";
      SocketMode = "0600";
    };
  };
  systemd.services."gold-reference-import@" = {
    description = "One run of the reference's import, as asked";
    # A caller that goes away leaves no failed unit behind.
    unitConfig.CollectMode = "inactive-or-failed";
    serviceConfig = {
      ExecStart = serve;
      StandardInput = "null";
      StandardOutput = "socket";
      StandardError = "journal";
    };
  };

  systemd.user.services.gold-reference-catalogue = {
    description = "Keep the reference's readers' copy at its main";
    unitConfig = {
      ConditionUser = "pentaxis93";
      ConditionPathIsDirectory = "%h/.radicle/storage/${rid}";
    };
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${refresh}/bin/gold-reference-catalogue";
    };
  };
  systemd.user.timers.gold-reference-catalogue = {
    description = "Refresh the reference's readers' copy hourly";
    unitConfig.ConditionUser = "pentaxis93";
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBootSec = "2min";
      OnUnitActiveSec = "1h";
    };
  };
}
