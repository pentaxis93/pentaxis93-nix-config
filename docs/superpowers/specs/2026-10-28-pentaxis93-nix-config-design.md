# pentaxis93-nix-config and the `babbie` host module

`pentaxis93-nix-config` is the public repository that declares the interior
of every machine the operator owns, with `babbie` as its first host. The
guest design in weforge-infra (branch `babbie-guest`,
`docs/superpowers/specs/2026-10-24-babbie-guest-design.md`) declares the
guest and records the whole shape of Babbie's rebuild; its sections
"Accounts and state", "The identity and the node" and "Ground for drain and
resume" are inputs this design owns from here. The handover brief of 28
October 2026 is this design's whole context from the conversation that
preceded it.

This document is written in weforge-ecosystem because its home,
`pentaxis93-nix-config`, does not exist yet. It moves to that repository with
its first commit, which this change makes, and this copy is then deleted.

## Intent

Babbie is the operator's development machine and the home of the Radicle
node that is a delegate of WeForge's repositories. It is being rebuilt as a
NixOS guest of `metal-1` so that subsequent CI work can run on it.
weforge-infra's guest design declares the guest's shell: its grant, its
volumes, its backup, its checks, its secrets. This project declares what is
inside: the account, the home, the node, the seat the agents and the
operator work from, the tools, the Nix daemon.

The interior is declared where the operator's machines are declared, in one
public repository, because Babbie is one of three machines that must be the
same machine to the operator. Oreb and Mani join later, when they move to
NixOS, with desktop environments on the same base. The operator's rule:
Babbie is the same configuration minus a desktop; at the least the terminal
environment is identical on all three.

Two things changed in this design's brainstorm, both the operator's
decisions on 28 October 2026, and both recorded in the operator's own
records:

- **The new Babbie never runs chezmoi.** The decision of 27 October that
  chezmoi stays through the rebuild, with Home Manager considered when the
  workstations join later, is replaced. chezmoi remains only to serve the
  old workstations until they move to NixOS; the new Babbie's home is
  declared in Nix from the first boot. The NixOS profile planned for
  `pentaxis93-dotfiles` is cancelled: it has no purpose.
- **The home is Home Manager, inside this flake**, as a NixOS module, so one
  declaration and one deploy carry the machine and the home.

The other 27 October decisions stand: harness-native seat, tmux as a user
unit of the lingering account, Agent View as the dashboard, worktrees made by
the harness, clean exit by discipline, harnesses from `numtide/llm-agents.nix`
as a separate flake input, two ways in (SSH into tmux, Remote Control),
tailnet only, pins split by change frequency, the identity carried by
Gazette's pattern.

## Goals

1. A public Radicle repository, `pentaxis93-nix-config`, served by the seed,
   that weforge-infra pins as a flake input at the seed's HTTPS URL and
   imports as a NixOS module for the `babbie` guest.
2. One host module, `babbie`, that composes with weforge-infra's guest
   mixins without knowing them, and that a VM test with fixture keys and no
   network can boot and check.
3. The operator's account, `pentaxis93`, with its home on the state volume
   and its whole configuration declared: shell, git, SSH, tmux, editors,
   agent shortcuts and status line, the harnesses' settings.
4. The Radicle node as the account's own service, configured as the old
   Babbie's node, inventing no identity.
5. The interim development seat as decided: a tmux server up at boot, the
   harnesses installed and pinned, worktrees and scratch where the Method
   expects them, rootless Podman.
6. A Nix daemon that evaluates in the guest and builds on `metal-1`.
7. A base that Oreb and Mani adopt later by adding a host directory and a
   desktop module, moving nothing already declared.

## Non-goals

- The guest's grant, volumes, datasets, backup, checks, tailnet enrollment,
  secrets and cutover gate. weforge-infra's guest design owns them; this
  design names what it needs from them.
- Drain and resume. A later change in this repository, after the cutover.
- The desktop environments and the hosts `oreb` and `mani`. They join later;
  this design keeps the split ready and declares nothing for them.
- Switching Superpowers' worktree step off in the WeForge Method overlay. The
  Interim seat names it; it is a change to weforge-method, worked from there
  as its own change ([ADR 0003](../../adr/0003-one-home-repository-per-change.md)).
- Pinning weforge-method or Superpowers as flake inputs. Both reach Babbie as
  they do today, by their plugin mechanisms, from checkouts the operator
  keeps; this design declares only the managed setting that names the
  Method's checkout.
- The reference library's originals on Babbie. The old Babbie reached them
  through an Orca mount, and Orca is gone; where Babbie's copy lives is a
  follow-up for pentaxis93-library, not this design.
- The `src` cleanup and the canonical repository set.

## Anti-goals

- A secret, a credential, a ping URL, a tailnet IP address or a Storage Box
  detail in the public repository.
- The module reaching into weforge-infra: a reference to `config.sops`, to a
  microvm option, to a tenant grant, or to any argument the module system does
  not supply by itself.
- A second home layer on Babbie beside Home Manager: a chezmoi apply, a
  dotfiles clone, a file in the home that two things write.
- A harness that updates itself, or a floating input. Every input is locked;
  the harnesses move by a bump of `llm-agents`'s lock on their own cadence.
- A Babbie-only shape for anything the workstations will share. What is
  Babbie's alone is in `hosts/babbie` or a module `hosts/babbie` imports and
  the workstations will not.
