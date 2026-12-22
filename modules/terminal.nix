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
  # Antigravity CLI's release is taken ahead of llm-agents' pin, as Claude
  # Code's is below: llm-agents' own recipe, with the release data of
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
  # Claude Code's release is taken ahead of llm-agents' pin by its release
  # data in claude-code.json, with llm-agents' own recipe: 2.1.354 is the
  # first release that knows claude-opus-5-6 and claude-sonnet-5-6 with their
  # 1,000,000-token window. Earlier releases answer the ids but take their
  # window as 200,000 tokens, so a session on them compacts early. The data
  # names the release and the SHA-256 of each platform's binary from the
  # release's manifest. Once llm-agents carries a release as new, the data
  # file goes.
  claudeRelease = builtins.fromJSON (builtins.readFile ./terminal/claude-code.json);
  claudeCode = harnesses.claude-code.overrideAttrs {
    inherit (claudeRelease) version;
    src = pkgs.fetchurl {
      url = "https://storage.googleapis.com/claude-code-dist-86c565f3-f756-42ad-8dfa-d59b1c096819/claude-code-releases/${claudeRelease.version}/${
        {
          x86_64-linux = "linux-x64";
          aarch64-linux = "linux-arm64";
          aarch64-darwin = "darwin-arm64";
        }
        .${pkgs.stdenv.hostPlatform.system}
      }/claude";
      hash = claudeRelease.hashes.${pkgs.stdenv.hostPlatform.system};
    };
  };
  # Codex is built from llm-agents' recipe at the rev of the llm-agents-codex
  # input, ahead of the pin that every other harness takes, with the release
  # data of codex.json: 0.177.1, the first release on which the ChatGPT
  # account runs GPT-6.3 Astra, which the city's premium class takes (the
  # operator's decision of 2026-12-11). llm-agents' recipe at that rev
  # builds 0.175.0, on which the account refuses the model. Once llm-agents
  # carries a release as new, the data file goes and the input takes the rev.
  codex = inputs.llm-agents-codex.packages.${pkgs.stdenv.hostPlatform.system}.codex.override {
    versionData = builtins.fromJSON (builtins.readFile ./terminal/codex.json);
  };
  # Antigravity CLI, Gemini's harness: Nix owns its updates, so its own
  # updater is off. The wrapper keeps argv[0] `agy`, by which Gas City finds
  # the running harness. Its sign-in is kept in the account's token file
  # alone: the host has no keyring service, and 1.5.20, which tries the
  # keyring first, empties the file when a run refreshes the hourly access
  # token (as one did on 2026-12-07 at 04:26Z), after which every new agy
  # process is signed out until the operator signs in again. The daemon
  # already runs in this mode; this makes every other run take it too.
  #
  # The crafting circle runs on Gemini 4 Neon at High wherever it starts,
  # the operator's decision of 2026-12-08: XHigh, tried from 2026-12-07, was
  # more than the work needs, and High is quicker. The saved default stays the
  # operator's, Hydrogen for their lighter work, and a start names its model
  # on its command line, which holds for that start alone. The terminal's
  # start, `agy --project sigil-workings`, takes it from the wrapper, which
  # adds `--model` to a command line that names the project and no model of
  # its own; every other start keeps the saved default. Remote Control's
  # browser view starts its conversations in the daemon, which names the
  # model for all it serves (see its unit).
  circleModel = "gemini-4-neon-high";
  antigravity =
    pkgs.runCommand "antigravity-cli-${agyPackage.version}"
      {
        inherit (agyPackage) version;
        nativeBuildInputs = [ pkgs.makeWrapper ];
        meta.mainProgram = "agy";
      }
      ''
        makeWrapper ${agyPackage}/bin/agy "$out/bin/agy" \
          --inherit-argv0 \
          --set AGY_CLI_DISABLE_AUTO_UPDATE true \
          --set AGY_CLI_FORCE_FILE_TOKEN_STORAGE true \
          --run ${lib.escapeShellArg "circle_model=${circleModel}; . ${./terminal/agy-circle-model.sh}"}
      '';
  # Auto mode runs commands in Antigravity's terminal sandbox, which builds
  # its root from the usual top-level directories and knows nothing of Nix.
  # The binary it re-executes there names its loader in /nix/store, and the
  # account's PATH and SHELL reach the system's tools through
  # /run/current-system; without both, every sandboxed command fails. The
  # sandbox shows what the CLI's settings allow it to read, and of a link it
  # makes the link and shows its target.
  agySandboxReads = map (path: "read_file(${path})") [
    "/nix/store"
    "/run/current-system"
  ];
  # The CLI writes its settings itself, so the reads are merged into them,
  # beside whatever rules the account has; a file that already holds them is
  # left as it is, and one that is not a single JSON object is left alone and
  # the merge fails. An empty file holds no settings.
  agySandboxReadsMerge = pkgs.writeShellApplication {
    name = "antigravity-sandbox-reads";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.jq
    ];
    text = ''
      settings="$HOME/.gemini/antigravity-cli/settings.json"
      rules=${lib.escapeShellArg (builtins.toJSON agySandboxReads)}
      mkdir -p "$(dirname "$settings")"
      current='{}'
      if [ -e "$settings" ] && [ -n "$(tr -d '[:space:]' <"$settings")" ]; then
        current=$(cat "$settings")
      fi
      if ! jq -e -s 'length == 1 and (.[0] | type == "object" and ((.permissions.allow // []) | type == "array"))' \
        <<<"$current" >/dev/null 2>&1; then
        echo "$settings is not one JSON object with a list of allow rules; left as it is" >&2
        exit 1
      fi
      if jq -e --argjson rules "$rules" '($rules - (.permissions.allow // [])) == []' <<<"$current" >/dev/null; then
        exit 0
      fi
      tmp=$(mktemp "$settings.XXXXXX")
      trap 'rm -f "$tmp"' EXIT
      jq --argjson rules "$rules" \
        '.permissions.allow = ((.permissions.allow // []) as $allow | $allow + ($rules - $allow))' \
        <<<"$current" >"$tmp"
      mv "$tmp" "$settings"
    '';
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
        # tmux turns the mouse on by default, which takes selecting text
        # from the terminal that is attached. It stays off here, and a session
        # that wants it, as Gas City gives one, sets it for itself.
        extraConfig = ''
          set -g destroy-unattached off
          set -g mouse off
        '';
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
        tmux
        podman-compose
        ripgrep-all
      ])
      ++ [
        config.pentaxis93.radicle.package
        clangCompilers
        playwrightCli
        claudeCode
        codex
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
    #
    # A conversation started in Remote Control's browser view takes the
    # daemon's model, and the saved default where the daemon names none;
    # nothing narrower than the daemon can name one, since a project holds
    # no model. The daemon names the circle's, so that the circle starts on
    # it from the phone; a conversation of the operator's own that wants
    # another picks it in the view, as before. The saved default, the
    # operator's, is not touched.
    systemd.user.services.antigravity-cli-daemon = {
      description = "antigravity remote-control daemon";
      after = [ "network.target" ];
      # Each start merges the sandbox's reads first; see below.
      wants = [ "antigravity-sandbox-reads.service" ];
      unitConfig = {
        ConditionUser = "pentaxis93";
        StartLimitIntervalSec = 0;
      };
      wantedBy = [ "default.target" ];
      enableDefaultPath = false;
      serviceConfig = {
        ExecStart = "${lib.getExe antigravity} --model ${circleModel} remote-control serve";
        Restart = "on-failure";
        RestartSec = "10s";
        RestartPreventExitStatus = 3;
        SuccessExitStatus = 3;
        TimeoutStopSec = "30s";
      };
    };

    # The sandbox's reads are in the settings before the daemon loads them,
    # at each of its starts, and before the city and the tmux seat can start
    # a CLI that writes the same file. A merge that fails stops none of them.
    systemd.user.services.antigravity-sandbox-reads = {
      description = "Let Antigravity's terminal sandbox read the Nix store and the system profile";
      before = [
        "antigravity-cli-daemon.service"
        "gascity.service"
        "tmux.service"
      ];
      unitConfig.ConditionUser = "pentaxis93";
      wantedBy = [ "default.target" ];
      serviceConfig = {
        Type = "oneshot";
        ExecStart = lib.getExe agySandboxReadsMerge;
      };
    };
  };
}
