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

      checks.x86_64-linux = {
        toplevel = self.nixosConfigurations.babbie.config.system.build.toplevel;
        babbie = import ./checks/babbie.nix {
          pkgs = nixpkgs.legacyPackages.x86_64-linux;
          inherit self;
        };
      };

      formatter.x86_64-linux = nixpkgs.legacyPackages.x86_64-linux.nixfmt;
    };
}
