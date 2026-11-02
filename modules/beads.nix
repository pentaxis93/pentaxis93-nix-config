# The planning store on Babbie: one Dolt server whose databases are the scopes
# of the weforge city, one database per scope, each synced through a bare hub.
# The scopes belong to the city: gc names each session's and order's store, so
# nothing machine-wide names one, and the WeForge pack's bridge order syncs
# every scope to its hub and publishes the city's onto Radicle.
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
  # The name is historical: the data served the store's old checkout of
  # weforge-commons, and it does not move during the Gas City pilot.
  dataDir = "${stateDir}/weforge-commons/.beads/dolt";
  hub = "${stateDir}/hub.git";
  port = 3307;
  # Claude Code's shell snapshot keeps no exported variables but PATH, so a
  # session names itself through $CLAUDE_ENV_FILE. A session Gas City started
  # (GC_SESSION_ID set) keeps the BEADS_ACTOR gc gave it, which gc's claims
  # check against the bead's assignee.
  claudeActor = ''${pkgs.python3}/bin/python3 -c 'import json, os, socket, sys; f = os.environ.get("CLAUDE_ENV_FILE"); s = json.load(sys.stdin)["session_id"]; f and not os.environ.get("GC_SESSION_ID") and open(f, "a").write("export BEADS_ACTOR=claude-%s@%s\n" % (s[:8], socket.gethostname().split(".")[0]))' '';
in
{
  environment.systemPackages = [
    bd
    dolt
  ];

  # The hubs of the city's rigs, one bare repository each, which the bridge
  # creates on a rig's first sync. tmpfiles would create missing parents as
  # root, and a root-owned ~/.local stops Home Manager, so each is declared.
  systemd.tmpfiles.rules = map (dir: "d ${dir} 0755 pentaxis93 users -") [
    "${home}/.local"
    "${home}/.local/share"
    "${home}/.local/share/weforge"
    stateDir
    "${stateDir}/hubs"
  ];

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
        ConditionPathIsDirectory = dataDir;
      };
      # In server mode bd syncs through the server, which runs git and ssh
      # against the hub itself.
      path = [
        pkgs.git
        pkgs.openssh
      ];
      serviceConfig = {
        WorkingDirectory = dataDir;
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
  };
}
