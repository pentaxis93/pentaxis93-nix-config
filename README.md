# pentaxis93-nix-config

NixOS configuration for the operator's machines. This first commit holds the
[design](docs/superpowers/specs/2026-10-28-pentaxis93-nix-config-design.md)
and [implementation plan](docs/superpowers/plans/2026-10-28-pentaxis93-nix-config.md);
the host modules follow in later tasks.

| Planned host | Role | Deployment |
| --- | --- | --- |
| `babbie` | Development machine and Radicle node | NixOS guest of `metal-1`, deployed by weforge-infra |

The check runner is added in a later task. Checks are run with:

```sh
tests/run                  # all checks
tests/run --quick          # skip VM tests
tests/run --check NAME     # a named check
```

On a controller without Nix, after the wrapper support and worktree are in
place, set these variables before running checks:

```sh
export NIX=/var/home/core/src/weforge-infra/bin/nix
export WEFORGE_INFRA_EXTRA_CHECKOUT=/var/mnt/scratch/worktrees/pentaxis93-nix-config/babbie-host
export NIX_CHECK_STORE=$(root=/var/home/core/src/weforge-infra; . "$root/bootstrap/builder"; printf %s "$builder_store")
```
