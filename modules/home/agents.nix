{
  config,
  lib,
  pkgs,
  ...
}:
let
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
  home.file.".claude/statusline-command.sh".source = ./claude/statusline-command.sh;

  home.activation.codexSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run ${codexMerge}/bin/codex-merge settings ${declared} \
      ${lib.escapeShellArg "${config.home.homeDirectory}/.codex/config.toml"}
  '';
}
