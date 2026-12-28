# Project instructions

This public repository holds the Nix configuration of the operator's machines.
`hosts/<name>` holds a machine's own facts and imports. `modules/common.nix`
is what every host gets; everything else is a module a host imports by name.

Decisions that bind more than one WeForge repository are recorded in
weforge-commons (`rad:z4AwmzGV2fgzyck7sCvy8cwNqeJpY`), a public repository;
a change that touches such a decision cites the record there or proposes one.

Repository: `rad:z4CJuBukmtGdmNLCdVSGj5dRAWn5s`, fetched publicly from
https://seed.weforge.build/z4CJuBukmtGdmNLCdVSGj5dRAWn5s.git.

`nixosModules.weforge` and `nixosModules.common` are `lib.modules.importApply`
values carrying this flake's inputs; `nixosModules.babbie` is the same host
under the machine's earlier name, which sets `pentaxis93.name` to `babbie`
for its host name, Radicle alias and login aliases, kept until weforge-infra
imports the new one. The host `weforge` imports `common`, `server`, `builder`, `beads`,
`gascity`, `library`, `gold-reference` (the operator's second reference
collection: its archive, mounts, PDF tools, import and readers' copy),
`phone-file` (files to and from the operator's phone),
`weforge-method` (the WeForge pack's programs and its
carried `gc` build, `gc-unwrapped`, from the `weforge-method` input) and
`device-tasks` (each device task's account, key line and exchange directory,
which the README's "Device tasks" explains) and `song-release` (the job that
uploads the Escape Wheel's songs, built from the `escapewheel-org` input at its
pinned commit) itself. Modules use the consumer's
packages and set no `nixpkgs.pkgs`, `nixpkgs.config`, `nixpkgs.overlays` or
`microvm.*` options; they import no sops-nix or microvm.nix modules. The
consumer permits `radicle-node-1.10.3` (insecure) and `bws` (unfree) in its
own `nixpkgs.config`, as `checks/fixture.nix` does for the checks.

Checks: `tests/run` runs `toplevel`, `weforge` (VM), `agent-scripts`,
`agy-circle-model` (the agy wrapper's model for the circle's project),
`codex-settings` (its crate's tests), `module-names` (each host module's
names), `library-tools`
(the library's reading tools), `gold-reference-tools` (the reference's PDF
tools), `gold-reference-import` (the import's crate and its tests),
`beads-pins`, `gascity-pins`, `sealing-program`
(the sealing's crate and its tests), `song-release` and `song-release-frame`
(the job's build and its frame proof), `worktree-hooks` and Nix formatting.
`tests/run --quick` skips the VM; `tests/run --check NAME...` runs selected
checks only.

The checks build on whatever Nix the machine has. On a controller without Nix,
`NIX`, `WEFORGE_INFRA_EXTRA_CHECKOUT` and `NIX_CHECK_STORE` point them at
weforge-infra's `bin/nix`, as the README shows. Run from the checkout being
checked (the canonical checkout or any worktree of it), with
`export WEFORGE_INFRA_EXTRA_CHECKOUT="$PWD"`. Run one Nix command at a time;
check `free -m` before heavy evaluation and stop below 1 GiB available.

Delivery: Radicle patches to main. A change is done once its patch is merged
to main; weforge-infra deploys it by bumping its input.

Nothing private is committed here. The consumer supplies `pentaxis93.local`
for local writable storage, `pentaxis93.phone` for the operator's phone,
`pentaxis93.radicle.listen` and `pentaxis93.radicle.externalAddresses` for
node addresses, and
`pentaxis93.builder.{enable,hostName,sshUser,publicHostKey,keyFile}` for build
delegation and SSH access; these options have no defaults. For the devices'
tasks it supplies `pentaxis93.deviceTasks.<task>.from`, the device's
addresses, which a task with a key requires, and
`pentaxis93.deviceTasks.second-copy.program`, which has no default. Their
meanings are documented in the README, as is `pentaxis93.localPaths`, which
the consumer may set to hold directories on the local filesystem, with
`pentaxis93.localPathsEarlier` for a held directory's earlier path and
`pentaxis93.localPathsFound` for patterns matched at each boot. A device's
public key goes under `hosts/weforge/device-keys/`. `hosts/weforge` sets
`pentaxis93.workspace.{scratch,worktrees}`. weforge-infra owns secrets,
deployment listen addresses and the guest's shell: grant, volumes, backup,
health checks and secret provisioning.

Oreb and Mani join in December through their own host facts and imports of
`common` and a desktop module, with desktop, node and builder choices and
retirement of `pentaxis93-dotfiles` left to that work.

## Sessions

WeForge's sessions start through the weforge city on `weforge`: `gc session new
claude` in `~/cities/weforge`, or `gc session new <rig>/claude` for a session in
a rig's scope. The city gives a session the WeForge pack's skills and its scope
in the planning store; weforge-commons' CONTRIBUTING.md
(`rad:z4AwmzGV2fgzyck7sCvy8cwNqeJpY`) says how the work runs.
