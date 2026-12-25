inputs:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  playwrightCli = pkgs.callPackage ./terminal/playwright-cli { };
  sessionVariables = {
    EDITOR = "hx";
    VISUAL = "hx";
    PLAYWRIGHT_BROWSERS_PATH = "${playwrightCli.browsers}";
  };
in
{
  imports = [ inputs.home-manager.nixosModules.home-manager ];

  # On first boot the lingering manager can start before Home Manager links
  # the login environment. Finish activation before starting that manager.
  systemd.services.home-manager-pentaxis93.before = [
    "user@${toString config.users.users.pentaxis93.uid}.service"
  ];

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    users.pentaxis93 = {
      imports = [
        ./home/tools.nix
        ./home/agents.nix
      ];

      home = {
        username = "pentaxis93";
        homeDirectory = "/var/home/pentaxis93";
        stateVersion = "26.05";
        sessionPath = [ "$HOME/.local/bin" ];
        inherit sessionVariables;
        packages = [ pkgs.zsh-completions ];
        file.".local/bin/clip-copy" = {
          source = ./home/bin/clip-copy;
          executable = true;
        };
      };

      systemd.user.sessionVariables = sessionVariables // {
        PATH = "$HOME/.local/bin:\${PATH}";
      };

      xdg.configFile = {
        # NixOS's 50-systemd-path.conf would overwrite Home Manager's PATH.
        "environment.d/10-home-manager.conf".target = "environment.d/90-home-manager.conf";
        "zsh/aliases.zsh".source = ./home/zsh/aliases.zsh;
        "zsh/functions".source = ./home/zsh/functions;
      };

      programs = {
        zsh = {
          enable = true;
          oh-my-zsh = {
            enable = true;
            theme = "robbyrussell";
            plugins = [ "git" ];
          };
          autosuggestion.enable = true;
          syntaxHighlighting.enable = true;
          initContent = builtins.readFile ./home/zsh/init.zsh;
        };
        zoxide = {
          enable = true;
          enableZshIntegration = true;
        };
        fzf = {
          enable = true;
          enableZshIntegration = true;
        };

        git = {
          enable = true;
          ignores = lib.splitString "\n" (builtins.readFile ./home/git/gitignore);
          settings = {
            user = {
              name = "pentaxis93";
              email = "git@pentaxis93.dev";
            };
            core.editor = "hx";
            init.defaultBranch = "main";
            branch = {
              sort = "-committerdate";
              # Track only a remote branch of the same name. A branch made
              # from a remote main would otherwise track it, and where
              # push.default is upstream, as Radicle's tooling sets it, a
              # push of that branch by name lands on main.
              autoSetupMerge = "simple";
            };
            pull.rebase = true;
            push = {
              autoSetupRemote = true;
              followTags = true;
            };
            rebase = {
              autoStash = true;
              autoSquash = true;
              updateRefs = true;
            };
            merge.conflictstyle = "zdiff3";
            diff = {
              algorithm = "histogram";
              colorMoved = "plain";
            };
            fetch = {
              prune = true;
              pruneTags = true;
            };
            rerere = {
              enabled = true;
              autoupdate = true;
            };
            help.autocorrect = "prompt";
            commit.verbose = true;
            column.ui = "auto";
            # bd and Gas City's doctor require a role, and the operator
            # maintains every store on weforge.
            beads.role = "maintainer";
          };
        };

        ssh = {
          enable = true;
          enableDefaultConfig = false;
          settings = {
            # A login to this machine never forwards the agent or the
            # display: either would lend a session on it what the login
            # holds for as long as the login lasts. Each alias says so
            # itself rather than resting on ssh's defaults.
            ${config.pentaxis93.name} = {
              HostName = "${config.pentaxis93.name}.tailee4ebe.ts.net";
              User = "pentaxis93";
              ForwardAgent = "no";
              ForwardX11 = "no";
            };
            "${config.pentaxis93.name}-seat" = {
              HostName = "${config.pentaxis93.name}.tailee4ebe.ts.net";
              User = "pentaxis93";
              ForwardAgent = "no";
              ForwardX11 = "no";
              RequestTTY = "yes";
              RemoteCommand = "tmux new-session -A -s main";
            };
            "git.weforge.build".User = "git";
            "github.com" = { };
            "*" = {
              IdentityFile = "~/.ssh/id_ed25519";
              IdentitiesOnly = true;
              ServerAliveInterval = 60;
              ServerAliveCountMax = 3;
            };
          };
        };
      };
    };
  };
}
