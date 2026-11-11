# The planning store on Babbie: the weforge city's scopes, each a database bd
# serves through its own proxied Dolt server under the scope's .beads/dolt, and
# each published through a bare hub. The scopes belong to the city: gc names
# each session's and order's store, so nothing machine-wide names one, and the
# WeForge pack's bridge order publishes every scope to its hub and the city's
# onto Radicle.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (pkgs.callPackage ./beads/packages.nix { }) bd dolt;
  codexMerge = pkgs.callPackage ./home/codex/package.nix { };
  home = config.users.users.pentaxis93.home;
  stateDir = "${home}/.local/share/weforge/beads";
  hub = "${stateDir}/hub.git";
  # Claude Code's shell snapshot keeps no exported variables but PATH, so a
  # session names itself through $CLAUDE_ENV_FILE. A session Gas City started
  # (GC_SESSION_ID set) keeps the BEADS_ACTOR gc gave it, which gc's claims
  # check against the bead's assignee.
  claudeActor = pkgs.writeShellScript "claude-actor" ''
    input=$(${pkgs.coreutils}/bin/cat)
    [ -n "''${CLAUDE_ENV_FILE-}" ] && [ -z "''${GC_SESSION_ID-}" ] || exit 0
    id=$(printf '%s' "$input" | ${pkgs.jq}/bin/jq -er '.session_id[:8]') || exit 0
    [ -n "$id" ] || exit 0
    host=$(${pkgs.coreutils}/bin/uname -n); host=''${host%%.*}
    printf 'export BEADS_ACTOR=claude-%s@%s\n' "$id" "$host" >> "$CLAUDE_ENV_FILE"
  '';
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
        # Every scope on Babbie is the machine's one replica of it. bd's
        # anonymous usage metrics are off; `bd metrics off` cannot write this
        # declared file, so the setting is declared here in bd's own form.
        xdg.configFile."bd/config.yaml".text = "node_id: babbie\nmetrics:\n  disabled: true\n";
        home.activation.codexBeadsHooks = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
          run ${codexMerge}/bin/codex-merge hooks ${bd}/bin/bd \
            ${lib.escapeShellArg "${home}/.codex/hooks.json"}
        '';
      }
    )
  ];

  systemd.user.services = {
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
