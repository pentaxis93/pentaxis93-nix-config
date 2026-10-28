{ pkgs, ... }:
{
  systemd.user.services.tmux = {
    description = "The account's tmux seat";
    unitConfig.ConditionUser = "pentaxis93";
    wantedBy = [ "default.target" ];
    restartIfChanged = false;
    stopIfChanged = false;
    serviceConfig = {
      Type = "forking";
      # NixOS sets Environment=PATH on every unit, hiding environment.d's PATH.
      # Login zsh gives the server the SSH login environment, including
      # Home Manager's session variables.
      ExecStart = "${pkgs.zsh}/bin/zsh -lc 'exec ${pkgs.tmux}/bin/tmux new-session -d -s main'";
      ExecStop = "${pkgs.tmux}/bin/tmux kill-server";
      KillMode = "process";
      OOMPolicy = "continue";
      Restart = "on-failure";
    };
  };
}
