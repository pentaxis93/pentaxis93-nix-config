# The operator's second reference collection on this machine, beside the
# library. Its readers search the text kept at /gold-reference/text and open
# the originals at /gold-reference/originals.
#
# The archive is root's in /var/lib/gold-reference, readable by the group
# gold-reference alone, and its two parts are mounted read-only under
# /gold-reference, where not even root writes without remounting them. It
# sits in the guest's /var, outside the home's backup and never in the Nix
# store. Only root adds to it, from its private staging directory (README,
# "The reference"). The account works in incoming, where drawn text waits
# for root, and in scratch, which is emptied at every boot; both are the
# account's alone, reached through the group's traverse of the archive's root.
{ pkgs, ... }:
let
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
  # which root runs once per arrival (README, "The reference").
  environment.systemPackages = [
    pkgs.poppler-utils
    (pkgs.tesseract.override { enableLanguages = [ "eng" ]; })
    (pkgs.callPackage ./gold-reference/import/package.nix { })
  ];
}
