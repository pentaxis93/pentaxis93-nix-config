{ lib, ... }:
{
  pentaxis93.local = "/var/lib/pentaxis93-local";
  pentaxis93.radicle.listen = [ "192.0.2.10:8776" ];
  pentaxis93.radicle.externalAddresses = [ ];
  nixpkgs.config.permittedInsecurePackages = [ "radicle-node-1.10.3" ];
  nixpkgs.config.allowUnfreePredicate = pkg: lib.getName pkg == "bws";
}
