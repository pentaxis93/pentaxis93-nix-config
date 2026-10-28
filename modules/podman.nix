{ config, ... }:
let
  local = config.pentaxis93.local;
in
{
  virtualisation.podman = {
    enable = true;
    dockerCompat = true;
    defaultNetwork.settings.dns_enabled = true;
  };

  virtualisation.containers.storage.settings.storage.rootless_storage_path =
    "${local}/containers/$USER";

  systemd.tmpfiles.rules = [
    "d ${local}/containers 0755 root root -"
    "d ${local}/containers/pentaxis93 0700 pentaxis93 users -"
  ];
}
