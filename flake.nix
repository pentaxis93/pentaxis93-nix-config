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
      url = "git+https://seed.weforge.build/z2LuffJQq988nTwt4xePkdaD8kpYE.git?ref=main&rev=c483f4d04d4a67914fe5e44dc7e607c878aa1d1b";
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
      nixosModules.babbie = lib.modules.importApply ./hosts/babbie inputs';
      nixosModules.weforge-method = lib.modules.importApply ./modules/weforge-method.nix inputs';
      nixosModules.common = lib.modules.importApply ./modules/common.nix inputs';

      nixosConfigurations.babbie = lib.nixosSystem {
        system = "x86_64-linux";
        modules = [
          self.nixosModules.babbie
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
          toplevel = self.nixosConfigurations.babbie.config.system.build.toplevel;
          babbie = import ./checks/babbie.nix {
            pkgs = nixpkgs.legacyPackages.x86_64-linux;
            inherit self;
          };
          agent-scripts =
            pkgs.runCommand "agent-scripts"
              {
                nativeBuildInputs = [
                  pkgs.python3
                  pkgs.git
                  pkgs.jq
                  pkgs.shellcheck
                ];
              }
              ''
                export HOME="$TMPDIR/home"
                mkdir -p "$HOME"
                cp -r ${./modules/home/agent-shortcuts} agent-shortcuts
                cp -r ${./modules/home/claude} claude
                chmod -R u+w agent-shortcuts claude
                patchShebangs agent-shortcuts/cl agent-shortcuts/cx
                # The fixture creates a native harness stub during the test.
                substituteInPlace agent-shortcuts/test_agent_shortcuts.py \
                  --replace-fail '/usr/bin/env python3' '${pkgs.python3}/bin/python3'
                substituteInPlace claude/test_status_line.py \
                  --replace-fail '"/bin/sh"' '"${pkgs.runtimeShell}"'
                python3 -m unittest discover -s agent-shortcuts -v
                python3 -m unittest discover -s claude -v
                shellcheck ${./modules/home/claude/statusline-command.sh}
                touch "$out"
              '';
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
          gascity-pins =
            let
              gascity = pkgs.callPackage ./modules/gascity/packages.nix { };
            in
            pkgs.runCommand "gascity-pins" { } ''
              export HOME="$TMPDIR/home"
              mkdir -p "$HOME"
              gc=$(${gascity.gc}/bin/gc version)
              [[ "$gc" == "1.5.1" ]] || { echo "gc reports: $gc"; exit 1; }
              touch "$out"
            '';
          codex-settings =
            pkgs.runCommand "codex-settings"
              {
                nativeBuildInputs = [ (pkgs.python3.withPackages (p: [ p.tomlkit ])) ];
              }
              ''
                python3 -m unittest discover -s ${./modules/home/codex} -v
                touch "$out"
              '';
        };

      formatter.x86_64-linux = nixpkgs.legacyPackages.x86_64-linux.nixfmt;
    };
}
