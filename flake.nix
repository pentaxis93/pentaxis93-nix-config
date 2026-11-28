{
  description = "NixOS configuration for the operator's machines";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    llm-agents.url = "github:numtide/llm-agents.nix";
    weforge-method = {
      url = "git+https://seed.weforge.build/z2LuffJQq988nTwt4xePkdaD8kpYE.git?ref=main&rev=70b7a2ff6e0b7d5e20f26c8d592fd88c2ab7c6b1";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      home-manager,
      llm-agents,
      weforge-method,
      ...
    }:
    let
      lib = nixpkgs.lib;
      inputs' = { inherit home-manager llm-agents weforge-method; };
    in
    {
      nixosModules.weforge = lib.modules.importApply ./hosts/weforge inputs';
      # The module under the machine's earlier name, which weforge-infra
      # imports until it takes the new one; it goes once weforge-infra does.
      nixosModules.babbie = self.nixosModules.weforge;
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
          agent-shortcuts = pkgs.callPackage ./modules/home/agent-shortcuts/package.nix { };
          sealing-program = pkgs.callPackage ./modules/device-tasks/sealing/package.nix { };
          beads-pins =
            let
              beads = pkgs.callPackage ./modules/beads/packages.nix { };
            in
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
        };

      formatter.x86_64-linux = nixpkgs.legacyPackages.x86_64-linux.nixfmt;
    };
}
