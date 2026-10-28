{ pkgs, self }:
pkgs.testers.runNixOSTest {
  name = "babbie";
  # The fixture configures the package permit through nixpkgs.config.
  node.pkgsReadOnly = false;
  nodes.babbie = {
    imports = [
      self.nixosModules.babbie
      ./fixture.nix
    ];
    virtualisation.memorySize = 6144;
    virtualisation.diskSize = 12288;
    users.users.admin = {
      isNormalUser = true;
      uid = 1001;
    };
  };
  testScript = ''
    babbie.wait_for_unit("multi-user.target")
    babbie.succeed("test \"$(id -u pentaxis93)\" = 1000")
    babbie.succeed("test \"$(getent passwd pentaxis93 | cut -d: -f6)\" = /var/home/pentaxis93")
    babbie.succeed("getent passwd pentaxis93 | cut -d: -f7 | grep -q '/zsh$'")
    babbie.succeed("id -nG pentaxis93 | tr ' ' '\\n' | grep -qx wheel")
    babbie.succeed("id -nG pentaxis93 | tr ' ' '\\n' | grep -qx kvm")
    babbie.succeed("test \"$(stat -c %U /var/home/pentaxis93)\" = pentaxis93")
    babbie.succeed("test -e /var/lib/systemd/linger/pentaxis93")
    babbie.succeed("su - pentaxis93 -c 'sudo -n true'")
    babbie.succeed("grep -qF 'AAAAC3NzaC1lZDI1NTE5AAAAIHgnjHilbHarvrKmFtsDKBWo6zKY3mNm3sEtZNPHVaOy' /etc/ssh/authorized_keys.d/pentaxis93")
    babbie.succeed("grep -qF 'AAAAC3NzaC1lZDI1NTE5AAAAIDhBMUeIzDqGBMRaz8OP7dnSv1xXZS4145xRLx0a7BCI' /etc/ssh/authorized_keys.d/pentaxis93")
    # NixOS also emits a blank line for the empty authorizedKeys.keyFiles list.
    babbie.succeed("test \"$(grep -cv '^[[:space:]]*$' /etc/ssh/authorized_keys.d/pentaxis93)\" -eq 2")
    # OpenSSH releases differ in option-name capitalization in -T output.
    babbie.succeed("sshd -T | grep -qix 'passwordauthentication no'")
    babbie.succeed("test \"$(hostname)\" = babbie")
    babbie.succeed("nix config show trusted-users | grep -qw pentaxis93")
    babbie.succeed("nix config show experimental-features | grep -qw flakes")
    babbie.succeed("test \"$(timedatectl show -p Timezone --value)\" = UTC")
  '';
}
