# Files to and from the operator's phone, over Taildrop, for the account and
# without root: `phone-file` asks a service of root's over a socket only the
# account may open. The service sends what it is given to the one phone, or
# takes what waits in Tailscale's inbox, and opens no path the caller gives.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  socket = "/run/phone-file.sock";
  script =
    name: runtimeInputs:
    pkgs.writeShellApplication {
      inherit name runtimeInputs;
      text = builtins.replaceStrings [ "@socket@" ] [ socket ] (
        builtins.readFile (./phone-file + "/${name}")
      );
    };
  client = script "phone-file" [
    pkgs.coreutils
    pkgs.gnutar
    pkgs.netcat
  ];
  serve = script "phone-file-serve" [
    pkgs.coreutils
    pkgs.findutils
    pkgs.gnutar
    config.services.tailscale.package
  ];
in
{
  options.pentaxis93.phone = lib.mkOption {
    type = lib.types.str;
    description = "The operator's phone, by the name or address Tailscale knows it by.";
  };

  config = {
    environment.systemPackages = [ client ];

    systemd.sockets.phone-file = {
      description = "Files to and from the operator's phone";
      wantedBy = [ "sockets.target" ];
      listenStreams = [ socket ];
      socketConfig = {
        Accept = true;
        SocketUser = "pentaxis93";
        SocketMode = "0600";
      };
    };
    systemd.services."phone-file@" = {
      description = "One send to the phone, or one take from it";
      # A caller that goes away leaves no failed unit behind.
      unitConfig.CollectMode = "inactive-or-failed";
      environment = {
        PHONE = config.pentaxis93.phone;
        # So a control character beyond ASCII is known as one.
        LC_ALL = "C.UTF-8";
      };
      serviceConfig = {
        ExecStart = lib.getExe serve;
        StandardInput = "socket";
        StandardOutput = "socket";
        StandardError = "journal";
        PrivateTmp = true;
      };
    };
  };
}
