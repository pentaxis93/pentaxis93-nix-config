{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.pentaxis93.radicle;
  rawConfig = (pkgs.formats.json { }).generate "radicle-config.json" {
    publicExplorer = "https://radicle.network/nodes/$host/$rid$path";
    preferredSeeds = [
      "z6MkrLMMsiPWUcNPHcRajuMi9mDfYckSoJyPwwnknocNYPm7@iris.radicle.network:8776"
      "z6MkrLMMsiPWUcNPHcRajuMi9mDfYckSoJyPwwnknocNYPm7@irisradizskwweumpydlj4oammoshkxxjur3ztcmo7cou5emc6s5lfid.onion:8776"
      "z6Mkmqogy2qEM2ummccUthFEaaHvyYmYBYh3dbe9W4ebScxo@rosa.radicle.network:8776"
      "z6Mkmqogy2qEM2ummccUthFEaaHvyYmYBYh3dbe9W4ebScxo@rosarad5bxgdlgjnzzjygnsxrwxmoaj4vn7xinlstwglxvyt64jlnhyd.onion:8776"
    ];
    cli.hints = true;
    node = {
      alias = "babbie";
      listen = cfg.listen;
      peers.type = "dynamic";
      connect = [
        "z6MkjhPJfa5NTXyCzafzYns8BgQVois3BDxjPm8oJhbduf5F@mani.tailee4ebe.ts.net:8776"
        "z6MkvmyaPn1RRY3T2CcRxRWQjCgkapnVbQSdyzKRpAiMZgjh@oreb.tailee4ebe.ts.net:8776"
        "z6MkusZXALaFL46hkVKbJEXNV3VHz3yd2qNBdD6t6rt8RHo2@seed.weforge.build:8776"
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
          pkgs.radicle-node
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
          "${pkgs.radicle-node}/bin/radicle-node"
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
