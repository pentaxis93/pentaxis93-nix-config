# Device tasks: a recurring task that one of the operator's devices runs
# and for which it calls this machine. Each task's key is made on its
# device and admitted here for an account of the task's own, which holds
# nothing, with `restrict`, `from=` the device's addresses and the task's
# one program as its forced command. The key so opens no shell, no
# terminal and no forwarding, and the command a device asks for is only
# ever read by that program, as its one word.
#
# A task's account and this machine's side trade files through one
# directory with two folders. `out` is written by this machine's side,
# the operator's account, and only read by the task's account. `in` is
# written by the task's account, and read and cleared by this machine's
# side, which is in the task's group for that.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.pentaxis93.deviceTasks;
  root = "/var/lib/device-tasks";
  keyText = task: lib.trim (builtins.readFile task.key);
  line =
    name: task:
    let
      key = lib.concatStringsSep " " (lib.take 2 (lib.splitString " " (keyText task)));
    in
    ''restrict,from="${lib.concatStringsSep "," task.from}",command="${task.program} ${task.exchange}" ${key} ${name}-device'';
in
{
  options.pentaxis93.deviceTasks = lib.mkOption {
    default = { };
    description = "The devices' recurring tasks, each with an account of its own that its key opens for one program.";
    type = lib.types.attrsOf (
      lib.types.submodule (
        { name, ... }:
        {
          options = {
            key = lib.mkOption {
              type = lib.types.nullOr lib.types.path;
              default = null;
              description = "The device's public key file for this task. None admits nobody.";
            };
            from = lib.mkOption {
              type = lib.types.listOf lib.types.str;
              default = [ ];
              description = "The device's tailnet addresses, the only ones the key is admitted from.";
            };
            program = lib.mkOption {
              type = lib.types.str;
              description = "Absolute path of the one program the key runs. It is given the exchange directory as its argument.";
            };
            exchange = lib.mkOption {
              type = lib.types.str;
              readOnly = true;
              default = "${root}/${name}";
              description = "The directory through which the task's account and this machine's side trade files.";
            };
          };
        }
      )
    );
  };

  config = lib.mkIf (cfg != { }) {
    # The key file and the addresses are spliced into the line, so each
    # is held to a form that can add nothing to it: a second line would
    # be a second key with no restriction.
    assertions = lib.concatLists (
      lib.mapAttrsToList (name: task: [
        {
          assertion = task.key == null || task.from != [ ];
          message = "pentaxis93.deviceTasks.${name}: a key is admitted only from the device's addresses; set from.";
        }
        {
          assertion =
            task.key == null || builtins.match "ssh-ed25519 [A-Za-z0-9+/=]+( [^\n]*)?" (keyText task) != null;
          message = "pentaxis93.deviceTasks.${name}: the key file must be one line, ssh-ed25519 and the key, with an optional comment.";
        }
        {
          assertion = lib.all (a: builtins.match "[0-9A-Fa-f.:/]+" a != null) task.from;
          message = "pentaxis93.deviceTasks.${name}: each of from must be an IPv4 or IPv6 address.";
        }
      ]) cfg
    );

    users.groups = lib.mapAttrs (_: _: { members = [ "pentaxis93" ]; }) cfg;
    # sshd runs a forced command through the account's shell, so it has
    # one; the forced command is all the shell runs.
    users.users = lib.mapAttrs (name: task: {
      isSystemUser = true;
      group = name;
      home = "/var/empty";
      shell = pkgs.bashInteractive;
      openssh.authorizedKeys.keys = lib.optional (task.key != null) (line name task);
    }) cfg;

    systemd.tmpfiles.rules = [
      "d ${root} 0755 root root -"
    ]
    ++ lib.concatLists (
      lib.mapAttrsToList (name: task: [
        "d ${task.exchange} 0750 pentaxis93 ${name} -"
        "d ${task.exchange}/out 2750 pentaxis93 ${name} -"
        "d ${task.exchange}/in 2770 ${name} ${name} -"
      ]) cfg
    );
  };
}
