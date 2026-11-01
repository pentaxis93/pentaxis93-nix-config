# The planning store on Babbie (weforge-commons ADR 0012): one Beads store for
# the WeForge ecosystem, in a dedicated checkout of weforge-commons served by a
# Dolt server, synced through a bare hub that every machine pushes to, and
# mirrored onto Radicle by weforge-commons' own scripts/mirror_beads.py.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (pkgs.callPackage ./beads/packages.nix { }) bd dolt;
  home = config.users.users.pentaxis93.home;
  stateDir = "${home}/.local/share/weforge/beads";
  # The checkout stays on main and serves nothing else, so no branch switch or
  # clean in a working checkout can touch the database.
  checkout = "${stateDir}/weforge-commons";
  store = "${checkout}/.beads";
  hub = "${stateDir}/hub.git";
  port = 3307;
  variables = {
    BEADS_DIR = store;
    BEADS_DOLT_SERVER_MODE = "1";
    # Declares the server externally managed: bd connects to beads-dolt and
    # never starts a server of its own.
    BEADS_DOLT_SERVER_PORT = toString port;
  };
  # Claude Code's shell snapshot keeps no exported variables but PATH, so a
  # session names itself through $CLAUDE_ENV_FILE. A session Gas City started
  # (GC_SESSION_ID set) keeps the BEADS_ACTOR gc gave it, which gc's claims
  # check against the bead's assignee.
  claudeActor = ''${pkgs.python3}/bin/python3 -c 'import json, os, socket, sys; f = os.environ.get("CLAUDE_ENV_FILE"); s = json.load(sys.stdin)["session_id"]; f and not os.environ.get("GC_SESSION_ID") and open(f, "a").write("export BEADS_ACTOR=claude-%s@%s\n" % (s[:8], socket.gethostname().split(".")[0]))' '';
  mirror = command: description: {
    inherit description;
    unitConfig = {
      ConditionUser = "pentaxis93";
      ConditionPathExists = "${checkout}/scripts/mirror_beads.py";
    };
    after = [
      "beads-dolt.service"
      "radicle-node.service"
    ];
    wants = [ "beads-dolt.service" ];
    environment = variables // {
      RAD_PASSPHRASE = "";
    };
    path = [
      bd
      dolt
      pkgs.git
      pkgs.openssh
      pkgs.radicle-node
    ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.python3}/bin/python3 ${checkout}/scripts/mirror_beads.py ${command}";
    };
  };
in
{
  environment.systemPackages = [
    bd
    dolt
  ];
  environment.variables = variables;

  # Every zsh reads /etc/zshenv, including the non-interactive shells Codex runs
  # commands in, so a Codex session names itself and never shares a claim.
  # Codex thread ids are UUIDv7, whose leading digits are a timestamp shared by
  # sessions started together; the trailing ones are random.
  programs.zsh.shellInit = ''
    if [[ -n ''${CODEX_THREAD_ID:-} && -z ''${GC_SESSION_ID:-} ]]; then
      export BEADS_ACTOR="codex-''${CODEX_THREAD_ID[-8,-1]}@''${HOST%%.*}"
    fi
  '';

  pentaxis93.claudeCode.settings.hooks.SessionStart = [
    {
      matcher = "";
      hooks = [
        {
          type = "command";
          command = claudeActor;
        }
        {
          type = "command";
          command = "${bd}/bin/bd prime --hook-json";
        }
      ];
    }
  ];

  home-manager.users.pentaxis93.imports = [
    (
      { lib, ... }:
      {
        # Babbie's sessions share one Dolt server, so they are one replica.
        xdg.configFile."bd/config.yaml".text = "node_id: babbie\n";
        home.activation.codexBeadsHooks = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
          run ${pkgs.python3}/bin/python3 ${./home/codex/merge-hooks.py} ${bd}/bin/bd \
            ${lib.escapeShellArg "${home}/.codex/hooks.json"}
        '';
      }
    )
  ];

  systemd.user.services = {
    beads-dolt = {
      description = "Dolt server for the planning store";
      wantedBy = [ "default.target" ];
      unitConfig = {
        ConditionUser = "pentaxis93";
        # The cutover creates the directory before bootstrapping the store.
        ConditionPathIsDirectory = "${store}/dolt";
      };
      # In server mode bd syncs through the server, which runs git and ssh
      # against the hub itself.
      path = [
        pkgs.git
        pkgs.openssh
      ];
      serviceConfig = {
        WorkingDirectory = "${store}/dolt";
        ExecStart = "${dolt}/bin/dolt sql-server --host 127.0.0.1 --port ${toString port}";
        Restart = "on-failure";
        RestartSec = "5s";
      };
    };

    # Dolt pushes only to a bare repository that already has a branch.
    beads-hub = {
      description = "Bare git hub that every machine syncs the planning store through";
      wantedBy = [ "default.target" ];
      unitConfig.ConditionUser = "pentaxis93";
      path = [ pkgs.git ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
      };
      script = ''
        [ -d ${lib.escapeShellArg hub} ] && exit 0
        git init --bare -b main ${lib.escapeShellArg hub}
        seed=$(mktemp -d)
        trap 'rm -rf "$seed"' EXIT
        git -C "$seed" init -q -b main
        git -C "$seed" -c user.name=babbie -c user.email=babbie@localhost \
          commit -q --allow-empty -m "Start the planning hub"
        git -C "$seed" push -q ${lib.escapeShellArg hub} main
      '';
    };

    beads-sync = mirror "sync" "Sync the planning store and mirror its history onto Radicle";
    beads-export = mirror "export" "Commit the planning store's JSONL export to main on Radicle";
  };

  systemd.user.timers = {
    beads-sync = {
      description = "Sync and mirror the planning store every 10 minutes";
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnCalendar = "*:0/10";
        Persistent = true;
      };
    };
    # Five minutes past the hour, so the export never shares the checkout with
    # the sync that runs on the hour.
    beads-export = {
      description = "Publish the planning store's export hourly";
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnCalendar = "*:05";
        Persistent = true;
      };
    };
  };
}
