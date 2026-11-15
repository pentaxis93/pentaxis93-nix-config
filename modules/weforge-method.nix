# The WeForge pack's programs (weforge-forge, weforge-bridge,
# weforge-merged-check, weforge-move-parts, weforge-hand, weforge-channel,
# weforge-watchdog, weforge-stop, weforge-close, weforge-wake,
# weforge-derive, weforge-evidence-check, weforge-capacity, weforge-pin) are
# installed here, from weforge-method's flake, so the city's orders, the
# publish formula's gate and the pack's commands find them by name on the
# system PATH. They also join the supervisor's tool directory, because a
# step's exec check gets only gc's whitelist PATH, and the publish gate runs
# weforge-merged-check.
# A pack change reaches Babbie through this input's `rev` in flake.nix.
inputs:
{ pkgs, ... }:
let
  weforge-method = inputs.weforge-method.packages.${pkgs.stdenv.hostPlatform.system}.default;
in
{
  environment.systemPackages = [ weforge-method ];
  pentaxis93.gascity.supervisorPackages = [ weforge-method ];
}
