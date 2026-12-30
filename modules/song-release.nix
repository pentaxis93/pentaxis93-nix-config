# song-release on this machine: the job that uploads each live song of the
# Escape Wheel to YouTube once, built from the escapewheel-org input, which
# flake.nix pins to a commit of escapewheel.org's main. A user timer of the
# account runs it every ten minutes; its service runs only where the job's
# settings exist, so the job stays off until the operator writes them.
#
# Nothing here is private, and Nix writes none of the job's files: the
# settings (~/.config/song-release/config.toml), the grant beside them and
# the ledger in ~/.local/state/song-release are the account's own
# (escapewheel.org's docs/song-release.md).
inputs:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  package = pkgs.callPackage ./song-release/package.nix {
    src = inputs.escapewheel-org;
    gc = config.pentaxis93.gascity.package;
    inherit (inputs.weforge-method.packages.${pkgs.stdenv.hostPlatform.system}) bd dolt;
  };
in
{
  options.pentaxis93.songRelease.package = lib.mkOption {
    type = lib.types.package;
    readOnly = true;
    description = "The song-release build the account's unit runs, which the flake's checks build and prove.";
  };

  config = {
    pentaxis93.songRelease.package = package;

    # The operator and a hand run authorize, unpark, channel, prove and drill
    # by name.
    environment.systemPackages = [ package ];

    systemd.user.services.song-release = {
      description = "Upload each live song of the Escape Wheel once";
      unitConfig = {
        ConditionUser = "pentaxis93";
        ConditionPathExists = "%h/.config/song-release/config.toml";
      };
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${lib.getExe package} run";
        TimeoutStartSec = "1h";
        # Touched after each run that came to its end, so that the city's
        # watcher can say when the job no longer runs: a unit that cannot start
        # or a timer that is off mails nobody. A run that stops on a fault comes
        # to its end too, and mails the Mayor itself. The leading "-" keeps a
        # mark that cannot be touched from failing the unit.
        ExecStartPost = "-${pkgs.coreutils}/bin/touch %h/.local/state/song-release/last-run";
        # Each run removes its take's folder at its start and its end; a run
        # that is killed cannot, so the unit removes it however the run ends.
        # The removal takes the run's own lock first, so that a run which
        # came back held, because another run owns the take, does not remove
        # that run's folder; the leading "-" keeps a busy lock from failing
        # the unit.
        ExecStopPost = "-${pkgs.util-linux}/bin/flock -n %h/.local/state/song-release/lock ${pkgs.coreutils}/bin/rm -rf %h/.local/state/song-release/take";
        # The lane's file, which modules/gascity.nix gives the supervisor's
        # gc, so that gc mail send takes the same lane; absent with the lane
        # off.
        EnvironmentFile = "-%h/.config/gascity/lane.env";
      };
    };

    # A calendar's timer, not one counted from the service's last activation:
    # a service skipped by its condition is never active, and a timer counted
    # from it would stop for good while the settings are absent.
    systemd.user.timers.song-release = {
      description = "Run song-release every ten minutes";
      unitConfig.ConditionUser = "pentaxis93";
      wantedBy = [ "timers.target" ];
      timerConfig.OnCalendar = "*:0/10";
    };
  };
}
