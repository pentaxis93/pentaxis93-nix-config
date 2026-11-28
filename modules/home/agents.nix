{
  config,
  lib,
  pkgs,
  ...
}:
let
  shortcuts = pkgs.callPackage ./agent-shortcuts/package.nix { };
  codexMerge = pkgs.callPackage ./codex/package.nix { };
  declared = pkgs.writeText "codex-settings.json" (
    builtins.toJSON {
      check_for_update_on_startup = false;
      tui.status_line = [
        "model-with-reasoning"
        "current-dir"
        "context-used"
      ];
    }
  );
in
{
  home.file = {
    ".local/bin/cl".source = "${shortcuts}/bin/cl";
    ".local/bin/cx".source = "${shortcuts}/bin/cx";
    ".local/bin/gm".source = "${shortcuts}/bin/gm";
    ".claude/statusline-command.sh".source = ./claude/statusline-command.sh;
  };

  home.activation.codexSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run ${codexMerge}/bin/codex-merge settings ${declared} \
      ${lib.escapeShellArg "${config.home.homeDirectory}/.codex/config.toml"}
  '';
}
