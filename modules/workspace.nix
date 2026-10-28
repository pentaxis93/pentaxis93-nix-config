{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.pentaxis93.workspace;
  toml = pkgs.formats.toml { };
  hook =
    name:
    pkgs.writeShellApplication {
      inherit name;
      runtimeInputs = [
        pkgs.git
        pkgs.jq
      ];
      text = builtins.replaceStrings [ "@root@" ] [ (lib.escapeShellArg cfg.worktrees) ] (
        builtins.readFile (./workspace + "/${name}")
      );
    };
  create = hook "worktree-create";
  remove = hook "worktree-remove";
in
{
  options.pentaxis93.workspace = {
    scratch = lib.mkOption {
      type = lib.types.str;
      description = "Mount point for the Method's temporary working files.";
    };
    worktrees = lib.mkOption {
      type = lib.types.str;
      description = "Mount point for the harnesses' Git worktrees.";
    };
  };

  config = {
    home-manager.users.pentaxis93.xdg.configFile."weforge/workspace.toml".source =
      toml.generate "workspace.toml"
        {
          format_version = 1;
          inherit (cfg) scratch worktrees;
        };

    pentaxis93.claudeCode.settings.hooks = {
      WorktreeCreate = [
        {
          hooks = [
            {
              type = "command";
              command = "${create}/bin/worktree-create";
            }
          ];
        }
      ];
      WorktreeRemove = [
        {
          hooks = [
            {
              type = "command";
              command = "${remove}/bin/worktree-remove";
            }
          ];
        }
      ];
    };
  };
}