- Anything of the old governance layer: a launcher wrapping the harnesses, a
  skill projector, a rules runtime. The operator judged it toxic; nothing of
  it enters the new machine, by any door.

## Constraints

- **Public.** Every file in the repository is readable by anyone. Public SSH
  keys, Radicle node IDs and tailnet DNS names are not secrets and may
  appear; tailnet IP addresses may not, and listen addresses therefore come
  from the consumer.
- **One nixpkgs.** weforge-infra makes this flake's `nixpkgs` follow its own
  (`nixos-26.05`), so one revision builds the host and every guest. The
  module takes `pkgs` from whatever system imports it and sets neither
  `nixpkgs.pkgs` nor `nixpkgs.config`.
- **`llm-agents` does not follow nixpkgs.** Its README is explicit that
  following a stable release "will break eventually". It keeps its own
  `nixpkgs-unstable` pin, which costs a second evaluation and buys numtide's
  binary cache and the combination its CI tested.
- **The root is immutable; `/var` is virtiofs.** The home, the Radicle home
  and all mutable state sit under `/var`. An overlay or container storage
  cannot have virtiofs as its upper layer: the Nix store overlay and
  Podman's rootless storage each need a local filesystem the guest provides,
  which weforge-infra's guest design mounts.
- **A change to the interior restarts the guest.** weforge-infra builds the
  guest into the host's closure and restarts a guest whose closure changed.
  No unit flag keeps a session alive across such a deploy; the later
  drain-and-resume work in this repository addresses that. The tmux unit's
  flags protect only against switches inside the guest and cost nothing.
- **`radicle-node` is marked insecure in nixpkgs** since September 2026.
  weforge-infra already permits `radicle-node-1.10.3`; the permit stays
  there, and the public flake's own `nixosConfigurations.babbie` carries the
  same permit for its checks.
- **The VM test runs offline with fixture keys.** Everything the module
  needs from outside is an option the test can set to a fixture.
- **Pure evaluation must fetch the input** from `metal-1`, from the
  controller and from a workstation in recovery, without the tailnet or a
  credential: the seed's HTTPS URL, as weforge-infra's guest design settled.
  In recovery the input is overridden to the workstation's canonical
  checkout.

## Approaches considered

Three ways to carry the home and the machine, weighed on 28 October 2026
after two research sweeps over the open-source conventions (see "Sources")
and the library (see "Library").

**Home Manager inside the flake, one deploy** (chosen). The machine and the
home are one NixOS configuration; `home-manager.users.pentaxis93` declares
the home with `useGlobalPkgs` and `useUserPackages`, so one nixpkgs serves
both and the VM test sees the home. Home Manager has the modules this home
needs, including `programs.codex` with a switch for the settings file the
harness writes to itself; Claude Code's Nix-owned settings go through its
own managed tier, as "The home" says. The workstations take the identical
home when they join later. Trade-off: a second module system to learn and
one more input, bound inside this flake so the consumer never sees it; the
agent shortcuts and status line are ported from chezmoi templates into
declarations.

**chezmoi over a Nix-declared package set**, the plan of 24 and 27 October.
Nix declares the machine and the packages; chezmoi keeps carrying the rc
files, as it does on the workstations today; Home Manager is considered when
the workstations join later. Trade-off: two declaration systems on one
machine, a home that exists only after `chezmoi apply` has run, a VM test
that cannot see the home, and the workstations' chezmoi templates carrying
the private facts this repository keeps out. Rejected by the operator on 28
October: chezmoi was only ever a weak substitute for Nix, and the new Babbie
should never run it.

**NixOS only, no Home Manager.** System-wide `programs.zsh`,
`environment.etc."tmux.conf"`, `environment.systemPackages`, per-user files
by tmpfiles rules (stapelberg's and Lassulus's style). The smallest
dependency set. Trade-off: everything under `~/.config` becomes hand-rolled
plumbing, the harnesses' mutable settings have no idiom, and it rebuilds the
kludge chezmoi was. Set aside.

Within the chosen approach, three narrower choices were put to the operator
and decided:

- **Layout.** `hosts/` and `modules/` from day one and nothing more, over a
  flat two-file repository refactored when the workstations join later, and
  over a full starter skeleton with `lib/mkHost`, `pkgs/`, `overlays/` and
  option-gated roles. Two more hosts are scheduled and the module boundary
  is required now, so the split is already paid for; the machinery is not.
- **The node.** A user unit of `pentaxis93` with `config.json` rendered from
  Nix, over a system unit with `User=` (Gazette's pattern, which would need
  `RAD_HOME` set by hand and carries nothing to the workstations) and over a
  unit whose configuration another layer places.
- **Home Manager as a NixOS module**, over standalone `homeConfigurations`
  applied by the user (a second deploy path, a second evaluation, and a home
  the VM test cannot see).

The library's positions, read for the layout: *Mastering Terraform* contrasts
a folder per environment, which lets environments drift, with one code base
and a values file per environment, which keeps them consistent; and it asks
that a module earn its place by making its consumer's life easier, with a
simple interface declared in one place, letting patterns emerge rather than
building a framework first. *The Software Architect Elevator* names the
machine that matches no standard configuration a snowflake, a risk rather
than a pet. The chosen layout is the second shape in Tinderholt's contrast,
with the hosts as the values files.

## The design

### The repository

`pentaxis93-nix-config` is a public Radicle repository created on the seed by
`rad init`, in the same change that writes its first commit. It is a member
of the ecosystem, since agents develop in it: the change adds its row to
weforge-ecosystem's README and puts in its `AGENTS.md` the sentence that
points its sessions to weforge-ecosystem, and selects the Superpowers
integration in `.weforge/method.toml` as every member does.

