{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.pentaxis93.radicle;
  # The node dials only these: the operator's workstations over the tailnet
  # and the city's seed, which finds public peers for the public
  # repositories itself. No peer is found dynamically and no public seed is
  # preferred, so the node keeps no session with a public peer.
  seed = "z6MkusZXALaFL46hkVKbJEXNV3VHz3yd2qNBdD6t6rt8RHo2@seed.weforge.build:8776";
  rawConfig = (pkgs.formats.json { }).generate "radicle-config.json" {
    publicExplorer = "https://radicle.network/nodes/$host/$rid$path";
    preferredSeeds = [ seed ];
    cli.hints = true;
    node = {
      alias = config.pentaxis93.name;
      listen = cfg.listen;
      peers.type = "static";
      connect = [
        "z6MkjhPJfa5NTXyCzafzYns8BgQVois3BDxjPm8oJhbduf5F@mani.tailee4ebe.ts.net:8776"
        "z6MkvmyaPn1RRY3T2CcRxRWQjCgkapnVbQSdyzKRpAiMZgjh@oreb.tailee4ebe.ts.net:8776"
        seed
      ];
      externalAddresses = cfg.externalAddresses;
      network = "main";
      log = "INFO";
      relay = "auto";
      limits = {
        routingMaxSize = 1000;
        routingMaxAge = 604800;
        gossipMaxAge = 1209600;
        fetchConcurrency = 1;
        maxOpenFiles = 4096;
        rate = {
          inbound = {
            fillRate = 5.0;
            capacity = 1024;
          };
          outbound = {
            fillRate = 10.0;
            capacity = 2048;
          };
        };
        connection = {
          inbound = 128;
          outbound = 16;
        };
        fetchPackReceive = "500.0 MiB";
      };
      workers = 8;
      seedingPolicy.default = "block";
    };
  };
  checkedConfig =
    pkgs.runCommand "radicle-config.json"
      {
        nativeBuildInputs = [
          cfg.package
          pkgs.openssh
        ];
      }
      ''
        export RAD_HOME="$TMPDIR/radicle"
        mkdir -p "$RAD_HOME/keys"
        # rad config loads a profile, so validation needs a disposable key.
        ssh-keygen -q -t ed25519 -N "" -C "" -f "$RAD_HOME/keys/radicle"
        cp ${rawConfig} "$RAD_HOME/config.json"
        rad config >/dev/null
        cp "$RAD_HOME/config.json" "$out"
      '';
in
{
  options.pentaxis93.radicle = {
    # radicle-node drops the disconnect of a re-dial that follows an inbound
    # session, so the peer reads as connected and nothing more is fetched until
    # the node restarts. An override and not a nixpkgs overlay: these modules
    # set none, and a consumer whose package set is read-only cannot evaluate
    # one. The patch goes once the packaged release has the fix.
    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.radicle-node.overrideAttrs (old: {
        patches = (old.patches or [ ]) ++ [
          ./radicle/stale-session-link.patch
          # The package's own suite: one test raced its peer's clone.
          ./radicle/merge-test-waits-for-seed.patch
        ];
      });
      defaultText = lib.literalMD "`pkgs.radicle-node` with the patches in `radicle/`";
      description = "The radicle-node of the account's node and of the system path.";
    };
    listen = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      description = "Addresses on which the account's Radicle node listens.";
    };
    externalAddresses = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      description = "Addresses the account's Radicle node advertises to peers.";
    };
  };

  config.systemd.user.services.radicle-node = {
    description = "Radicle node";
    wantedBy = [ "default.target" ];
    environment.RAD_PASSPHRASE = "";
    unitConfig = {
      ConditionUser = "pentaxis93";
      ConditionPathExists = "%h/.radicle/keys/radicle";
      StartLimitIntervalSec = 0;
    };
    serviceConfig = {
      ExecStartPre = "${pkgs.coreutils}/bin/install -D -m 0644 ${checkedConfig} %h/.radicle/config.json";
      ExecStart = lib.escapeShellArgs (
        [
          "${cfg.package}/bin/radicle-node"
          "--force"
        ]
        ++ lib.concatMap (address: [
          "--listen"
          address
        ]) cfg.listen
      );
      Restart = "on-failure";
      RestartSec = "2s";
    };
  };
}
