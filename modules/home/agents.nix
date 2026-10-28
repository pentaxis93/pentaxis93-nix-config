{
  config,
  lib,
  pkgs,
  ...
}:
let
  shortcuts = pkgs.callPackage ./agent-shortcuts { };
  python = pkgs.python3.withPackages (p: [ p.tomlkit ]);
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
    ".claude/statusline-command.sh".source = ./claude/statusline-command.sh;
  };

  home.activation.codexSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run ${python}/bin/python3 ${./codex/merge-settings.py} ${declared} \
      ${lib.escapeShellArg "${config.home.homeDirectory}/.codex/config.toml"}
  '';
}
