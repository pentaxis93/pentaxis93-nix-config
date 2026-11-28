inputs:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  json = pkgs.formats.json { };
  harnesses = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
  # Antigravity CLI, Gemini's harness: Nix owns its updates, so its own
  # updater is off. The wrapper keeps argv[0] `agy`, by which Gas City finds
  # the running harness.
  antigravity =
    pkgs.runCommand "antigravity-cli-${harnesses.antigravity-cli.version}"
      {
        inherit (harnesses.antigravity-cli) version;
        nativeBuildInputs = [ pkgs.makeWrapper ];
        meta.mainProgram = "agy";
      }
      ''
        makeWrapper ${harnesses.antigravity-cli}/bin/agy "$out/bin/agy" \
          --inherit-argv0 --set AGY_CLI_DISABLE_AUTO_UPDATE true
      '';
  # The skills agy reads from a clone, as `gemini extensions link` gave
  # Gemini CLI: the private sigil-craft repository, cloned at
  # ~/src/sigil-craft, holds the operator's own skills for every harness.
  agySkillSources = [ "%h/src/sigil-craft/skills" ];
  agySkillLinks = pkgs.writeShellApplication {
    name = "agy-skill-links";
    runtimeInputs = [ pkgs.coreutils ];
    text = builtins.readFile ./terminal/agy-skill-links;
  };
  playwrightCli = pkgs.callPackage ./terminal/playwright-cli { };
  # clang-tools omits compilers; expose these without clang's competing cc/binutils.
  clangCompilers = pkgs.runCommand "clang-compiler-commands" { } ''
    mkdir -p "$out/bin"
    ln -s ${pkgs.clang}/bin/clang "$out/bin/clang"
    ln -s ${pkgs.clang}/bin/clang++ "$out/bin/clang++"
  '';
in
{
  options.pentaxis93.claudeCode.settings = lib.mkOption {
    type = lib.types.attrsOf lib.types.anything;
    default = { };
    description = "Nix-owned Claude Code managed settings, merged with the terminal defaults.";
  };

  config = {
    programs = {
      zsh = {
        enable = true;
        enableGlobalCompInit = false;
      };
      direnv = {
        enable = true;
        nix-direnv.enable = true;
      };
      tmux = {
        enable = true;
        extraConfig = "set -g destroy-unattached off";
      };
      git.enable = true;
      nix-ld = {
        enable = true;
        # The nix-ld module's base libraries merge with Chromium's additions.
        libraries = with pkgs; [
          nss
          nspr
          atk
          at-spi2-atk
          cups
          libdrm
          libxkbcommon
          mesa
          pango
          cairo
          alsa-lib
          libxcomposite
          libxdamage
          libxfixes
          libxrandr
        ];
      };
    };

    environment.systemPackages =
      (with pkgs; [
        ripgrep
        fd
        fzf
        jq
        bat
        lsd
        zoxide
        tree
        curl
        git
        gh
        openssh
        rsync
        lazygit
        helix
        lf
        shellcheck
        weechat
        gcc
        gnumake
        cmake
        pkg-config
        clang-tools
        gdb
        lldb
        nodejs_24
        bun
        pandoc
        _7zz
        atool
        unzip
        zip
        file
        less
        procps
        bitwarden-cli
        bws
        radicle-node
        tmux
        podman-compose
        ripgrep-all
      ])
      ++ [
        clangCompilers
        playwrightCli
        harnesses.claude-code
        harnesses.codex
        antigravity
      ];

    nix.settings = {
      extra-substituters = [ "https://cache.numtide.com" ];
      extra-trusted-public-keys = [
        "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
      ];
    };

    pentaxis93.claudeCode.settings = {
      statusLine = {
        type = "command";
        command = "sh \"\${HOME-}/.claude/statusline-command.sh\"";
      };
      env.DISABLE_AUTOUPDATER = "1";
    };

    environment.etc = {
      "claude-code/managed-settings.d/pentaxis93.json".source =
        json.generate "pentaxis93.json" config.pentaxis93.claudeCode.settings;
    };

    # Each skill under a source is linked into agy's global skills, so an
    # edit reaches agy at once. The links are made when the account's manager
    # starts and again whenever a source's set of skills changes; a source not
    # yet cloned links nothing. The service has no start limit: a burst of
    # changes, such as a checkout that adds several skills, would otherwise
    # exhaust it and fail the path unit, which would then stop watching.
    systemd.user.services.agy-skill-links = {
      description = "Link the cloned skill sources into Antigravity CLI's skills";
      unitConfig = {
        ConditionUser = "pentaxis93";
        StartLimitIntervalSec = 0;
      };
      wantedBy = [ "default.target" ];
      serviceConfig = {
        Type = "oneshot";
        ExecStart = lib.escapeShellArgs ([ "${agySkillLinks}/bin/agy-skill-links" ] ++ agySkillSources);
      };
    };
    systemd.user.paths.agy-skill-links = {
      description = "Relink Antigravity CLI's skills when a skill source changes";
      unitConfig.ConditionUser = "pentaxis93";
      wantedBy = [ "default.target" ];
      pathConfig.PathChanged = agySkillSources;
    };
  };
}
