{ pkgs, ... }:
{
  programs.helix = {
    enable = true;
    package = pkgs.helix;
    settings = builtins.fromTOML (builtins.readFile ./helix/config.toml);
    languages = builtins.fromTOML (builtins.readFile ./helix/languages.toml);
  };

  xdg.configFile = {
    "lazygit/config.yml".source = ./lazygit/config.yml;
    "lf/lfrc".source = ./lf/lfrc;
    "lf/icons".source = ./lf/icons;
    "lf/preview" = {
      source = ./lf/preview;
      executable = true;
    };
    "lf/cleaner" = {
      source = ./lf/cleaner;
      executable = true;
    };
  };

  home.file.".playwright/cli.config.json".source = ./playwright/cli.config.json;
}
