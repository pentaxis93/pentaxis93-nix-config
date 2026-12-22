# The WeForge pack's programs (weforge-forge, weforge-bridge,
# weforge-merged-check, weforge-move-parts, weforge-hand, weforge-channel,
# weforge-watchdog, weforge-stop, weforge-close, weforge-wake,
# weforge-derive, weforge-evidence-check, weforge-capacity, weforge-pin,
# weforge-policy, weforge-launch, weforge-own-pack, weforge-wait,
# weforge-benchmark and weforge-city-move), as the pack's docs/delivery.md
# lists them, are installed here, from weforge-method's flake package, so the
# city's orders, the publish formula's gate and the pack's commands find them
# by name on the system PATH. They also join the supervisor's tool directory,
# because a step's exec check gets only gc's whitelist PATH, and the publish
# gate runs weforge-merged-check.
# The machine's gc is the pack's carried build too, `gc-unwrapped`: the pack's
# ledger records each Gas City patch that build carries, so taking it here
# leaves one copy of each. The pack's wrapped `gc` is not the machine's, since it
# sets the factory's own supervisor unit.
# The programs' package is taken by its name, `weforge-method`, rather than as
# the flake's `default`: the default becomes the installed factory, which holds
# no weforge-pin, and this system gives the city its programs until the city
# moves to WeForge's hosting.
# A pack change reaches the machine through this input's `rev` in flake.nix.
inputs:
{ pkgs, ... }:
let
  packages = inputs.weforge-method.packages.${pkgs.stdenv.hostPlatform.system};
  inherit (packages) weforge-method;
in
{
  environment.systemPackages = [ weforge-method ];
  pentaxis93.gascity.supervisorPackages = [ weforge-method ];
  pentaxis93.gascity.package = packages.gc-unwrapped;
}
