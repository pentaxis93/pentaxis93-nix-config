{
  description = "NixOS configuration for the operator's machines";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    llm-agents.url = "github:numtide/llm-agents.nix";
  };

  outputs =
    {
      self,
      nixpkgs,
      home-manager,
      llm-agents,
      ...
    }:
    let
      lib = nixpkgs.lib;
      inputs' = { inherit home-manager llm-agents; };
    in
    {
      nixosModules.babbie = lib.modules.importApply ./hosts/babbie inputs';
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
