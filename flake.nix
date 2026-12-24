{
  description = "NixOS configuration for the operator's machines";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    llm-agents.url = "github:numtide/llm-agents.nix";
    # Codex's recipe, newer than llm-agents' pin, taken for Codex alone so
    # that its move moves no other harness; see modules/terminal.nix.
    llm-agents-codex.url = "github:numtide/llm-agents.nix/2bc8d3a15ef31587a65e7e3804a087eac103b169";
    weforge-method = {
      url = "git+https://seed.weforge.build/z2LuffJQq988nTwt4xePkdaD8kpYE.git?ref=main&rev=50c5fc08acba3b846fa28904342827d2cd4eb79b";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # escapewheel.org's main at the commit song-release is built from; the
    # job moves only when this rev does.
    escapewheel-org = {
      url = "git+https://seed.weforge.build/z3qzBQqJpzAQnQ1NRfUXxUT7eXNb6.git?ref=main&rev=8eccbd85d2706eeadf023f5ca443716f59a6bb55";
      flake = false;
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      home-manager,
      llm-agents,
      llm-agents-codex,
      weforge-method,
      escapewheel-org,
      ...
    }:
    let
      lib = nixpkgs.lib;
      inputs' = {
        inherit
          home-manager
          llm-agents
          llm-agents-codex
          weforge-method
          escapewheel-org
          ;
      };
    in
    {
      nixosModules.weforge = lib.modules.importApply ./hosts/weforge inputs';
      # The module under the machine's earlier name, which weforge-infra
      # imports until it takes the new one: the same machine, still named
      # babbie in its host name, its Radicle alias and the login aliases to
      # it. It goes once weforge-infra imports the weforge module.
      nixosModules.babbie = {
        imports = [ self.nixosModules.weforge ];
        pentaxis93.name = "babbie";
      };
      nixosModules.weforge-method = lib.modules.importApply ./modules/weforge-method.nix inputs';
      nixosModules.common = lib.modules.importApply ./modules/common.nix inputs';

      nixosConfigurations.weforge = lib.nixosSystem {
        system = "x86_64-linux";
        modules = [
          self.nixosModules.weforge
          ./checks/fixture.nix
          {
            fileSystems."/" = {
              device = "/dev/disk/by-label/nixos";
              fsType = "ext4";
            };
            boot.loader.grub.device = "nodev";
          }
        ];
      };

      checks.x86_64-linux =
        let
          pkgs = nixpkgs.legacyPackages.x86_64-linux;
          songRelease = self.nixosConfigurations.weforge.config.pentaxis93.songRelease.package;
        in
        {
          worktree-hooks =
            let
              hook =
                name:
                pkgs.writeShellApplication {
                  inherit name;
                  runtimeInputs = [
                    pkgs.git
                    pkgs.jq
                  ];
                  text = builtins.replaceStrings [ "@root@" ] [ ''"$TMPDIR/worktrees"'' ] (
                    builtins.readFile (./modules/workspace + "/${name}")
                  );
                };
              create = hook "worktree-create";
              remove = hook "worktree-remove";
            in
            pkgs.runCommand "worktree-hooks"
              {
                nativeBuildInputs = [
                  pkgs.git
                  pkgs.jq
                ];
              }
              ''
                bash ${./modules/workspace/test-hooks.sh} ${create}/bin/worktree-create ${remove}/bin/worktree-remove "$TMPDIR/worktrees"
                touch "$out"
              '';
          # Each host module names the machine as its output does: babbie's
          # keeps the earlier name in the host name, the Radicle node's alias
          # and the login aliases until weforge-infra takes the new module,
          # and weforge's carries the new one.
          module-names =
            let
              names =
                name: module:
                let
                  c =
                    (lib.nixosSystem {
                      system = "x86_64-linux";
                      modules = [
                        module
                        ./checks/fixture.nix
                        {
                          fileSystems."/" = {
                            device = "/dev/disk/by-label/nixos";
                            fsType = "ext4";
                          };
                          boot.loader.grub.device = "nodev";
                        }
                      ];
                    }).config;
                  ssh = c.home-manager.users.pentaxis93.programs.ssh.settings;
                  other = if name == "babbie" then "weforge" else "babbie";
                in
                assert lib.assertMsg (c.networking.hostName == name) "${name}: host name ${c.networking.hostName}";
                assert lib.assertMsg (
                  ssh.${name}.data.HostName == "${name}.tailee4ebe.ts.net"
                  && ssh."${name}-seat".data.HostName == "${name}.tailee4ebe.ts.net"
                ) "${name}: the login aliases do not name ${name}";
                assert lib.assertMsg (
                  !(ssh ? ${other}) && !(ssh ? "${other}-seat")
                ) "${name}: a login alias names ${other}";
                ''
                  config=$(printf '%s\n' ${lib.escapeShellArg c.systemd.user.services.radicle-node.serviceConfig.ExecStartPre} | grep -o '/nix/store/[^ ]*-radicle-config.json')
                  test "$(jq -r .node.alias "$config")" = ${name}
                '';
            in
            pkgs.runCommand "module-names" { nativeBuildInputs = [ pkgs.jq ]; } ''
              ${names "babbie" self.nixosModules.babbie}
              ${names "weforge" self.nixosModules.weforge}
              touch "$out"
            '';
          toplevel = self.nixosConfigurations.weforge.config.system.build.toplevel;
          weforge = import ./checks/weforge.nix {
            pkgs = nixpkgs.legacyPackages.x86_64-linux;
            inherit self;
          };
          agent-scripts =
            pkgs.runCommand "agent-scripts"
              {
                nativeBuildInputs = [
                  pkgs.git
                  pkgs.jq
                  pkgs.shellcheck
                ];
                STATUS_LINE_SHELL = pkgs.runtimeShell;
              }
              ''
                export HOME="$TMPDIR/home"
                mkdir -p "$HOME"
                bash ${./modules/home/claude/test-status-line.sh} ${./modules/home/claude/statusline-command.sh}
                shellcheck ${./modules/home/claude/statusline-command.sh} \
                  ${./modules/home/claude/test-status-line.sh}
                touch "$out"
              '';
          # The wrapper puts the circle's model on a start in its project and
          # on no other.
          agy-circle-model =
            pkgs.runCommand "agy-circle-model" { nativeBuildInputs = [ pkgs.shellcheck ]; }
              ''
                bash ${./modules/terminal/test-agy-circle-model.sh} ${./modules/terminal/agy-circle-model.sh}
                shellcheck ${./modules/terminal/agy-circle-model.sh} ${./modules/terminal/test-agy-circle-model.sh}
                touch "$out"
              '';
          agent-shortcuts = pkgs.callPackage ./modules/home/agent-shortcuts/package.nix { };
          sealing-program = pkgs.callPackage ./modules/device-tasks/sealing/package.nix { };
          gold-reference-import = pkgs.callPackage ./modules/gold-reference/import/package.nix { };
          beads-pins =
            let
              beads = weforge-method.packages.x86_64-linux;
              installed = self.nixosConfigurations.weforge.config.environment.systemPackages;
            in
            assert lib.assertMsg (builtins.elem beads.bd installed) "The host must install the pack's bd build";
            assert lib.assertMsg (builtins.elem beads.dolt installed)
              "The host must install the pack's Dolt build";
            pkgs.runCommand "beads-pins" { } ''
              export HOME="$TMPDIR/home"
              mkdir -p "$HOME"
              bd=$(${beads.bd}/bin/bd version)
              dolt=$(${beads.dolt}/bin/dolt version)
              [[ "$bd" == "bd version 1.3.2 "* ]] || { echo "bd reports: $bd"; exit 1; }
              [[ "$dolt" == "dolt version 2.6.2"* ]] || { echo "dolt reports: $dolt"; exit 1; }
              touch "$out"
            '';
          # The system's gc is the pack's carried build, whose patches the
          # pack's ledger records, so the version it reports is that build's
          # own and moves with the weforge-method input.
          gascity-pins =
            let
              gascity = self.nixosConfigurations.weforge.config.pentaxis93.gascity.package;
            in
            pkgs.runCommand "gascity-pins" { } ''
              export HOME="$TMPDIR/home"
              mkdir -p "$HOME"
              gc=$(${gascity}/bin/gc version)
              [[ "$gc" == "${gascity.version}" ]] || { echo "gc reports: $gc, its build ${gascity.version}"; exit 1; }
              touch "$out"
            '';
          codex-settings = pkgs.callPackage ./modules/home/codex/package.nix { };
          library-tools = pkgs.callPackage ./modules/library/check.nix {
            epub-utils = pkgs.callPackage ./modules/library/epub-utils.nix { };
          };
          gold-reference-tools = pkgs.callPackage ./modules/gold-reference/check.nix {
            tesseract = pkgs.tesseract.override { enableLanguages = [ "eng" ]; };
          };
          # The job's build, with its crate's tests, and its frame proven
          # against the ffmpeg the unit runs.
          song-release = songRelease;
          song-release-frame = pkgs.runCommand "song-release-frame" { } ''
            export HOME="$TMPDIR/home"
            mkdir -p "$HOME"
            ${lib.getExe songRelease} prove
            touch "$out"
          '';
        };

      formatter.x86_64-linux = nixpkgs.legacyPackages.x86_64-linux.nixfmt;
    };
}
