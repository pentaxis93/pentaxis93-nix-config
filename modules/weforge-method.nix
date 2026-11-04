# The WeForge pack's programs (weforge-forge, weforge-bridge,
# weforge-move-parts, weforge-merged-check) are installed here, from
# weforge-method's flake, so the city's order, the publish formula's gate and
# `gc weforge-method move-parts` find them by name on the system PATH. A pack
# change reaches Babbie through this input's `rev` in flake.nix.
inputs:
{ pkgs, ... }:
{
  environment.systemPackages = [
    inputs.weforge-method.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];
}
