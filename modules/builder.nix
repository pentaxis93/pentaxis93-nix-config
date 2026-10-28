{ config, lib, ... }:
let
  cfg = config.pentaxis93.builder;
  local = config.pentaxis93.local;
in
{
  options.pentaxis93.builder = {
    enable = lib.mkOption {
      type = lib.types.bool;
      description = "Whether the guest delegates builds to the remote builder.";
    };
    hostName = lib.mkOption {
      type = lib.types.str;
      description = "SSH host name of the remote builder.";
    };
    sshUser = lib.mkOption {
      type = lib.types.str;
      description = "SSH user for the remote builder.";
    };
    publicHostKey = lib.mkOption {
      type = lib.types.str;
      description = "Base64 encoding of the builder's complete SSH public host key line.";
    };
    keyFile = lib.mkOption {
      type = lib.types.str;
      description = "Root-readable SSH private key path outside the Nix store.";
    };
  };

  config = lib.mkIf cfg.enable {
    nix.settings = {
      sandbox = true;
      build-dir = "${local}/nix-build";
      max-jobs = 0;
      builders-use-substitutes = true;
      auto-optimise-store = false;
    };
    nix.distributedBuilds = true;
    nix.buildMachines = [
      {
        inherit (cfg) hostName sshUser publicHostKey;
        sshKey = cfg.keyFile;
        system = "x86_64-linux";
        protocol = "ssh-ng";
        supportedFeatures = [
          "nixos-test"
          "big-parallel"
          "kvm"
        ];
      }
    ];
    nix.gc.automatic = false;

    systemd.tmpfiles.rules = [ "d ${local}/nix-build 0755 root root -" ];
  };
}
