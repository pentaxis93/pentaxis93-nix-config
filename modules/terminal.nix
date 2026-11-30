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
  # Antigravity CLI's release is taken ahead of llm-agents' pin, whose move
  # would move every harness: llm-agents' own recipe, with the release data of
  # its e8fed1f in antigravity-cli.json. 1.5.16 and later transcribe voice
  # dictation in Remote Control's browser view into the message box.
  agyRelease = builtins.fromJSON (builtins.readFile ./terminal/antigravity-cli.json);
  agyPackage = harnesses.antigravity-cli.overrideAttrs {
    inherit (agyRelease) version;
    src = pkgs.fetchurl {
      url = agyRelease.urls.${pkgs.stdenv.hostPlatform.system};
      hash = agyRelease.hashes.${pkgs.stdenv.hostPlatform.system};
    };
  };
  # Antigravity CLI, Gemini's harness: Nix owns its updates, so its own
  # updater is off. The wrapper keeps argv[0] `agy`, by which Gas City finds
  # the running harness.
  antigravity =
    pkgs.runCommand "antigravity-cli-${agyPackage.version}"
      {
        inherit (agyPackage) version;
        nativeBuildInputs = [ pkgs.makeWrapper ];
        meta.mainProgram = "agy";
      }
      ''
        makeWrapper ${agyPackage}/bin/agy "$out/bin/agy" \
          --inherit-argv0 --set AGY_CLI_DISABLE_AUTO_UPDATE true
      '';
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

    # Antigravity's remote-control daemon serves the account's sessions to
    # Remote Control's browser view. `agy remote-control start` registers the
    # machine and writes a unit naming the binary of that moment, which a
    # later package leaves behind; declared here, the daemon runs the package
    # Nix holds. A unit that command wrote under ~/.config/systemd/user still
    # comes first, until it is removed. The daemon runs under the account's
    # own PATH, as its sessions do. On an account not signed in it exits 3,
    # which no restart mends; the unit then stops without failing.
    systemd.user.services.antigravity-cli-daemon = {
      description = "antigravity remote-control daemon";
      after = [ "network.target" ];
      unitConfig = {
        ConditionUser = "pentaxis93";
        StartLimitIntervalSec = 0;
      };
      wantedBy = [ "default.target" ];
      enableDefaultPath = false;
      serviceConfig = {
        ExecStart = "${lib.getExe antigravity} remote-control serve";
        Restart = "on-failure";
        RestartSec = "10s";
        RestartPreventExitStatus = 3;
        SuccessExitStatus = 3;
        TimeoutStopSec = "30s";
      };
    };
  };
}
