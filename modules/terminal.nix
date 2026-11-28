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
        harnesses.gemini-cli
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
      # Gemini CLI's system settings: Nix owns updates, not the tool.
      "gemini-cli/settings.json".source = json.generate "gemini-settings.json" {
        general = {
          enableAutoUpdate = false;
          enableAutoUpdateNotification = false;
        };
      };
    };
  };
}
