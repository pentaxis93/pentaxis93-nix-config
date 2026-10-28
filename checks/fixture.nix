{ lib, ... }:
{
  pentaxis93.local = "/var/lib/pentaxis93-local";
  nixpkgs.config.permittedInsecurePackages = [ "radicle-node-1.10.3" ];
  nixpkgs.config.allowUnfreePredicate = pkg: lib.getName pkg == "bws";
}
