# The babbie host module

Evidence for the [plan](../superpowers/plans/2026-10-28-pentaxis93-nix-config.md)
under its [design](../superpowers/specs/2026-10-28-pentaxis93-nix-config-design.md),
home issue `8f7db5c4d2a275ae621c63f2bbbefd33ad39f05d`. The work ran on 28
October 2026 from the controller, which has no Nix of its own: every Nix
command went through weforge-infra's `bin/nix`, and builds and VM tests ran
on `metal-1`. No secret, credential, ping URL or private address is recorded
here; the only addresses are the public seed's and the test's TEST-NET
fixture.

## Step 1: the repository

```text
$ weforge init --name pentaxis93-nix-config \
    --description "The Nix configuration of the operator's machines" --external-node --json
"status":"ready", "rid":"rad:z4CJuBukmtGdmNLCdVSGj5dRAWn5s"
$ rad id update --title "Add the workstation delegates" ... --threshold 1 --no-confirm
revision 80c7038 accepted (parent dca7361); delegates babbie, mani, oreb; threshold 1
$ git ls-remote https://seed.weforge.build/z4CJuBukmtGdmNLCdVSGj5dRAWn5s.git refs/heads/main
5bdf7002269288efc8bca49cfc1a5642dff7715a  refs/heads/main     (the first commit)
```

`--external-node` was passed because the controller's node runs outside the
session that created the repository. The only warning was that the artifact
daemon was not running, which this repository does not use.

The operator was asked to run `rad seed rad:z4CJuBukmtGdmNLCdVSGj5dRAWn5s` on
Mani and Oreb. At 2026-10-28T06:53Z, `rad node routing` listed WeForge's seed
(`z6MkusZX…`) and the controller's node among the repository's seeders, but
neither Mani (`z6MkjhPJ…`) nor Oreb (`z6MkvmyaP…`).

## Step 2: weforge-infra evaluates a second checkout

Sub-issue `ba44b150f1c4e48301e877842f7ebbeedad304bb`, patch
`336845b96f034d86dc3aef6ee5e717369166a19e`, merged into weforge-infra `main`
as `14d1c3b`. `bin/nix` binds the directory named by
`WEFORGE_INFRA_EXTRA_CHECKOUT`, with its Git common directory, under the same
write modes as weforge-infra's own checkout. It refuses a value that is not an
existing absolute directory, and one that equals or contains `$HOME`. Review
added two changes before the merge. Both checkouts are now bound before
either Git directory, so `fmt` cannot write a `.git`; a first commit fixes
the same order for weforge-infra's own checkout. The probe's sibling-secret
check runs impure, and a positive control proves that it can see the secret.

```text
$ tests/run --isolation
isolated: an extra checkout is readable, its sibling secret is unreachable unless the parent is bound, and invalid or home-containing paths are rejected
isolated: evaluation and a build reached none of the planted credentials (...)
$ tests/run --isolation --exposed
exit 1, as required
$ tests/run          (weforge-infra, on the tree that merged)
tests/run: all passed
```

## Step 3: the module

Patch `27190123b029aded0c498adda953bb0447c9ca9e`, merged into `main` as
`401408884e4d00fa1c07874553964fcfcb2d0327`. Each plan task had its own review
of spec and quality. The branch then had a whole-branch review, and the fixes
it called for were themselves reviewed.

```text
$ grep -rnE 'sops|microvm|nixpkgs\.(pkgs|config|overlays)|specialArgs|allowUnfree|cargo|rustc|rustup|p93-governance|chezmoi|100\.[0-9]+\.[0-9]+\.[0-9]+' flake.nix hosts modules
(no output)
$ tests/run          (at 4014088, from the canonical checkout, WEFORGE_INFRA_EXTRA_CHECKOUT="$PWD")
== flake check: agent-scripts
== flake check: babbie
== flake check: codex-settings
== flake check: toplevel
== flake check: worktree-hooks
== nix formatting
tests/run: all passed
$ git ls-remote https://seed.weforge.build/z4CJuBukmtGdmNLCdVSGj5dRAWn5s.git refs/heads/main
401408884e4d00fa1c07874553964fcfcb2d0327  refs/heads/main
```

