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
Babbie imports `common`, `server`, `builder`, `beads`, `gascity`, `library` and `weforge-method` itself.

| Path | Responsibility |
| --- | --- |
| `hosts/babbie/default.nix` | Babbie's imports, host name, state version, workspace locations and Gas City's directory layout |
| `modules/common.nix` | The account, SSH access, locale, Nix settings and imports of the shared environment |
| `modules/terminal.nix` | Terminal packages, pinned agent harnesses and managed Claude Code settings |
| `modules/home.nix`, `modules/home/` | Home Manager configuration, tool settings, agent shortcuts and writable Codex settings |
| `modules/workspace.nix`, `modules/workspace/` | Method workspace configuration and Claude Code worktree hooks |
| `modules/radicle.nix`, `modules/tmux.nix`, `modules/podman.nix` | The account's node, tmux service and container environment |
| `modules/local-paths.nix`, `modules/local-paths.sh` | Directories held on the local filesystem and bound over their own paths |
| `modules/server.nix` | Headless defaults |
| `modules/builder.nix` | Nix daemon settings and remote build delegation |
| `modules/beads.nix`, `modules/beads/` | The planning store: pinned `bd` and Dolt, its Dolt server, the city's hub and the rigs' hubs directory |
| `modules/gascity.nix` | Gas City: the `gc` it is given, its runtime tools and the supervisor's user unit |
| `modules/weforge-method.nix` | The WeForge pack's programs and Babbie's `gc`, installed from the `weforge-method` input |
| `modules/device-tasks/sealing/` | The sealing's program, the one program Oreb's sealing key runs |
| `modules/library.nix`, `modules/library/` | The operator's reference library: the archive and its read-only mount at `/library/originals`, its reading tools and the hourly copy of its catalogue |
| `checks/`, `tests/` | Fixture configuration, VM test, focused tests and the check runner |

`common` imports `terminal`, `home`, `workspace`, `radicle`, `tmux`,
`podman` and `local-paths`, so hosts receive those together.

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
to its hub and publishes the city's onto Radicle. Nothing machine-wide
wires a session to the store either: Gas City gives each session it starts
its hooks, its context and the name it claims under.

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
WeForge's city during weforge-commons' `gascity-pilot` change. It installs the
`gc` that `pentaxis93.gascity.package` names, and `weforge-method` sets that
to the WeForge pack's carried build, `gc-unwrapped` from the `weforge-method`
input. The pack builds Gas City with the upstream fixes no release carries yet
and records each in its ledger, so Babbie runs that one build rather than a
second copy of its patches, which would drift from the first; `gc version`
reports that build's version. The pack's wrapped `gc` is not Babbie's, because
it sets the factory's own supervisor unit. `gascity` declares the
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

gc reports usage to an address compiled into it unless told not to, and the
operator decided on 2026-11-22 that this machine reports none, so
`DO_NOT_TRACK=1` and `GC_DISABLE_USAGE_METRICS=1` are in the unit's
environment and the machine's.

The unit also reads `~/.config/gascity/lane.env` when it exists. That file
turns on Gas City's proxied-native lane, in which gc answers its reads of a
store natively instead of starting a `bd` process for each, by holding
`GC_BEADS_PROXIED_NATIVE=1`; it is absent or empty while the lane is off. Only
the WeForge pack's main-line build of gc carries the lane; the release build,
1.5.1, does not read the variable, so the file changes nothing while Babbie
runs it. Nix does not write the file, so a deploy leaves the lane as it is: on
the main-line build the lane changes by editing the file and restarting the
unit, with no rebuild.

Babbie's host module lays out the pilot's directories: cities under
`~/cities`, checkouts flat under `~/src`, and the weforge city's
`.gc/worktrees`, gc's fixed worktree path, as a link to
`/var/mnt/worktrees/cities/weforge`, which keeps the city's worktrees on the
bounded worktrees dataset. gc creates the city itself in `~/cities/weforge`
when the operator runs `gc init` there.

## The library

The operator's reference library is read by its skill, which the
operator's own pack carries. The skill reads the catalogue at
`~/.local/share/library/CATALOGUE.md` and searches the originals at
`/library/originals`. `library-catalogue.timer`, a unit of the account,
keeps that copy at the library's `main` each hour, reading from this
node's own storage. It runs only where the storage holds the library, and
it fails where the storage holds it with no `main`. To refresh the copy at
once and see where it stands, run
`systemctl --user start library-catalogue.service` and
`journalctl --user -u library-catalogue -n 3`, which shows
`library-catalogue: at <commit>`. The library is a private repository with
no allow-list, so this node must stay one of its delegates.