```
flake.nix  flake.lock  README.md  AGENTS.md  .weforge/method.toml
hosts/babbie/default.nix      # imports; hostName; what is Babbie's alone
modules/common.nix            # every host: nix settings, locale, sshd,
                              #   the account, imports of terminal and home
modules/terminal.nix          # the terminal environment's packages and
                              #   system-level programs
modules/home.nix              # Home Manager for pentaxis93
modules/server.nix            # headless defaults
modules/radicle.nix           # the node as the account's user unit
modules/tmux.nix              # the tmux server as the account's user unit
modules/podman.nix            # rootless Podman
modules/builder.nix           # the Nix daemon, the store overlay's use,
                              #   metal-1 as remote builder
checks/                       # the repository's own check, run by tests/run
```

No `lib/`, `pkgs/`, `overlays/` or `mkHost` until a third host makes the
`nixosConfigurations` block repetitive. `hosts/babbie/default.nix` is an
import list plus Babbie's own facts; `modules/common.nix` is what every host
gets, the one hard rule of the layout: what is not common is a module a host
imports by name. `modules/desktop.nix` and `hosts/{oreb,mani}` arrive later.

Inputs: `nixpkgs` at `nixos-26.05`; `home-manager` at `release-26.05`,
following `nixpkgs`; `llm-agents` at `github:numtide/llm-agents.nix`, not
following anything. Outputs:

- `nixosModules.babbie`, a path: `./hosts/babbie`. The module weforge-infra
  imports. It imports `modules/common.nix` and the Babbie-specific modules
  itself, so the consumer imports one thing.
- `nixosModules.common`, a path, for the workstations and for anyone reading.
- `nixosConfigurations.babbie`: `nixpkgs.lib.nixosSystem` over
  `self.nixosModules.babbie` plus a small file setting what the module
  requires (fixture values for the listen address and the builder key, a
  root filesystem) and the insecure permit, so the flake evaluates and
  builds on its own for `nix flake check` and the repository's check. It is
  never deployed; the deployed Babbie is weforge-infra's.
- `checks.x86_64-linux`: the configuration's `toplevel` and the VM test
  below.

Home Manager and `llm-agents` are bound inside the flake: the module files
that need them are functions of the input, applied in `flake.nix`, so the
exported module carries this flake's locked revisions whatever `specialArgs`
the consumer passes. weforge-infra may still drive the harness pin from its
side with `pentaxis93-nix-config.inputs.llm-agents.follows` if it ever wants
to; by default it bumps this repository and then its own lock.

### The interface to weforge-infra

The module uses only the arguments the module system supplies: `config`,
`lib`, `pkgs`, `options`. It does not set `nixpkgs.pkgs`, `nixpkgs.config`,
`nixpkgs.overlays` or any `microvm.*` option, and it imports no module of
sops-nix or microvm.nix. Everything only the private side knows is an option
under `pentaxis93.*` with no default:

| Option | Set by weforge-infra to | Set by the VM test to |
|---|---|---|
| `pentaxis93.radicle.listen` | the guest's tailnet address and port | `[ ]` |
| `pentaxis93.radicle.externalAddresses` | `babbie.tailee4ebe.ts.net:8776` | `[ ]` |
| `pentaxis93.builder.enable` | `true` | `true`, so the test exercises the module |
| `pentaxis93.builder.hostName`, `.sshUser`, `.publicHostKey` | the host's address on the guests bridge, `admin`, its host key | `builder.invalid`, `admin`, a fixture key |
| `pentaxis93.builder.keyFile` | `config.sops.secrets."builder-key".path` | a fixture path; nothing builds in the offline test |
| `pentaxis93.local` | the mount point of one local, non-virtiofs filesystem for every writable upper layer the guest needs | a directory on the test disk |

The compute pool is the other half of this interface, and it runs the other
way: the brief's decision that the pool takes every cargo run means the
deployed Babbie is a pool client, and the client is weforge-infra's
`compute-client` mixin, whose package is private. weforge-infra's thin
module imports that mixin beside `nixosModules.babbie`; this module carries
no `cargo`, `rustc` or `rustup`, which the mixin asserts against, and the
workstations' local toolchains are a question for when they join later.
Which key the client uses on Babbie, the operator's own in the home or one
minted into the guest's sops file, is a choice for weforge-infra's guest
design.

Everything else has a value here. Where a value is a sensible default a host
may override, it is `lib.mkDefault`. weforge-infra's thin guest module
imports `inputs.pentaxis93-nix-config.nixosModules.babbie`, sets these
options, and composes the guest with its own mixins (backup paths, the
healthy check's conditions, the tailnet exposure without enrollment, the
volumes) as weforge-infra's guest design describes. The insecure permit for
`radicle-node` lives in weforge-infra's `nixpkgs.config`, where it already
is, and in this flake's own `nixosConfigurations.babbie`.

### The account

`users.users.pentaxis93`: a normal user with `uid = 1000` fixed, so
ownership on the virtiofs home and in the backup never drifts between
generations; home `/var/home/pentaxis93`, shell zsh, groups `wheel` and
`kvm`, `linger = true`, the operator's public SSH keys from Mani and Oreb as
authorized keys. `security.sudo.wheelNeedsPassword = false`: the account has
no password, since nothing reaches the machine but a key, and the guest is
the isolation boundary weforge-infra's guest design settled. (My call; the
alternative is a hashed password delivered by the consumer as a secret.)
`users.mutableUsers = false` comes from weforge-infra's base mixin on the
deployed Babbie and is set here too, so the public configuration stands on
its own.