The controller ran this at `4014088` itself, timing it with `date`. It reused
outputs already built on `metal-1` and took 56 s. The last fresh build was at
`8aa8a86`, whose tree `4014088` equals after its history was reshaped. That
build ran the VM test in 58.5 s and the whole suite in 116 s.

## Decisions beyond the spec

- **The exported modules are `lib.modules.importApply` values, not paths.**
  This way they carry this flake's locked Home Manager and llm-agents.
- **tmux starts through a login zsh.** NixOS writes `PATH` into every unit,
  which would hide `~/.local/bin` from a bare tmux. Home Manager's activation
  is also ordered before `user@1000.service`, so that on first boot the
  lingering manager does not start before the home is linked.
- **The VM test's listen address is `192.0.2.10:8776`.** It is a TEST-NET
  address, so the test exercises the node's retry until the address exists.
- **Codex's settings are merged with `tomlkit` at activation.** Home Manager
  `release-26.05`'s `programs.codex` has no `mutableSettings`. A file that is
  not valid TOML, or not UTF-8, is left as it is, and the write is atomic.
- **playwright-cli is `@playwright/cli` 0.1.2,** the newest release on the
  1.59 line. npm overrides pin `playwright` and `playwright-core` to 1.59.1,
  nixpkgs' `playwright-driver.version`, because no release depends on exactly
  that version. The build fails on a mismatch, and the VM opens Chromium. The
  wrapper defaults `PLAYWRIGHT_BROWSERS_PATH` to nixpkgs' browsers.
- **fontconfig is unchanged.** Chromium needed no font configuration.
- **clang:** gcc and clang collide on `cc`. gcc stays, and a small derivation
  exposes only `clang` and `clang++` beside it.
- **`bws` is kept although nixpkgs marks it unfree.** The spec names it, and
  the module may not set package policy. The consumer allows it, as it permits
  `radicle-node-1.10.3`; `checks/fixture.nix` does the same for this flake's
  checks.
- **EDITOR and VISUAL are `hx`,** the command nixpkgs' Helix installs.
- **lazygit's and lf's configurations are `xdg.configFile` entries.** The spec
  names `programs.lazygit` and `programs.lf`, which would write the same files
  a second time. The tools themselves come from the system packages.
- **`node.pkgsReadOnly = false` in the VM test,** so that the fixture's package
  policy applies to the test node.
- **Corrected in the port from the dotfiles:**
  - `bw-generate` passes the switches for the classes it enables.
  - `bw-lock` reports a failed lock.
  - lf's cleaner deletes nothing.
  - WeeChat's key bindings live in `weechat.conf`, the file WeeChat reads.
  - WeeChat automatically accepts DCC files only from its allowlist.
  - SSH uses Home Manager's current settings interface.
  - The system-wide `compinit` is off, because Home Manager runs it.
- **AGENTS.md carries ADR 0006's pointer** to weforge-commons, a public
  repository.

## Step 4: the ecosystem

Sub-issue `1b7ab24191f577471bad1fe7b181a8233acdaf2f` in weforge-commons
(formerly weforge-ecosystem), patch `cc639036c456877c1faf37754229c0cb2f5176ea`,
merged as `76d9efe`. The members table lists pentaxis93-nix-config as public,
and `python3 checks/check.py` passes with 18 repository rows. The design
branch `nix-config-design` held only the five design commits. Its spec equals
this repository's copy, and its plan differs only by the recorded IDs. It was
deleted; it had never been pushed to the Radicle remote.

## What project 5 needs

- The flake input
  `git+https://seed.weforge.build/z4CJuBukmtGdmNLCdVSGj5dRAWn5s.git?ref=main&rev=401408884e4d00fa1c07874553964fcfcb2d0327`,
  following weforge-infra's `nixpkgs`.
- The options to set:
  - `pentaxis93.local`
  - `pentaxis93.radicle.listen`
  - `pentaxis93.radicle.externalAddresses`
  - `pentaxis93.builder.enable`, `.hostName`, `.sshUser`, `.publicHostKey`
    and `.keyFile`

  The README gives each option's meaning.
- `nixosModules.babbie` imports `common`, `server` and `builder` itself.
- Packages to allow in the guest's `nixpkgs.config`: `radicle-node-1.10.3`
  (insecure) and `bws` (unfree). weforge-infra already allows both.
- The guest's firewall must admit the node's listen port where it exposes the
  node. This module opens no port.
