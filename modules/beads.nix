# The planning store on weforge: the weforge city's scopes, each a database bd
# serves through its own proxied Dolt server under the scope's .beads/dolt, and
# each published through a bare hub. The scopes belong to the city: gc names
# each session's and order's store, so nothing machine-wide names one, and the
# WeForge pack's bridge order publishes every scope to its hub and the city's
# onto Radicle.
inputs:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  # The pack carries fixes to bd's schema queries on the shared store
  # version (WeForge Method ADR 0042, weforge-commons ADR 0012).
  inherit (inputs.weforge-method.packages.${pkgs.stdenv.hostPlatform.system}) bd dolt;
  home = config.users.users.pentaxis93.home;
  stateDir = "${home}/.local/share/weforge/beads";
  hub = "${stateDir}/hub.git";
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

  # Every scope on weforge is the machine's one replica of it, and its node_id
  # is the machine's earlier name, which labels that replica in the store's
  # history and so stays. bd's anonymous usage metrics are off; `bd metrics
  # off` cannot write this declared file, so the setting is declared here in
  # bd's own form.
  home-manager.users.pentaxis93.xdg.configFile."bd/config.yaml".text =
    "node_id: babbie\nmetrics:\n  disabled: true\n";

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
        # The hub's first commit keeps the replica's label, as node_id does.
        git -C "$seed" -c user.name=babbie -c user.email=babbie@localhost \
          commit -q --allow-empty -m "Start the planning hub"
        git -C "$seed" push -q ${lib.escapeShellArg hub} main
      '';
    };
  };
}
