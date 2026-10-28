# WeeChat's declared files are read-only and saving on exit is disabled.
# These declarations are the source; /set changes last only until WeeChat quits.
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
    "weechat/alias.conf".source = ./weechat/alias.conf;
    "weechat/irc.conf".source = ./weechat/irc.conf;
    "weechat/weechat.conf".source = ./weechat/weechat.conf;
    "weechat/xfer.conf".source = ./weechat/xfer.conf;
  };

  home.file.".playwright/cli.config.json".source = ./playwright/cli.config.json;
}
