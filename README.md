# pentaxis93-nix-config

This public repository declares the NixOS environment of the operator's
machines: the `pentaxis93` account, its terminal tools and Home Manager
configuration, a Radicle node, a persistent tmux seat and rootless Podman.
Its first host, Babbie, is a development guest on `metal-1` that also holds
WeForge's planning store and runs Gas City; weforge-infra imports the host
module and supplies the infrastructure around it.

The Radicle repository ID is `rad:z4CJuBukmtGdmNLCdVSGj5dRAWn5s`. Its
[public seed](https://seed.weforge.build/z4CJuBukmtGdmNLCdVSGj5dRAWn5s.git)
provides an HTTPS Git URL that can be fetched without credentials or the
tailnet.

## Repository layout

`hosts/<name>` holds a machine's own facts and its imports. `modules/common.nix`
is what every host gets; everything else is a module a host imports by name.
Babbie imports `common`, `server`, `builder`, `beads`, `gascity` and `weforge-method` itself.

| Path | Responsibility |
| --- | --- |
| `hosts/babbie/default.nix` | Babbie's imports, host name, state version, workspace locations and Gas City's directory layout |
| `modules/common.nix` | The account, SSH access, locale, Nix settings and imports of the shared environment |
| `modules/terminal.nix` | Terminal packages, pinned agent harnesses and managed Claude Code settings |
| `modules/home.nix`, `modules/home/` | Home Manager configuration, tool settings, agent shortcuts and writable Codex settings |
| `modules/workspace.nix`, `modules/workspace/` | Method workspace configuration and Claude Code worktree hooks |
| `modules/radicle.nix`, `modules/tmux.nix`, `modules/podman.nix` | The account's node, tmux service and container environment |
| `modules/server.nix` | Headless defaults |
| `modules/builder.nix` | Nix daemon settings and remote build delegation |
| `modules/beads.nix`, `modules/beads/` | The planning store: pinned `bd` and Dolt, its Dolt server, the city's hub, the rigs' hubs directory and session hooks |
| `modules/gascity.nix`, `modules/gascity/` | Gas City: pinned `gc`, its runtime tools and the supervisor's user unit |
| `modules/weforge-method.nix` | The WeForge pack's programs, installed from the `weforge-method` input |
| `checks/`, `tests/` | Fixture configuration, VM test, focused tests and the check runner |

`common` imports `terminal`, `home`, `workspace`, `radicle`, `tmux` and
`podman`, so hosts receive those together.

`beads` holds WeForge's planning store, whose scopes belong to the weforge
city during weforge-commons' `gascity-pilot` change: one database per scope on
one Dolt server, the city's `wf` and one for each rig. It pins `bd` 1.3.2 and
Dolt 2.6.2 to their release builds, because every machine that syncs the store
must run the same pair. It runs the Dolt server on
`~/.local/share/weforge/beads/weforge-commons/.beads/dolt`, a name kept from
the store's old checkout, keeps a bare hub for the city's scope that Mani and
Oreb sync through over ssh, and lays out `~/.local/share/weforge/beads/hubs`
for the rigs' hubs. Nothing machine-wide names a scope: gc names the store of
each session and order, and the WeForge pack's bridge order syncs every scope
to its hub and publishes the city's onto Radicle. Every session starts with
`bd prime`'s view of the work and names itself in the store: Claude Code
through a `SessionStart` hook, Codex through `/etc/zshenv`. A Claude Code or
Codex session that Gas City started keeps the name gc gave it instead, because
gc's claims check the bead's assignee against that name. Codex's own Beads
hooks are merged into `~/.codex/hooks.json`, where Codex runs them once the
operator has trusted them in an interactive session; a new `bd` store path
asks for that trust again.

The store was bootstrapped by hand, once, at the cutover. The city's hub is
`git+ssh://pentaxis93@babbie.tailee4ebe.ts.net/var/home/pentaxis93/.local/share/weforge/beads/hub.git`.
Every machine reads the hub's address from its scope's `sync.remote`, and
Babbie, which syncs through the same address, needs its own key authorized
for the account. Dolt commits under the identity in
`~/.dolt/config_global.json`, which the cutover sets with
`dolt config --global --add user.name` and `user.email`. The Dolt server
listens on port 3307, which each scope's `.beads/metadata.json` names.
The
[design](docs/superpowers/specs/2026-10-28-pentaxis93-nix-config-design.md)
explains the architecture and its decisions.

`gascity` prepares Babbie for Gas City, which runs agent sessions for
WeForge's city during weforge-commons' `gascity-pilot` change. Gas City is not
in nixpkgs, so it builds `gc` 1.5.1 from the release's source with one upstream
fix that no release carries yet, #7497, which keeps expanded workflow latches
out of worker claims; `gc version` reports `1.5.1+7497`. It declares the
tools gc requires beside it: tmux, jq, git, `flock`, `pgrep` and `lsof`. gc's
machine-wide supervisor runs as the account's user unit `gascity`, whose log
is in `journalctl --user -u gascity`. The unit is not named
`gascity-supervisor`, because gc treats a unit of that name as one it
installed and would stop it destructively in `gc supervisor uninstall`. `GC_SUPERVISOR_SYSTEMD_UNIT` and
`GC_SUPERVISOR_SYSTEMD_SCOPE` hand its lifecycle to that unit, so `gc start`
and `gc supervisor start` drive it and `gc supervisor install` writes no unit
of its own. The city's agents run as tmux sessions under the supervisor, and
the unit is set up to keep them through its own lifecycle:

- A deploy that changes the unit neither restarts nor stops it. A new `gc`
  takes effect at the unit's next restart, which keeps the sessions as the
  next point describes.
- A stop or restart signals only the supervisor's own process, and
  `GC_SUPERVISOR_PRESERVE_SESSIONS_ON_SIGNAL=1` tells gc not to drain the
  sessions itself. The tmux sessions outlive the stop, and the supervisor
  adopts them again when it starts.
- An agent killed for memory leaves the supervisor running. A second
  supervisor that cannot take gc's API port exits with code 3 and is not
  restarted.

The supervisor starts through a login zsh, like the tmux seat, so that its
sessions find `~/.local/bin` and the harnesses. No planning store's `BEADS_*`
variable reaches it or its sessions: gc names each session's store itself.
Babbie's host module lays out the pilot's directories: cities under
`~/cities`, checkouts flat under `~/src`, and the weforge city's
`.gc/worktrees`, gc's fixed worktree path, as a link to
`/var/mnt/worktrees/cities/weforge`, which keeps the city's worktrees on the
bounded worktrees dataset. gc creates the city itself in `~/cities/weforge`
when the operator runs `gc init` there.

## Consumption by weforge-infra

Add this flake as an input using the public seed, with its `nixpkgs` following
the consumer's input:

```nix
inputs.pentaxis93-nix-config = {
  url = "git+https://seed.weforge.build/z4CJuBukmtGdmNLCdVSGj5dRAWn5s.git";
  inputs.nixpkgs.follows = "nixpkgs";
};
```

The flake pins `nixpkgs` to `nixos-26.05` and Home Manager to
`release-26.05`, with Home Manager following `nixpkgs`. The `llm-agents`
input keeps its own unstable pin so its harness packages use the revision
tested upstream.

weforge-infra imports `inputs.pentaxis93-nix-config.nixosModules.babbie`
into its guest configuration. Both `nixosModules.babbie` and
`nixosModules.common` are `lib.modules.importApply` values carrying this
flake's Home Manager and `llm-agents` inputs. The consumer imports Babbie
once; it does not need to supply those inputs through module arguments or
import `common`, `server` or `builder` separately.

The modules use the importing system's `pkgs`. They set no
`nixpkgs.pkgs`, `nixpkgs.config`, `nixpkgs.overlays` or `microvm.*` options
and import no sops-nix or microvm.nix modules. The consumer must permit
the insecure package `radicle-node-1.10.3` and the unfree package `bws` in
its own `nixpkgs.config`; [checks/fixture.nix](checks/fixture.nix) shows
both permissions for this flake's checks.

The consumer admits the node's listen port through its firewall wherever
it exposes the node.

The consumer supplies the following options, which have no defaults:

| Option | Meaning |
| --- | --- |
| `pentaxis93.local` | Mount point of a local, non-virtiofs filesystem for writable upper layers, including container storage and Nix build directories |
| `pentaxis93.radicle.listen` | Addresses on which the account's Radicle node listens |
| `pentaxis93.radicle.externalAddresses` | Addresses the node advertises to peers |
| `pentaxis93.builder.enable` | Whether the guest delegates builds to the remote builder |
| `pentaxis93.builder.hostName` | SSH host name of the remote builder |
| `pentaxis93.builder.sshUser` | SSH user for the remote builder |
| `pentaxis93.builder.publicHostKey` | Base64 encoding of the builder's complete SSH public host key line |
| `pentaxis93.builder.keyFile` | Root-readable SSH private key path outside the Nix store |

`hosts/babbie` sets `pentaxis93.workspace.scratch` and
`pentaxis93.workspace.worktrees`, the locations for temporary work and Git
worktrees. These are host facts rather than inputs weforge-infra must supply.

`nixosConfigurations.babbie` is a standalone fixture configuration for
evaluation and builds. It uses the exported module with `checks/fixture.nix`
and a root filesystem declaration; the deployed Babbie belongs to
weforge-infra. Delivery here uses Radicle patches to `main`; weforge-infra
deploys a merged change by bumping its flake input.

## Checking a change

Run checks from the repository root:

```sh
tests/run                       # all checks and Nix formatting
tests/run --quick               # skip the Babbie VM test
tests/run --check NAME...        # selected checks only
```

For selected checks, pass each name as a separate argument, for example
`tests/run --check agent-scripts codex-settings`. The runner stops at the
first failure and prints `tests/run: all passed` on success.

The flake exports eight checks under `checks.x86_64-linux`:

| Check | What it verifies |
| --- | --- |
| `toplevel` | Builds the fixture's NixOS system closure |
| `babbie` | Boots a VM and exercises the account, tools, services, workspace, containers and builder configuration with fixtures |
| `agent-scripts` | Claude Code status line behavior, plus status line shell linting |
| `agent-shortcuts` | The `cl` and `cx` shortcuts' Rust crate: its build and tests |
| `beads-pins` | The pinned `bd` and Dolt builds report their versions |
| `gascity-pins` | The pinned `gc` build reports its version |
| `codex-settings` | The `codex-merge` Rust crate: its build and tests of merging declared settings and the planning store's hooks into a writable Codex configuration |
| `worktree-hooks` | Worktree creation and removal hooks |

The runner uses the installed Nix, or the executable named by `NIX`. On a
controller without Nix, use weforge-infra's wrapper with these exports in
the same shell:

```sh
export NIX=/var/home/core/src/weforge-infra/bin/nix
export WEFORGE_INFRA_EXTRA_CHECKOUT="$PWD"
export NIX_CHECK_STORE=$(root=/var/home/core/src/weforge-infra; . "$root/bootstrap/builder"; printf %s "$builder_store")
```

Run from the checkout being checked: the canonical checkout or any worktree
of it. The wrapper evaluates locally and sends
builds and VM tests to `metal-1` through `NIX_CHECK_STORE`. Run one Nix
command at a time, check `free -m` before heavy evaluation, and stop if
less than 1 GiB is available. To format tracked Nix files, run
`$NIX fmt -- $(git ls-files '*.nix')` with the wrapper exports above.

## Deployment boundary

Secrets and deployment listen addresses do not belong in this public
repository. weforge-infra supplies them through the consumer options and
owns the guest's shell: its grant, volumes, backup, health checks and
secret provisioning. This repository declares the environment inside that
shell; its fixture checks exercise that environment without deployment
credentials.

Oreb and Mani are planned for December, with their own host facts and
imports of `common` and a new desktop module; their desktop configuration,
node addresses, builder use and retirement of `pentaxis93-dotfiles` remain
December's decisions.

## Contributing

The decisions that bind more than one WeForge repository, this one included,
are recorded in WeForge Commons, a public Radicle repository
(`rad:z4AwmzGV2fgzyck7sCvy8cwNqeJpY`): clone it with `rad clone
rad:z4AwmzGV2fgzyck7sCvy8cwNqeJpY` or read it at
<https://weforge.build/nodes/seed.weforge.build/rad:z4AwmzGV2fgzyck7sCvy8cwNqeJpY>.
Anyone may propose a decision, or a change to one, there by opening an issue or
a patch.
