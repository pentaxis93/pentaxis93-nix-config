inputs:
{
  config,
  lib,
  pkgs,
  ...
}:
{
  imports = [
    (lib.modules.importApply ./terminal.nix inputs)
    (lib.modules.importApply ./home.nix inputs)
    ./workspace.nix
    ./radicle.nix
    ./tmux.nix
    ./podman.nix
    ./local-paths.nix
  ];

  options.pentaxis93.local = lib.mkOption {
    type = lib.types.str;
    description = "Mount point of one local, non-virtiofs filesystem for every writable upper layer.";
  };

  # The machine's name, which its host name, its Radicle node's alias and
  # the login aliases to it take. The flake's babbie module sets the earlier
  # name until weforge-infra imports the weforge module.
  options.pentaxis93.name = lib.mkOption {
    type = lib.types.str;
    default = "weforge";
    description = "The machine's name: its host name, Radicle alias and the login aliases to it.";
  };

  config = {
    systemd.tmpfiles.rules = [ "d ${config.pentaxis93.local} 0755 root root -" ];

    users.mutableUsers = false;
    users.users.pentaxis93 = {
      isNormalUser = true;
      uid = 1000;
      home = "/var/home/pentaxis93";
      shell = pkgs.zsh;
      extraGroups = [
        "wheel"
        "kvm"
      ];
      linger = true;
      openssh.authorizedKeys.keys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHgnjHilbHarvrKmFtsDKBWo6zKY3mNm3sEtZNPHVaOy"
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDhBMUeIzDqGBMRaz8OP7dnSv1xXZS4145xRLx0a7BCI"
      ];
    };
    security.sudo.wheelNeedsPassword = false;

    services.openssh = {
      enable = true;
      settings = {
        PasswordAuthentication = false;
        KbdInteractiveAuthentication = false;
        PermitRootLogin = "no";
      };
    };

    i18n.defaultLocale = lib.mkDefault "en_US.UTF-8";
    nix.settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      trusted-users = [
        "root"
        "pentaxis93"
      ];
    };
  };
}
