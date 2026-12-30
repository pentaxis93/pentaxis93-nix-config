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
    (lib.modules.importApply ../../modules/beads.nix inputs)
    (lib.modules.importApply ../../modules/gascity.nix inputs)
    ../../modules/library.nix
    ../../modules/gold-reference.nix
    (lib.modules.importApply ../../modules/weforge-method.nix inputs)
    ../../modules/device-tasks.nix
    ../../modules/phone-file.nix
    (lib.modules.importApply ../../modules/song-release.nix inputs)
  ];

  pentaxis93.workspace = {
    scratch = "/var/mnt/scratch";
    worktrees = "/var/mnt/worktrees";
  };

  # No session on this host is offered the personal services of the
  # operator's accounts. Set for this host alone: the workstations'
  # connectors are their own. Claude Code loads no connector of its account,
  # offers no tool for its scheduled tasks or published pages, and
  # asks before it sends to a session beyond this machine, though it still
  # lists such sessions. This binds the harness, not the sign-in: a process
  # that reads it can still reach the account. A deny names a tool, so after
  # a new Claude Code version read a new session's tool list again. The
  # documented enableArtifact = false stays unset: it also takes a session's
  # scratchpad.
  pentaxis93.claudeCode.settings = {
    disableClaudeAiConnectors = true;
    deniedMcpServers = [ { serverName = "claude-artifacts"; } ];
    permissions.deny = [
      "RemoteTrigger"
      "mcp__claude-artifacts"
      "Artifact"
    ];
    isolatePeerMachines = true;
  };
  # Codex is signed in to an account of the operator's too. Its requirements
  # file pins off that account's apps and remote plugins, against any config
  # file or flag.
  environment.etc."codex/requirements.toml".text = ''
    [features]
    apps = false
    remote_plugin = false
  '';

  systemd.tmpfiles.rules = [
    "d /var/mnt/scratch 0755 pentaxis93 users -"
    "d /var/mnt/worktrees 0755 pentaxis93 users -"
    # Gas City's layout: cities and checkouts in the home, and the city's
    # worktrees on the bounded dataset through a link that gc init keeps (the
    # gascity-pilot spike). The link's target sits under cities/, apart from
    # the hand worktrees of the weforge repository, and L+ moves a link made
    # for an earlier target. The city is the operator's, named for them
    # (weforge-commons ADR 0039, change city-name). No rule names its earlier
    # path: the machine that has the city there keeps it, and a rule would
    # make it again at every boot after the move. On such a machine these
    # rules make a skeleton at the new path.
    "d /var/home/pentaxis93/cities 0755 pentaxis93 users -"
    "d /var/home/pentaxis93/src 0755 pentaxis93 users -"
    "d /var/mnt/worktrees/cities 0755 pentaxis93 users -"
    "d /var/mnt/worktrees/cities/pentaxis93 0755 pentaxis93 users -"
    "d /var/home/pentaxis93/cities/pentaxis93 0755 pentaxis93 users -"
    "d /var/home/pentaxis93/cities/pentaxis93/.gc 0700 pentaxis93 users -"
    "L+ /var/home/pentaxis93/cities/pentaxis93/.gc/worktrees - - - - /var/mnt/worktrees/cities/pentaxis93"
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
