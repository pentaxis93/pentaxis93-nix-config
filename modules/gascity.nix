# Gas City on weforge (the gascity-pilot change): gc, the tools its sessions
# need, and the machine-wide supervisor as an operator-managed user unit. gc is
# whatever pentaxis93.gascity.package names; the weforge-method module sets it
# to the WeForge pack's carried build. The two GC_SUPERVISOR_SYSTEMD_*
# variables are upstream's delegation contract: gc start and gc supervisor
# start drive this unit, and gc supervisor install refuses to write a unit of
# its own.
inputs:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  gc = config.pentaxis93.gascity.package;
  # gc reports usage to an address compiled into it unless told not to, and
  # the operator decided on 2026-11-22 that this machine reports none. Every
  # gc a login starts gets both opt-outs from the machine's environment, and
  # the supervisor gets them from its unit, so neither depends on the other.
  usageMetricsOff = {
    DO_NOT_TRACK = "1";
    GC_DISABLE_USAGE_METRICS = "1";
  };
  inherit (inputs.weforge-method.packages.${pkgs.stdenv.hostPlatform.system}) bd dolt;
  # One directory holding what a step's exec checks need: gc's tools; python3
  # with PyYAML, with which the gascity pack's artifact gates and task
  # conversion parse YAML; the packages other modules contribute through
  # supervisorPackages; and the system profile. A check gets gc's whitelist PATH, the directories where the
  # supervisor finds bd, gc, dolt and jq, so whatever a check runs, git
  # included, must sit in that directory. Earlier entries win a duplicate.
  supervisorPath = pkgs.symlinkJoin {
    name = "gascity-supervisor-path";
    paths = [
      gc
      bd
      dolt
      pkgs.jq
      (pkgs.python3.withPackages (p: [ p.pyyaml ]))
    ]
    ++ config.pentaxis93.gascity.supervisorPackages
    ++ [ config.system.path ];
  };
in
{
  # No default: a second build of gc here would carry its own copy of the
  # pack's Gas City patches, and two copies of a carried patch drift apart.
  options.pentaxis93.gascity.package = lib.mkOption {
    type = lib.types.package;
    description = "The gc build installed on the system and run by the supervisor's unit.";
  };

  options.pentaxis93.gascity.supervisorPackages = lib.mkOption {
    type = lib.types.listOf lib.types.package;
    default = [ ];
    description = "Packages joined into the directory where the supervisor finds gc's tools, so a step's exec checks find them on their whitelist PATH.";
  };

  config = {
    # gc requires tmux, jq, git, flock (util-linux), pgrep (procps) and lsof.
    # tmux, jq and git come with the terminal environment; the rest are listed
    # here as gc's requirements, though NixOS already carries procps and
    # util-linux.
    environment.systemPackages = [
      gc
      pkgs.lsof
      pkgs.procps
      pkgs.util-linux
    ];

    environment.variables = {
      GC_SUPERVISOR_SYSTEMD_UNIT = "gascity.service";
      GC_SUPERVISOR_SYSTEMD_SCOPE = "user";
    }
    // usageMetricsOff;

    # Not gascity-supervisor: gc treats a unit of that name, or of its
    # gascity-supervisor-* prefix, as its own, and gc supervisor uninstall
    # would stop it destructively.
    systemd.user.services.gascity = {
      description = "Gas City's machine-wide supervisor";
      unitConfig.ConditionUser = "pentaxis93";
      wantedBy = [ "default.target" ];
      # The city's agent sessions run under the supervisor; a deploy that
      # changes the unit must not take them down with it.
      restartIfChanged = false;
      stopIfChanged = false;
      serviceConfig = {
        # NixOS sets Environment=PATH on every unit, hiding environment.d's PATH.
        # Login zsh gives the supervisor, and the agent sessions it starts, the
        # SSH login environment: ~/.local/bin, the harnesses and Home Manager's
        # session variables. No module sets the planning store's variables any
        # more, and gc gives each scope's sessions their store; dropping them
        # still guards against a store named in an older environment, such as
        # a tmux seat that outlived the deploy that removed them.
        #
        # Gas City's packs validate artifacts and convert tasks with Python, so
        # python3 is the supervisor's dependency and not a tool for everyone
        # (ADR 0014). It is on the supervisor's PATH, in the directory where gc
        # finds bd, gc, dolt and jq, so its orders, sessions and exec checks get
        # it: an exec check's whitelist PATH holds only those tools' directories.
        ExecStart = "${pkgs.zsh}/bin/zsh -lc 'exec env -u BEADS_DIR -u BEADS_DOLT_SERVER_MODE -u BEADS_DOLT_SERVER_PORT PATH=${supervisorPath}/bin:$PATH ${gc}/bin/gc supervisor run'";
        KillMode = "process";
        # The kernel killing one agent for memory leaves the supervisor up.
        OOMPolicy = "continue";
        # The supervisor tells systemd it is ready, and signals again after
        # each reconcile of its cities, every 10 seconds; the signal reaches
        # systemd through the exec chain above, so the main process may send
        # it. gc's own unit is a simple unit with no watchdog.
        Type = "notify";
        NotifyAccess = "main";
        # A supervisor that hangs is otherwise seen by nothing. Ten minutes is
        # well above the longest the host's supervisor has taken from its start
        # to its cities' readiness, under three minutes.
        WatchdogSec = "10min";
        # A missed watchdog sends the signal the supervisor answers by its
        # preserve path, so one that can still answer stops with its sessions
        # kept; one that cannot is killed at the stop timeout, and its sessions
        # live because KillMode=process kills nothing else.
        WatchdogSignal = "SIGTERM";
        # A supervisor that exits cleanly by mistake would otherwise stay down;
        # gc's own unit restarts on any exit too.
        Restart = "always";
        RestartSec = "5s";
        # A duplicate supervisor that loses the API port exits 3; restarting it
        # would loop forever. gc's own unit sets the same.
        RestartPreventExitStatus = "3";
        StandardOutput = "journal";
        StandardError = "journal";
        # The lane's file. With the proxied-native lane on it holds
        # GC_BEADS_PROXIED_NATIVE=1; with the lane off it is absent or empty,
        # and the leading "-" lets the unit start without it. Only the pack's
        # main-line gc reads the variable; the release build, 1.5.1, ignores it. Nix does not
        # write it, so a deploy leaves the lane as it found it: the lane
        # changes only by editing the file and restarting the supervisor, one
        # line and a restart with no rebuild.
        EnvironmentFile = "-%h/.config/gascity/lane.env";
        Environment = lib.mapAttrsToList (name: value: "${name}=${value}") usageMetricsOff ++ [
          # The journal already keeps the supervisor's output.
          "GC_SUPERVISOR_LOG_TEE=0"
          # On SIGTERM gc drains every session unless told to preserve them;
          # with KillMode=process the tmux servers outlive a stop or restart,
          # and the supervisor re-adopts them when it starts. gc's own unit
          # sets both.
          "GC_SUPERVISOR_PRESERVE_SESSIONS_ON_SIGNAL=1"
        ];
      };
    };
  };
}
