{ lib, pkgs, ... }:
{
  pentaxis93.local = "/var/lib/pentaxis93-local";
  pentaxis93.radicle.listen = [ "192.0.2.10:8776" ];
  pentaxis93.radicle.externalAddresses = [ ];
  pentaxis93.builder = {
    enable = true;
    hostName = "builder.invalid";
    sshUser = "admin";
    keyFile = "/etc/nix/fixture-builder-key";
    # Base64 of snakeOilEd25519PublicKey in nixpkgs' nixos/tests/ssh-keys.nix
    # at locked revision 718f670e845328e9c2cecdd832835712b2cbd065 (no trailing newline).
    publicHostKey = "c3NoLWVkMjU1MTkgQUFBQUMzTnphQzFsWkRJMU5URTVBQUFBSURQUVhtRVZNVkxtZUZSeWFmS01WV2dQRGt2OC91UkJUd21jRURhdFp6TUQgc25ha2VvaWw=";
  };
  # The device tasks' consumer facts, with the check's test key in place of
  # the devices' own, whose private halves no check holds.
  pentaxis93.deviceTasks = {
    sealing = {
      key = lib.mkForce ./fixtures/device-tasks/device.pub;
      from = [
        "127.0.0.1"
        "::1"
      ];
    };
    second-copy = {
      key = lib.mkForce ./fixtures/device-tasks/device.pub;
      from = [
        "127.0.0.1"
        "::1"
      ];
      program = "${pkgs.writeShellScript "second-copy-stand-in" ''
        printf 'stand-in %s %s\n' "$1" "''${SSH_ORIGINAL_COMMAND-}"
      ''}";
    };
    # A task with no key, as each of the host's is until its device has
    # made one.
    keyless.program = "${pkgs.coreutils}/bin/true";
  };
  nixpkgs.config.permittedInsecurePackages = [ "radicle-node-1.10.3" ];
  nixpkgs.config.allowUnfreePredicate = pkg: lib.getName pkg == "bws";
}