The books are in `/var/lib/library/originals`, root's and readable by the
group `library`, which the account is in. They are mounted read-only at
`/library/originals`, where not even root writes without remounting it.
Until factory-machine's lockdown, the account still reaches root, by its
passwordless sudo and as a trusted Nix user, so a session could change the
books through `/var/lib`. Once the lockdown removes both, no session can.
The books are outside the home's backup and never in the Nix store: the
workstations' replicas are their recovery.

Only `admin` adds a book, from one of the operator's devices, with
passwordless sudo on this machine (the procedure has no terminal to ask for
a password, so `sudo -n` fails at once without it). The book goes over that
login into the archive's private staging under a fixed name, is checked
there against the SHA-256 on its card in the catalogue, and is then linked
into the archive under its own name, which travels on standard input and
so stays out of sudo's log. Set the three values and run it as a whole; the
parentheses keep a failure from closing your shell:

```sh
(
  set -euo pipefail
  host=HOST book=path/to/BOOK.epub sum=SHA256
  name=$(basename -- "$book")
  [[ $name =~ ^[A-Za-z0-9_,+][A-Za-z0-9._,+-]*\.epub$ ]] || { echo "rename the book first: $name" >&2; exit 1; }
  [[ $sum =~ ^[0-9a-f]{64}$ ]] || { echo "not a SHA-256: $sum" >&2; exit 1; }
  stage=$(ssh -n "admin@$host" 'sudo -n mktemp -d /var/lib/library/.staging/add.XXXXXX')
  echo "staging in $stage"
  ssh "admin@$host" "sudo -n tee '$stage/incoming' >/dev/null" < "$book"
  printf '%s\n' "$name" | ssh "admin@$host" "set -e
    echo '$sum  $stage/incoming' | sudo -n sha256sum -c --quiet -
    sudo -n chown root:library '$stage/incoming'
    sudo -n chmod 0440 '$stage/incoming'
    sudo -n sh -c 'read -r name; ln -- \"\$1\" \"/var/lib/library/originals/\$name\"' _ '$stage/incoming'
    sudo -n rm -rf -- '$stage'"
)
```

`ln` refuses an existing name, so a book is never replaced. The book's
name is its file's own, without a directory, and the rule keeps it safe to
quote, so it lands only in the archive. If a step fails, the book stays in the
staging directory the procedure printed, which only root can read; remove
that directory and start again. Never make a book writable to fix an
import.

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

The consumer may also set `pentaxis93.localPaths`, absolute directories held
on `pentaxis93.local` instead of the filesystem they appear in; it defaults
to none. `pentaxis93-local-paths.service` copies each, whole, to
`<local>/paths/<path>` at the first boot that declares it. Only then does it
move the original aside to `<path>.held-locally`, on the path's own
filesystem, and leave at the path an empty directory that only root may
enter. Every boot then binds the copy over the path, before the operator's
user manager starts, which requires each mount.

The held original is the record of the move. A moved path whose local copy
is missing fails rather than being copied anew from the original, and a
configuration without the mount finds the path unusable, so nothing runs on
a stale copy. A failed copy, or a failed mount of a moved path, keeps the
user manager down. A path is never copied while its owner, if not root, runs
any process. A path that does not exist is left alone and its mount
skipped, so it stays where it appears until a boot finds it; a symbolic link
is refused. The held original keeps the path's contents as they were at the
move; empty it once the move is proved, but keep the directory, since a
moved path without it fails rather than being taken for a fresh one.

A path that nests with another is refused too, in either direction: one
beneath a held path, one above a held path, two declared paths where one
holds the other, or one path declared twice. A copy first removes its local
target, so a path beneath a held one would erase part of that one's copy,
and a path above one would erase all of it. A held path is known by its held
original or, where that is gone, by the empty directory its move left. Paths
are compared as spelled, so a path that resolves elsewhere, through a link or
with `.` or `..`, is refused; declare it as it resolves. A path whose
surroundings cannot be read is refused rather than taken to nest with
nothing.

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

The flake exports ten checks under `checks.x86_64-linux`:

| Check | What it verifies |
| --- | --- |
| `toplevel` | Builds the fixture's NixOS system closure |
| `babbie` | Boots a VM and exercises the account, tools, services, workspace, containers and builder configuration with fixtures |
| `agent-scripts` | Claude Code status line behavior, plus status line shell linting |
| `agent-shortcuts` | The `cl` and `cx` shortcuts' Rust crate: its build and tests |
| `beads-pins` | The pinned `bd` and Dolt builds report their versions |
| `gascity-pins` | Babbie's `gc`, the pack's carried build, reports that build's version |
| `codex-settings` | The `codex-merge` Rust crate: its build and tests of merging declared settings into a writable Codex configuration |
| `library-tools` | The library's reading tools (`epub-utils`, `rga`, `unzip`) on fixture EPUBs, EPUB 3 and EPUB 2, that the check makes |
| `sealing-program` | The sealing's Rust crate: its build and its tests of the two words, the name's rule and the archive's check |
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