The account lingers so that its user manager, and with it the tmux server
and the node, run from boot and survive logouts. A user unit of this account
starts at boot when it is `wantedBy = [ "default.target" ]`, which is the
lingering manager's target. NixOS installs `systemd.user.services` under
`/etc/systemd/user` for every account, and weforge-infra's `admin` account
logs in over SSH for deploys and checks, so each of this design's user units
carries `ConditionUser = "pentaxis93"`: `admin`'s manager starts no second
tmux server and evaluates no node.

The user manager's environment is what the tmux server, and every session
and background agent started inside it, inherit; nothing from an interactive
shell reaches them. Home Manager therefore declares `home.sessionPath` (for
`~/.local/bin`, where `cl` and `cx` live) and `home.sessionVariables`
(`EDITOR`, `PLAYWRIGHT_BROWSERS_PATH` and the rest), which it exports to
`environment.d` for the user manager as well as to the shell.

### The home

`modules/home.nix` imports Home Manager's NixOS module and declares
`home-manager.users.pentaxis93`, with `useGlobalPkgs` and `useUserPackages`
on. It ports what the dotfiles' server and workstation profiles share today,
from `pentaxis93-dotfiles`:

| Today (chezmoi) | In Home Manager |
|---|---|
| `.zshrc`, `.config/zsh/aliases.zsh`, `.config/zsh/functions/*` (less the desktop, Tor, VPN, Transmission and mpv functions, which are the workstations') | `programs.zsh` with `initContent` and `xdg.configFile."zsh/..."` from files kept in `modules/home/zsh/` |
| `.gitconfig`, `.gitignore` | `programs.git` |
| `.ssh/config` (the `mani`, `oreb`, `babbie` aliases) | `programs.ssh.matchBlocks`. `babbie` stays a plain entry (`HostName`, `User pentaxis93`), so `scp`, `rsync`, `git` and `ssh babbie <command>` keep working, as the gate's key copy and `src` population need; a second entry, `babbie-seat`, carries `RequestTTY yes` and `RemoteCommand tmux new-session -A -s main` for attaching to the seat |
| `.config/helix`, `.config/lazygit`, `.config/lf`, `.config/weechat` | `programs.helix`, `programs.lazygit`, `programs.lf`, `xdg.configFile` for weechat |
| `.local/bin/cx`, `.local/bin/cl`, `.local/lib/agent-shortcuts/agent_shortcuts.py` | `home.file` entries, the scripts kept in `modules/home/agent-shortcuts/`, calling the harnesses directly |
| The `claude` and `codex` shell functions (`p93-governance` launchers), `.local/bin/p93-governance`, `.sk/agents.toml` and the SkillKit installer | Dropped: the governance layer is not carried over (operator, 28 October 2026). Skills reach the harnesses through the WeForge Method plugin and the Superpowers marketplace, as the working agent home does today |
| `.claude/statusline-command.sh`, `.claude/settings.json` (merged by `modify_`) | The script as a `home.file`; every Nix-owned Claude Code setting (`statusLine`, `env`, `extraKnownMarketplaces`, `enabledPlugins`, the worktree hooks) in `/etc/claude-code/managed-settings.d/`, which Claude Code reads above every other file and never writes. `~/.claude/settings.json`, `~/.claude.json` and the per-project local files stay ordinary writable files in the home, so "don't ask again" and `/config` keep working; nothing in the home is a store symlink the harness would try to write |
| Codex configuration | `programs.codex.settings` with `mutableSettings` on, or, if `release-26.05` lacks the module, `home.packages` and an activation script that merges the declared keys into the writable file |
| `.playwright/cli.config.json` | `home.file` |
| `.config/systemd/user/radicle-node.service` (workstations) | `modules/radicle.nix`, below; the chezmoi unit retires when the workstations join later |
| `.config/weforge/workspace.toml` (written by the old Babbie's refresh) | `xdg.configFile`, naming `scratch = "/var/mnt/scratch"` and `worktrees = "/var/mnt/worktrees"`, the two bounded datasets in weforge-infra's guest design, so WeForge Method's route places work on them; `hosts/babbie` owns both mount points to the account by tmpfiles rules, since a virtiofs root arrives owned by root |
| `converge-packages.sh`, `install-bw.sh`, `install-bws.sh`, `converge-fcos-tailscale`, the herdr configuration, the `dev` toolbox function | Dropped: packages are Nix's; herdr and the toolbox are gone |

The harnesses' settings files are the one place Home Manager's read-only
store files would fight the tools: Claude Code and Codex write to their own
settings. For Claude Code the answer is its managed settings tier: files
under `/etc/claude-code/managed-settings.d/`, declared with
`environment.etc`, take precedence over every user and project file and are
never written by the harness, so the home's own files stay writable with no
merging. Only what is Nix's goes there, since a managed key cannot be
changed at runtime: the status line, `env`, the marketplaces and plugins, the
worktree hooks below. Permission rules stay out of it. Codex has no such
tier, so its configuration goes through Home Manager's `mutableSettings`,
which places a copy the tool may edit and re-merges the declared keys on each
apply, the behaviour the chezmoi `modify_` script gives today.

Secrets the home holds today, the Bitwarden token file and the operator key
the controller uses, are not declared; they are state on the volume, placed
by the operator at the gate's step 4 in weforge-infra's guest design.

### The terminal environment

`modules/terminal.nix` is imported by `common`, so every host has it
unconditionally. It sets `programs.zsh.enable`, `programs.direnv` with
`nix-direnv`, `programs.tmux.enable`, `programs.git.enable`, and
`environment.systemPackages` with the terminal set the dotfiles' shared
profile installs today, from nixpkgs: ripgrep, fd, fzf, jq, bat, lsd, zoxide,
tree, curl, git, openssh, rsync, lazygit, helix, lf, shellcheck, weechat, uv,
python3, gcc and the build tools the agents need short of Rust, playwright-cli
with its Chromium's libraries, bitwarden-cli and bws, radicle (the CLI the
account uses; the node's package is the same), tmux, podman-compose. No Rust
toolchain: cargo runs on the compute pool, and the client mixin refuses a
system that carries one. The exact list is the builder's, taken from
`home/.chezmoidata/packages.yaml`'s `server` surface and the workstation
entries that are not desktop. Packages go in `environment.systemPackages`
rather than the user's profile so that root's shell and system units see the
same tools; for a one-user machine the difference is small. (My call.)

`programs.nix-ld` is on, with the usual runtime libraries, as
weforge-infra's guest design asked. The harnesses no longer need it, but the
home still runs downloaded, glibc-linked binaries: Playwright's own
Chromium, the Pythons `uv` manages, npm and bun native modules. Where
nixpkgs has the Nix-native form, the builder prefers it
(`playwright-driver.browsers` with `PLAYWRIGHT_BROWSERS_PATH` at a version
matching `playwright-cli`); `nix-ld` is the floor under the rest. It is
pinned like everything else and needs no undoing later. (My call.)

The harnesses come from `llm-agents.packages.x86_64-linux.claude-code` and
`.codex`, in this module, with numtide's cache and key in
`nix.settings.extra-substituters` and `extra-trusted-public-keys`. Claude
Code's native binary runs on NixOS through llm-agents' own patching; no
`nix-ld` is needed. The wrapper sets `DISABLE_AUTOUPDATER=1`. `workmux`, also
in llm-agents, stays out until Agent View proves insufficient, as decided.

WeForge Method is installed as Claude Code's managed settings require:
`environment.etc."claude-code/managed-settings.d/weforge-method.json"`
declares the marketplace at `/var/home/pentaxis93/.local/share/weforge/method`
and enables the `weforge` plugin, beside the file that carries the home's
other Nix-owned Claude Code settings. The checkout at that path is state the
operator keeps, as today. Codex installs the plugin with its own commands,
from the same checkout.

The harness packages are taken as `llm-agents.packages.${system}.claude-code`
and `.codex`, never through `llm-agents.overlays`: the packages are built in
llm-agents' own nixpkgs, which is what numtide's cache holds and what keeps
`allowUnfree` out of the shared nixpkgs' evaluation.

### The node

`modules/radicle.nix` declares `systemd.user.services.radicle-node` for the
account. nixpkgs' `services.radicle` is not used: it hardcodes a `radicle`
system user and `/var/lib/radicle`, protects the home, and requires the
public key at evaluation time; it is a seed node's module.

- `ExecStart = radicle-node --force --listen <each address>`; `--force`
  clears a control socket left by an unclean stop, the failure nixpkgs' own
  unit and every published personal unit guard against.
- `RAD_HOME` is left at its default, `~/.radicle`, so `rad` in any shell and
  every agent session finds the control socket with no environment set.
- `ConditionPathExists = %h/.radicle/keys/radicle`: a guest without its key,
  as on first deploy, runs no node rather than inventing an identity. A
  failed condition is not a failed unit, so `Restart = on-failure` does not
  loop.
- `config.json` is rendered from Nix with `pkgs.formats.json` and checked at
  build time with `rad config --path`, as nixpkgs does, then installed into
  `~/.radicle/config.json` at `ExecStartPre` by `install -D -m 0644`,
  Gazette's pattern; a plain copy would carry the store's read-only mode and
  fail the next restart. The content
  is the old Babbie's, read live on 24 October: alias `babbie`, dynamic
  peers, Iris and Rosa as preferred seeds, `connect` entries for Mani's,
  Oreb's and the seed's nodes by their IDs and tailnet or public names,
  relay `auto`, default seeding policy `block`, the old limits; `listen` and
  `externalAddresses` from the options above.
- `wantedBy = [ "default.target" ]`; `network-online.target` is not available
  to a user unit, and at boot the tailnet address in `listen` is not bound
  until `tailscaled` is up, so the node fails its first starts. `Restart =
  on-failure` with `RestartSec = 2s` and `StartLimitIntervalSec = 0` lets it
  retry until the address exists instead of hitting systemd's start limit
  and staying failed, which would fail `babbie-healthy`. The alternative,
  `net.ipv4.ip_nonlocal_bind`, is left out: a retry is the smaller change.
- `ConditionUser = "pentaxis93"`, as for every user unit here.
- `RAD_PASSPHRASE` is empty: the key has no passphrase, checked 24 October.

The seeding allowlist is state, not configuration: the gate seeds the
canonical set after the node starts, as weforge-infra's guest design says.
Only `keys/radicle` and `keys/radicle.pub` cross from the old machine, by
the operator's hand, at the gate's step 7.

When the workstations join later, the same module replaces the chezmoi unit
and template; their `listen` is set in their host files, since a
workstation's host file naming its own tailnet IP is the constraint's
concern as much as Babbie's and is left to that design.

### The seat

`modules/tmux.nix` declares `systemd.user.services.tmux`: `Type = forking`,
`ExecStart = tmux new-session -d -s main`, `ExecStop = tmux kill-server`,
`KillMode = process`, `OOMPolicy = continue`, `Restart = on-failure`,
`ConditionUser = "pentaxis93"`, `wantedBy = [ "default.target" ]`,
`restartIfChanged = false`, `stopIfChanged = false`; `programs.tmux` sets
`destroy-unattached off`. `OOMPolicy = continue` matters: every session and
the harness's supervisor live in this one unit's cgroup, and systemd's
default policy stops the whole unit when the kernel kills any process in
it, so one runaway Chromium or test run would take every session down; with
`continue` the kernel reaps the one process and the server and the other
sessions survive. The `restartIfChanged` flags are
honoured for user units by `switch-to-configuration-ng` on 26.05, which since
April 2026 restarts changed user units of lingering users on a switch; a
switch then prints "NOT restarting the following user units: tmux.service".
On the deployed Babbie a change to the interior restarts the guest and the
flags never come into play; they cost nothing and are right for the
workstations, where switches run on the machine.

The two ways in need nothing else declared: `services.openssh` from `common`
(keys only, no passwords), the `babbie-seat` SSH entry in the home attaching
to the `main` session, and Remote Control, which the harness runs from inside
the tmux server. Sessions are dispatched by the harness's supervisor and
appear in Agent View; nothing of that is configuration.

Worktrees and scratch: weforge-infra's guest design mounts
`/var/mnt/worktrees` and `/var/mnt/scratch` as two bounded datasets, each
with its own quota; `workspace.toml` in the home names them, so the Method's
route and every skill that honours it place work there, and `hosts/babbie`
gives both mount points to the account by tmpfiles rules. The harness's own
worktrees go to the same place: left alone, `claude --worktree` and
background isolation create trees at
`<repository>/.claude/worktrees/<name>`, which on Babbie is inside `~/src`
on the backed-up, unbounded home. Claude Code's `WorktreeCreate` and
`WorktreeRemove` hooks replace that default: a command hook that creates
`/var/mnt/worktrees/<repository>/<name>` with `git worktree add` and prints
the path, and one that removes it. They are declared in the managed settings
file with the other Nix-owned Claude Code settings, since the location is
the machine's, not a preference. What remains for weforge-method is the
overlay change the Interim seat names: Superpowers' own worktree step
switched off, so the harness alone creates trees.

### Podman

`modules/podman.nix`: `virtualisation.podman.enable`, `dockerCompat`,
`defaultNetwork.settings.dns_enabled`. The account's subordinate ID range is
nixpkgs' default for a normal user; cgroups v2 and the lingering user manager
give rootless Podman its systemd cgroup manager. Rootless storage cannot live
on virtiofs, where the home is: `virtualisation.containers.storage.settings`
sets `rootless_storage_path` to `${pentaxis93.local}/containers/$USER`, and a
tmpfiles rule gives `${pentaxis93.local}/containers/pentaxis93` to the
account, since the mount arrives owned by root.

`pentaxis93.local` is one filesystem for every writable upper layer the
guest needs and virtiofs cannot carry: Podman's storage, the Nix daemon's
build directory below, and later the CI broker's and Ambient's VM state,
which need the same thing. One option and one volume rather than one per
consumer, so weforge-infra's guest design adds one block volume to the
guest, beside the store overlay's, and the subsequent CI work adds none.
(Raised by the research and the operator's review; weforge-infra's guest
design owns the volume and its size.)

### The Nix daemon and the builder

`modules/builder.nix`, enabled by `pentaxis93.builder.enable`:

- `nix.settings.sandbox = true`; `nix.settings.build-dir =
  "${pentaxis93.local}/nix-build"`, created by a tmpfiles rule, on the local
  volume rather than the tmpfs root, so a local build cannot fill the root
  and the RAM. `nix.settings.max-jobs = 0`: nothing builds locally but
  derivations marked `preferLocalBuild`.
- `nix.settings.trusted-users = [ "root" "pentaxis93" ]`, in `common`, so the
  account's `nix` commands honour a flake's `nixConfig` (the numtide cache
  among them) without warnings. The account has `sudo` already; this adds no
  power.
- `nix.distributedBuilds = true`, `builders-use-substitutes = true`, one
  `nix.buildMachines` entry from the options: `hostName`, `sshUser`,
  `sshKey = keyFile` (a string path outside the store, root-readable, as the
  daemon runs as root), `publicHostKey`, `system = "x86_64-linux"`,
  `supportedFeatures = [ "nixos-test" "big-parallel" "kvm" ]`, protocol
  `ssh-ng`.
- The writable store overlay itself (`microvm.writableStoreOverlay` and its
  volume) is declared in weforge-infra's guest design; this module assumes
  `/nix/store` is writable. The overlay's known limit, that the Nix database
  forgets what the overlay holds across a reboot so remote-built outputs
  become unreferenced, is why weforge-infra's guest design collects it
  weekly; this module adds nothing to that.
- `nix.gc.automatic` and `auto-optimise-store` stay off, as the base mixin
  has them; a guest over a shared store must not collect on its own.
- numtide's cache, for the harnesses, as in "The terminal environment".
- The flake's `nixConfig` and `nix.settings.experimental-features` enable
  flakes and the new command, as the base mixin does, so the public
  configuration stands alone.

On the workstations `builder.enable` is false until a design says otherwise.

### Headless defaults

`modules/server.nix`, imported by `hosts/babbie` and not by the
workstations: `documentation.nixos.enable = false`, `fonts.fontconfig.enable
= false`, `programs.command-not-found.enable = false`, no `xdg.*` portals,
`time.timeZone = "UTC"`, `services.openssh` hardened to keys. The builder may
take `srvos.nixosModules.server` instead of writing these, at the cost of one
more input weforge-infra must lock; this design prefers writing the dozen
lines. (My call.)

### Later hosts

Oreb and Mani join later by adding `hosts/oreb` and `hosts/mani`, each
importing `common` and a new `modules/desktop.nix`, and
`nixosConfigurations` entries. Shared from day one, by being in `common` or
imported by it: `terminal`, `home`, `radicle`, `tmux`, `podman`. Babbie's
alone, imported by `hosts/babbie`: `server`, `builder`. Decisions for when
they join: the desktop modules, the workstations' node addresses, whether
they build on `metal-1`, and the retirement of `pentaxis93-dotfiles`.

### What lands where

| Where | What |
|---|---|
| `pentaxis93-nix-config` (created) | Everything above; this document, moved; `AGENTS.md` with the member pointer; `.weforge/method.toml`; `tests/run` running the flake's checks |
| weforge-infra (the guest plan) | The flake input at the seed's HTTPS URL, following `nixpkgs`; the thin guest module importing `nixosModules.babbie` and the `compute-client` mixin, and setting the `pentaxis93.*` options; the builder key in the guest's sops file and its public half on `admin`; the pool client's key; the one local volume behind `pentaxis93.local`; the placeholder module replaced |
| weforge-method (its own change) | Superpowers' worktree step switched off in the overlay, as the Interim seat names; the harness's worktree hooks are this change's, in the managed settings |
| pentaxis93-dotfiles | Nothing in this change. The NixOS profile is cancelled; the workstations keep their chezmoi until they join later; the `babbie` SSH alias there changes to the new account when the gate in weforge-infra's guest design closes |
| weforge-ecosystem | The member row; this document until it moves |
| The operator's own records | Updated to reflect this design. |

### This project's home

The spec is written here, in weforge-ecosystem, on branch
`nix-config-design`, because the home does not exist. The first commit of
`pentaxis93-nix-config`, made by this change's plan, carries it to
`docs/superpowers/specs/` there, and this copy is deleted in the same change
that registers the member. Planning and execution start in a fresh session;
until the repository exists that session starts here, and moves to the home's
checkout as soon as the first commit is made.

## Verification

- `nix flake check` in the repository evaluates and builds
  `nixosConfigurations.babbie` with the fixture values.
- A VM test in the repository's checks, run offline with no secrets: the
  account exists with its home under `/var/home`; a fresh boot runs no node
  (`ConditionPathExists` unmet, unit inactive, not failed); after a snake-oil
  key is installed in `~/.radicle/keys`, the node starts under that identity
  and `rad self --did` answers its DID with `config.json` as declared; the
  tmux unit is active at boot, its unit file carries `X-RestartIfChanged=
  false` and `OOMPolicy=continue`, and a login as `admin` starts no second
  tmux server; `claude --version` and `codex --version` run, and the managed
  settings file is read (`claude doctor` or the settings' presence under
  `/etc/claude-code`); `podman run` of a local image succeeds rootless with
  storage under the test's `pentaxis93.local`; Home Manager's generation is
  active, the declared files exist in the home, and `systemctl --user
  show-environment` carries `~/.local/bin` on `PATH`; `nix show-config`
  reports `max-jobs = 0`, `trusted-users` and the fixture builder entry, and
  `/etc/nix/machines` names `builder.invalid`. Fixture keys follow nixpkgs'
  `tests/ssh-keys.nix` convention.
- weforge-infra's guest VM test imports the module from the pinned input and
  repeats the node and account checks in the guest's shape.
- Live acceptance is the gate in weforge-infra's guest design.

## What is left to the builder

- The exact package list, taken from the dotfiles' shared surface.
- Whether `programs.codex` exists on `release-26.05`, and the fallback if
  not.
- The worktree hooks' scripts and how they read the repository's name.
- The port of the agent shortcuts and status line from chezmoi templates to
  files under `modules/home/`.
- The `config.json` rendering and its build-time check; the exact `--listen`
  rendering for several addresses.
- The tmux unit's session name.
- The headless defaults' exact set, or srvos.
- The `nixosConfigurations.babbie` fixture file's contents.
- The VM test's structure and fixture keys.
- `README.md` and `AGENTS.md` wording; `tests/run`.
- The `rad init` and the member row's wording.
- `system.stateVersion` and `home.stateVersion`.

## Resolved during review

A reviewer read the draft as the builder on 28 October 2026 and asked four
questions. Their answers are folded into the sections above; this records
where each came from.

- **A local Rust toolchain or a pool client?** Answered by the brief's
  decisions: the pool takes every cargo run. The deployed Babbie imports
  weforge-infra's `compute-client` mixin; this module carries no Rust
  toolchain; the pool key is a choice for weforge-infra's guest design; the
  workstations' choice waits until they join later. ("The interface to
  weforge-infra", "The terminal environment".)
- **The governance launcher and SkillKit.** The operator's decision: dropped,
  nothing of that layer crosses over; `cl` and `cx` call the harnesses
  directly. ("The home".)
- **`nix-ld`.** My call: on, as weforge-infra's guest design asked, as the
  floor under downloaded binaries the home still runs; Nix-native forms
  preferred where they exist. ("The terminal environment".)
- **Scratch and worktrees.** Answered by weforge-infra's guest design, which
  the draft misread: two datasets, `/var/mnt/worktrees` and
  `/var/mnt/scratch`, named as such in `workspace.toml`; the host module
  owns the mount points. ("The home", "The seat".)

The operator's own review, after approval on 28 October 2026, brought eight
upgrades concerning cutover, drain and resume, and research; all eight are
folded in above, after the facts they rest on were checked against Claude
Code's hooks and settings documentation.

- `OOMPolicy = continue` on the tmux unit, so one process killed by the
  kernel does not stop every session. ("The seat".)
- The `babbie` SSH alias kept plain for `scp`, `rsync`, `git` and remote
  commands; the tmux attach moved to `babbie-seat`. ("The home", "The seat".)
- The harness's `WorktreeCreate` and `WorktreeRemove` hooks, placing its
  trees on `/var/mnt/worktrees` instead of inside `~/src`. ("The seat".)
- `home.sessionPath` and `home.sessionVariables`, so the user manager's
  environment, which the tmux server and background agents inherit, carries
  `PATH` and the rest. ("The account".)
- A fixed `uid`, `ConditionUser` on every user unit, the node's retry policy
  against the start limit, and `install -D -m 0644` for `config.json`,
  promoted from the builder's list into the design. ("The account", "The
  node", "The seat".)
- Nix-owned Claude Code settings in `/etc/claude-code/managed-settings.d/`
  rather than Home Manager's `mutableSettings`, which Codex alone now needs.
  ("The home", "The terminal environment".)
- tmpfiles rules for the build directory and the containers directory,
  `trusted-users`, the builder exercised in the VM test with fixture values,
  and the harness packages taken from `llm-agents.packages`, never the
  overlay. ("The Nix daemon and the builder", "Podman", "The terminal
  environment", "Verification".)
- One local filesystem, `pentaxis93.local`, for every non-virtiofs upper
  layer, replacing the Podman-only option, so weforge-infra's guest design
  adds one volume and the subsequent CI work adds none. ("The interface to
  weforge-infra", "Podman", "The Nix daemon and the builder".)

## Library

Passages read for this design's layout decision, cited with the depth read:

- *Mastering Terraform*, Tinderholt; `masteringterraform.epub`, sha256
  `77dc9815…`; `OEBPS/B21183_01.xhtml#_idParaDest-29`, "Understanding how to
  build and consume modules", read in full through "Consuming modules › Local
  modules". A module earns its place when it makes its consumer's life
  easier; one wrapping a single thing adds abstraction without removing
  complexity; a scenario-driven module has a simple interface declared in one
  place; "if you are starting from scratch, it's best to let those patterns
  emerge over time". Root modules: a folder per environment lets environments
  drift; one code base with a values file per environment keeps them
  consistent.
- *The Software Architect Elevator*, Hohpe; `softwarearchitectelevator.epub`,
  sha256 `5033c5d7…`; `OEBPS/ch14.html#idm46778098330264`, "Melt the
  Snowflakes", read in full. A server matching no standard configuration is a
  risk; software-defined infrastructure makes any machine re-creatable from
  source under a disciplined development life cycle.
- Nothing in the library covers NixOS, flakes or dotfiles. Searched:
  configuration management, golden path, profile, role, layer, module,
  snowflake, drift, infrastructure as code.

## Sources

Two research sweeps on 28 October 2026, condensed; the raw reports stayed
with the session.

Layout and sharing: Misterio77/nix-starter-configs and nix-config,
oddlama/nix-config (`STRUCTURE.md`), EmergentMind/nix-config ("core is a hard
rule; if something isn't core, it is optional"), Mic92/dotfiles,
ipetkov/dotfiles, lassulus/superconfig, hlissner/dotfiles, nix-community/srvos
and nix-community/infra, stapelberg/nix with the posts on sops-nix (2025) and
coding-agent microVMs (2026), whose servers, desktop and agent guests import
one shared `user-settings.nix`; flake-parts' rule that reusable configuration
is exported as `nixosModules`, not `nixosConfigurations`; the Nix manual on
why a module's `pkgs` comes from the importing system; Discourse threads on
structuring configs and on `specialArgs`, overlays and `nixpkgs.pkgs` in
exported modules.

Mechanics: nixpkgs' `services.radicle` on `nixos-26.05` and its 26.05 release
note; nixpkgs PR #566450 marking `radicle-node` insecure; heartwood's
`HACKING.md` and `rad.1.adoc`; two published personal-node user units
(vanixiets #3248, mynixos #173); nixpkgs PR #507588 (switch-to-configuration-ng
restarts changed user units) and the `nixos-26.05` `main.rs`; the `linger`
option's implementation; numtide/llm-agents.nix's README, `flake.nix`,
`lib/default.nix` and `packages/claude-code`; microvm.nix's options reference
and `shares.md` on the writable store overlay; nix.dev's distributed-builds
tutorial and `nix-remote-build.nix`; the Podman module and `podman(1)` on
rootless storage over network filesystems; nixpkgs' `tests/ssh-keys.nix` and
`tests/radicle.nix`; Home Manager's `programs.claude-code` options.
