# pentaxis93-nix-config and the `babbie` Host Module Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Create the public Radicle repository `pentaxis93-nix-config` and give it a `babbie` host module. The module declares the operator's account, home, Radicle node, development seat, tools, Podman and Nix daemon. weforge-infra can import it into the `babbie` guest, and an offline VM test proves it.

**Architecture:** A flake with `hosts/babbie` and `modules/*.nix`. The modules that need Home Manager or `llm-agents` are functions of those inputs, applied in `flake.nix` with `lib.modules.importApply`, so the exported module carries this flake's locked revisions. Every private fact is a `pentaxis93.*` option with no default. `checks/fixture.nix` sets those options for `nixosConfigurations.babbie` and the VM test. Each task adds its assertions to one VM test, `checks/babbie.nix`, before it writes the module code. A part in weforge-infra comes first, so that `bin/nix` can evaluate this checkout from the Nix-less controller. A part in weforge-ecosystem comes last and registers the member.

**Tech Stack:** Nix flakes on `nixos-26.05`; Home Manager `release-26.05` as a NixOS module; `numtide/llm-agents.nix`; the NixOS test driver (Python test script); Bash for `tests/run` and the worktree hooks; Python 3 (with `tomlkit`) for the Codex settings merge and the agent shortcuts; Radicle 1.10.3; weforge-infra's `bin/nix` on the controller, which builds on `metal-1`; the `weforge:radicle` and `weforge:ship` skills for patches.

**Spec:** `docs/superpowers/specs/2026-10-28-pentaxis93-nix-config-design.md`, beside this plan. Both sit on weforge-ecosystem's branch `nix-config-design` until Task 1 moves them into the new repository's first commit.

## Global Constraints

- The repository is **public**, named `pentaxis93-nix-config`, created with `weforge init` so that the seed serves it. Its delegates are babbie `did:key:z6Mkj8Xj5E73628Jhxv2JgTkhWqPod7LNqZsiw9JP5kC6JBD`, mani `did:key:z6MkjhPJfa5NTXyCzafzYns8BgQVois3BDxjPm8oJhbduf5F` and oreb `did:key:z6MkvmyaPn1RRY3T2CcRxRWQjCgkapnVbQSdyzKRpAiMZgjh`, with threshold 1. Its RID is `rad:z4CJuBukmtGdmNLCdVSGj5dRAWn5s` (Task 1 fills it in), and its seed URL is `https://seed.weforge.build/z4CJuBukmtGdmNLCdVSGj5dRAWn5s.git`.
- Canonical checkout: `/var/home/core/src/pentaxis93-nix-config`. Tasks 3–14 work in the worktree `/var/mnt/scratch/worktrees/pentaxis93-nix-config/babbie-host`, on branch `babbie-host`.
- Inputs: `nixpkgs` = `github:NixOS/nixpkgs/nixos-26.05`; `home-manager` = `github:nix-community/home-manager/release-26.05`, following `nixpkgs`; `llm-agents` = `github:numtide/llm-agents.nix`, following nothing. Every input is locked.
- The exported modules use only `config`, `lib`, `pkgs` and `options`. They set no `nixpkgs.pkgs`, `nixpkgs.config`, `nixpkgs.overlays` and no `microvm.*` option, and they import nothing from sops-nix or microvm.nix. The harnesses come from `llm-agents.packages.x86_64-linux.{claude-code,codex}`, never from `llm-agents.overlays`.
- The repository holds no secret, credential, ping URL, tailnet IP address or Storage Box detail. Public SSH keys, Radicle node IDs and `*.tailee4ebe.ts.net` names may appear.
- No `cargo`, `rustc` or `rustup` is in the system's packages or the home's packages.
- Nothing of the governance layer comes across: no `p93-governance`, no SkillKit, no `.sk/`, and no `claude` or `codex` shell function.
- Every user unit declared here has `ConditionUser = "pentaxis93"` and `wantedBy = [ "default.target" ]`.
- Account: `pentaxis93`, `uid = 1000`, home `/var/home/pentaxis93`, shell zsh, groups `wheel` and `kvm`, `linger = true`, `users.mutableUsers = false`, `security.sudo.wheelNeedsPassword = false`. Its authorized keys are exactly these two:
  - `ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHgnjHilbHarvrKmFtsDKBWo6zKY3mNm3sEtZNPHVaOy` (mani)
  - `ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDhBMUeIzDqGBMRaz8OP7dnSv1xXZS4145xRLx0a7BCI` (oreb)
- `permittedInsecurePackages = [ "radicle-node-1.10.3" ]` appears only in `checks/fixture.nix`.
- `system.stateVersion = "26.05"`; `home.stateVersion = "26.05"`.
- **Running Nix from the controller.** This host has no Nix. Every Nix command in this plan runs through weforge-infra's `bin/nix` once Task 2 has merged, with these exports in the shell that runs it:

  ```sh
  export NIX=/var/home/core/src/weforge-infra/bin/nix
  export WEFORGE_INFRA_EXTRA_CHECKOUT=/var/mnt/scratch/worktrees/pentaxis93-nix-config/babbie-host
  export NIX_CHECK_STORE=$(root=/var/home/core/src/weforge-infra; . "$root/bootstrap/builder"; printf %s "$builder_store")
  ```

  Run one Nix command at a time. Check `free -m` before each heavy evaluation, and stop if less than 1 GiB is available.
- Commit subjects: in pentaxis93-nix-config and weforge-ecosystem, an imperative sentence with no prefix; in weforge-infra, `<area>: <imperative summary>`.
- Documentation follows the `weforge:documentation` skill. Patches follow ADR 0003 and ADR 0004. A part in another repository is a sub-issue labelled `sub-issue`, whose body begins `Part of pentaxis93-nix-config (rad:z4CJuBukmtGdmNLCdVSGj5dRAWn5s) issue 8f7db5c4d2a275ae621c63f2bbbefd33ad39f05d.`. It is worked from the home, as a Radicle patch to that repository's `main` whose description says `Resolves issue <sub-issue id>.`. It is opened with `superpowers:finishing-a-development-branch` and merged with `weforge:ship`.

## Review Focus

- **The tmux server's environment.** NixOS writes `Environment=PATH=…` into every unit from the unit's `path` option, and that overrides whatever the user manager's `environment.d` carries. A tmux server started bare would therefore give every session and background agent a PATH without `~/.local/bin`, so `cl` and `cx` would not be found. The unit starts tmux through a login zsh. Test: tmux's global environment has `/var/home/pentaxis93/.local/bin` on `PATH`, and `cl` resolves inside a tmux pane (Task 11).
- **The worktree hook given an unsafe name, a name already taken, or a call from inside a worktree.** A `name` containing `/` or `..`, or empty, is refused with a non-zero exit and creates nothing. A target that already exists is refused rather than reused. A call whose `cwd` is inside an existing worktree places the new tree under the main repository's name, not the worktree's. The remove hook refuses any path outside the worktrees root. Tests in `checks.worktree-hooks` (Task 9).
- **The Codex settings merge meeting the operator's own edits.** On an activation after the operator ran `/model` in Codex, the keys the operator set (`model`, `projects.*`) survive and the declared keys are restored. An absent file is created. A file that is not valid TOML is left byte for byte and the activation still succeeds, with a warning. Tests in `checks.codex-settings` (Task 8).
- **The node at boot, before the tailnet address exists, and after an unclean stop.** The node keeps retrying and never reaches `failed` while its listen address is missing, then becomes active once the address appears. After a `kill -9`, a restart succeeds over the stale control socket and over the `config.json` the last start installed. Tests in the VM test (Task 10), with the fixture listen address `192.0.2.10:8776`. The spec's table has `[ ]` for the VM test; a TEST-NET address is used instead so that the retry path is exercised.
- **Playwright's Chromium on a headless NixOS host.** `playwright-cli` opens a page headless with the browsers from nixpkgs, as the dotfiles' install script proved on the old Babbie. Test in the VM test (Task 5).

## Library

*Effective Platform Engineering*, Chankramath, Cheneweth, Oliver and Alvarez; `Effective_Platform_Engineering.epub`, sha256 `103ef52f44842a4a…`; `OEBPS/Text/chapter-6.html#p130`, "6.3.5 Test-driven development of infrastructure code", read in full. Tests of declarative infrastructure earn their place in two cases. The first is a reusable module whose resources are "an opinionated decision of the module creator, not the cloud provider". The second is a test that demonstrates an acceptance criterion. Tests written first are less likely to pass on flawed logic. Applied here, by this plan's judgment: each task writes its VM-test assertions before its module code, and the assertions pin this design's own choices (`OOMPolicy`, `ConditionUser`, the retry policy, the managed settings, the worktree placement), not that NixOS or systemd work.

The spec's Library section holds the layout's citations, from *Mastering Terraform* and *The Software Architect Elevator*.

---

## Phase A: the repository and the controller's way to check it

### Task 1: Create the repository, its home issue and the worktree

**Files:**
- Create in `/var/home/core/src/pentaxis93-nix-config`: `README.md`, `AGENTS.md`, `CLAUDE.md`, `.weforge/method.toml`, `.gitignore`, `docs/superpowers/specs/2026-10-28-pentaxis93-nix-config-design.md` (copied), `docs/superpowers/plans/2026-10-28-pentaxis93-nix-config.md` (copied)

**Interfaces:**
- Produces: `rad:z4CJuBukmtGdmNLCdVSGj5dRAWn5s`, the repository's Radicle ID; `8f7db5c4d2a275ae621c63f2bbbefd33ad39f05d`, the full ID of the home issue; and the worktree at `/var/mnt/scratch/worktrees/pentaxis93-nix-config/babbie-host` on branch `babbie-host`. Every later task uses these.

- [ ] **Step 1: Confirm that the repository does not exist**

Run: `test ! -e /var/home/core/src/pentaxis93-nix-config && rad ls | grep -c pentaxis93-nix-config`
Expected: `0`.

- [ ] **Step 2: Write the first commit's files**

Run `git init -b main` in `/var/home/core/src/pentaxis93-nix-config`. Copy the spec and this plan from `/var/mnt/scratch/worktrees/weforge-ecosystem/nix-config-design/docs/superpowers/` to the same paths. Write the rest:

- `.weforge/method.toml`: `methodology = "superpowers"`.
- `CLAUDE.md`: `@AGENTS.md`.
- `.gitignore`: `result` and `result-*`.
- `AGENTS.md`: title `# Project instructions`. One paragraph says what the repository is: the Nix configuration of the operator's machines, public; `hosts/<name>` holds a machine's own facts; `modules/` holds what hosts share, with `modules/common.nix` as what every host gets. Then this sentence, verbatim: "Decisions that bind more than one WeForge repository are recorded in weforge-ecosystem (`rad:z4AwmzGV2fgzyck7sCvy8cwNqeJpY`), a private repository; a change that touches such a decision cites the record there or proposes one." Then `Checks: tests/run` with one paragraph: the checks build on whatever Nix the machine has; on a controller without Nix, `NIX`, `WEFORGE_INFRA_EXTRA_CHECKOUT` and `NIX_CHECK_STORE` point them at weforge-infra's `bin/nix`, as the README shows. Then `Delivery: Radicle patches to main. A change is done once its patch is merged to main; weforge-infra deploys it by bumping its input.` Then one rule: nothing private is committed here; anything only the deploying side knows is a `pentaxis93.*` option with no default. Close with the `## WeForge Method` section, worded as in weforge-ecosystem's `AGENTS.md`.
- `README.md`: `# pentaxis93-nix-config`. Say what it declares; give a table of hosts (`babbie`: development machine and Radicle node, a NixOS guest of `metal-1`, deployed by weforge-infra); and say how to check it (`tests/run`, `tests/run --quick`, `tests/run --check NAME`). Task 14 rewrites it whole.

- [ ] **Step 3: Commit**

```bash
git add -A && git commit -m "Start the operator's Nix configuration with its design and plan"
```

- [ ] **Step 4: Initialise the public repository on WeForge**

Run: `weforge init --name pentaxis93-nix-config --description "The Nix configuration of the operator's machines" --json` in the checkout.
Expected: a JSON report with the repository's RID and registration succeeded. Record the RID as `rad:z4CJuBukmtGdmNLCdVSGj5dRAWn5s`.

- [ ] **Step 5: Add the workstation delegates**

```sh
rad id update --title "Add the workstation delegates" \
  --description "The operator's machines are declared here; the delegate set matches weforge-ecosystem." \
  --delegate did:key:z6MkjhPJfa5NTXyCzafzYns8BgQVois3BDxjPm8oJhbduf5F \
  --delegate did:key:z6MkvmyaPn1RRY3T2CcRxRWQjCgkapnVbQSdyzKRpAiMZgjh \
  --threshold 1 --no-confirm
```

- [ ] **Step 6: Prove that the seed serves the repository over HTTPS**

Run: `git ls-remote https://seed.weforge.build/z4CJuBukmtGdmNLCdVSGj5dRAWn5s.git refs/heads/main`
Expected: the hash of Step 3's commit. Project 5's flake input depends on this URL form.

- [ ] **Step 7: Open the home issue**

`rad issue open --title "Declare Babbie in the operator's Nix configuration"`. The description lists, in order: the spec and plan paths. The completion condition: every part below solved; `tests/run` passes in full on merged `main`; the evidence file is on `main`. The working mode: one session works every part from this home. The parts, one line each with state `open`:
1. weforge-infra: `bin/nix` binds a second checkout (Task 2), first, because no check runs without it.
2. pentaxis93-nix-config: the `babbie` host module (Tasks 3–14).
3. weforge-ecosystem: the member row, and the spec's copy removed from branch `nix-config-design` (Task 15).

Record its full ID as `8f7db5c4d2a275ae621c63f2bbbefd33ad39f05d`.

- [ ] **Step 8: Create the worktree and record the IDs**

Run: `git -C /var/home/core/src/pentaxis93-nix-config worktree add -b babbie-host /var/mnt/scratch/worktrees/pentaxis93-nix-config/babbie-host main`

In the worktree's copy of this plan, replace every `rad:z4CJuBukmtGdmNLCdVSGj5dRAWn5s` and `8f7db5c4d2a275ae621c63f2bbbefd33ad39f05d` with the recorded values. Commit: `git commit -am "Record the repository's ID and home issue in the plan"`.

- [ ] **Step 9: Ask the operator to seed the repository on Mani and Oreb**

Report: "Run `rad seed rad:z4CJuBukmtGdmNLCdVSGj5dRAWn5s` on mani and on oreb." This is the operator's act, and the plan does not wait on it. Task 16 records whether it was done.

### Task 2: weforge-infra — `bin/nix` binds a second checkout

**Files (in weforge-infra, worktree `/var/mnt/scratch/worktrees/weforge-infra/extra-checkout` from `main`):**
- Modify: `bin/nix` (binds and working directory)
- Modify: `bootstrap/isolation-probe` (new section)
- Modify: `AGENTS.md` (one paragraph under "Build and evaluate through `bin/nix`")

**Interfaces:**
- Produces: the environment variable `WEFORGE_INFRA_EXTRA_CHECKOUT=<absolute directory>`. Where `bin/nix` runs bubblewrap, it binds that directory, and its Git common directory when it is inside a Git work tree, exactly as it binds weforge-infra's own root and common directory. Both are read-only, except that the checkout is writable for `flake lock`, `flake update` and `fmt`, and the common directory for `flake lock` and `flake update`. `--chdir` uses `$PWD` when `$PWD` is inside the extra checkout. When the machine has its own Nix, the variable is ignored. A value that is not an absolute path to an existing directory exits 1 with `bin/nix: WEFORGE_INFRA_EXTRA_CHECKOUT must name an existing absolute directory`.

- [ ] **Step 1: Open the sub-issue**

In weforge-infra, `rad issue open --title "bin/nix: evaluate a second checkout named by the caller" --label sub-issue`. Its body's first line is `Part of pentaxis93-nix-config (rad:z4CJuBukmtGdmNLCdVSGj5dRAWn5s) issue 8f7db5c4d2a275ae621c63f2bbbefd33ad39f05d.`. The body then states the Interfaces block above and what completes the part: the isolation probe's new section passes, and the canary is still unreachable. It is written for a reader who cannot read the home. Record its ID as `<SUB-INFRA>`.

- [ ] **Step 2: Write the failing probe section**

In `bootstrap/isolation-probe`, after the existing evaluation checks, add a section that runs only in the normal mode (not `--exposed`) and only when `own_nix=0`:
- Create `$dir/extra/flake.nix` with outputs `marker = builtins.readFile ./marker;` and `reachesSecret = builtins.pathExists "<$dir/secret>";`. Create `$dir/extra/marker` with the canary's reverse.
- Assert that `WEFORGE_INFRA_EXTRA_CHECKOUT="$dir/extra" bin/nix eval --raw "path:$dir/extra#marker"` prints the marker.
- Assert that `... eval --json "path:$dir/extra#reachesSecret"` prints `false`. The secret sits beside the extra checkout and must stay outside the namespace.
- Assert that the same `eval` without the variable fails.
- Assert that `WEFORGE_INFRA_EXTRA_CHECKOUT=relative/path bin/nix eval --raw "path:$dir/extra#marker"` exits 1 with the message above.

- [ ] **Step 3: Run the probe and see it fail**

Run: `tests/run --isolation`
Expected: FAIL at the first extra-checkout assertion.

- [ ] **Step 4: Implement the binds in `bin/nix`**

Follow the existing `$root` and `$common` handling: the same `checkout` and `gitdir` mode variables apply to the extra checkout and its common directory. Resolve the common directory with `git -C "$extra" rev-parse --path-format=absolute --git-common-dir` only when `git -C "$extra" rev-parse --is-inside-work-tree` succeeds. Extend the header comment by one paragraph saying what the variable does and why: a public flake that the controller checks.

- [ ] **Step 5: Run the probe and the quick suite**

Run: `tests/run --isolation`, then `tests/run --isolation --exposed`
Expected: the first passes; the second fails, as it must.

- [ ] **Step 6: Document, commit, open the patch and ship**

Add the `AGENTS.md` paragraph: `WEFORGE_INFRA_EXTRA_CHECKOUT` lets `bin/nix` evaluate and build a second flake checkout, such as `pentaxis93-nix-config`, under the same isolation.

```bash
git add bin/nix bootstrap/isolation-probe AGENTS.md
git commit -m "nix: bind a second checkout named by WEFORGE_INFRA_EXTRA_CHECKOUT"
```

Open the patch with `superpowers:finishing-a-development-branch`; its description says `Resolves issue <SUB-INFRA>.`. Merge it with `weforge:ship`. Fast-forward `/var/home/core/src/weforge-infra` to the merged `main`, because `NIX` points there. Mark part 1 solved in the home issue.

---

## Phase B: the `babbie` host module

Every task in this phase runs in the `babbie-host` worktree with the exports from Global Constraints, and ends with a commit on `babbie-host`. "Run the VM test" means `tests/run --check babbie`. Each task's VM assertions are added to `checks/babbie.nix`'s `testScript`, under a comment naming the task's subject.

### Task 3: The flake, the account and the check runner

**Files:**
- Create: `flake.nix`, `flake.lock`, `hosts/babbie/default.nix`, `modules/common.nix`, `modules/server.nix`, `checks/fixture.nix`, `checks/babbie.nix`, `tests/run`

**Interfaces:**
- Produces:
  - `flake.nix` binds `inputs' = { inherit home-manager llm-agents; }` and exports:
    - `nixosModules.babbie = lib.modules.importApply ./hosts/babbie inputs'`
    - `nixosModules.common = lib.modules.importApply ./modules/common.nix inputs'`
    - `nixosConfigurations.babbie = nixpkgs.lib.nixosSystem { system = "x86_64-linux"; modules = [ self.nixosModules.babbie ./checks/fixture.nix { fileSystems."/" = { device = "/dev/disk/by-label/nixos"; fsType = "ext4"; }; boot.loader.grub.device = "nodev"; } ]; }`
    - `checks.x86_64-linux.toplevel` (that configuration's `system.build.toplevel`) and `checks.x86_64-linux.babbie` (the VM test)
    - `formatter.x86_64-linux = nixpkgs.legacyPackages.x86_64-linux.nixfmt`

    The spec calls the two modules "paths". They are importApply values, not paths, because they carry this flake's inputs; `importApply` keeps a file key, so a module imported twice is deduplicated.
  - A module that needs an input is a file of the form `inputs: { config, lib, pkgs, ... }: { … }` and is imported as `(lib.modules.importApply ./x.nix inputs)`. Plain modules are imported by path.
  - `hosts/babbie/default.nix` imports `common`, `server` and, in later tasks, `builder`. It sets `networking.hostName = "babbie"`, `system.stateVersion = "26.05"` and Babbie's own facts.
  - `modules/common.nix` declares the option `pentaxis93.local` (`types.str`, no default, described as the mount point of one local, non-virtiofs filesystem for every writable upper layer), with the tmpfiles rule `d ${local} 0755 root root -`, where `${local}` is `config.pentaxis93.local`. The modules that use it add their own subdirectories. It sets the account, sudo, `users.mutableUsers = false`, `services.openssh` (keys only: `PasswordAuthentication = false`, `KbdInteractiveAuthentication = false`, `PermitRootLogin = "no"`), `i18n.defaultLocale = "en_US.UTF-8"`, `nix.settings.experimental-features = [ "nix-command" "flakes" ]` and `nix.settings.trusted-users = [ "root" "pentaxis93" ]`. It imports the shared modules as later tasks create them.
  - `modules/server.nix` sets `documentation.nixos.enable = false`, `fonts.fontconfig.enable = false`, `programs.command-not-found.enable = false` and `time.timeZone = "UTC"`.
  - `checks/fixture.nix` is a module that sets every `pentaxis93.*` option to its fixture value and `nixpkgs.config.permittedInsecurePackages = [ "radicle-node-1.10.3" ]`. Each later task adds its own options' fixture values. This task adds `pentaxis93.local = "/var/lib/pentaxis93-local";`.
  - `checks/babbie.nix`: `{ pkgs, self }: pkgs.testers.runNixOSTest { name = "babbie"; nodes.babbie = { imports = [ self.nixosModules.babbie ./fixture.nix ]; virtualisation.memorySize = 6144; virtualisation.diskSize = 12288; users.users.admin = { isNormalUser = true; uid = 1001; }; }; testScript = …; }`. The test machine is named `babbie`.
  - `tests/run [--quick | --check NAME [NAME ...]]` runs `${NIX:-nix}`. When `NIX_CHECK_STORE` is set, it adds `--eval-store auto --store "$NIX_CHECK_STORE"` to every `build`. It lists check names with `eval --raw .#checks.x86_64-linux --apply 'c: builtins.concatStringsSep "\n" (builtins.attrNames c)'`, then builds one check per Nix process, in order, with `build --no-link -L`. `--quick` skips the VM tests, listed in the script as `vm_checks=(babbie)`. In full mode it then runs `fmt -- --check` over `git ls-files '*.nix'`. It prints `== <step>` before each step, stops at the first failure with `tests/run: FAILED: <step>`, and ends with `tests/run: all passed`. Model it on weforge-infra's `tests/run`, without the isolation probe or the builder bootstrap.

- [ ] **Step 1: Write `tests/run`, `flake.nix` with only `checks.babbie`, the fixture and the VM test's account assertions**

The `testScript`:

```python
babbie.wait_for_unit("multi-user.target")
babbie.succeed("test \"$(id -u pentaxis93)\" = 1000")
babbie.succeed("test \"$(getent passwd pentaxis93 | cut -d: -f6)\" = /var/home/pentaxis93")
babbie.succeed("getent passwd pentaxis93 | cut -d: -f7 | grep -q '/zsh$'")
babbie.succeed("id -nG pentaxis93 | tr ' ' '\\n' | grep -qx wheel")
babbie.succeed("id -nG pentaxis93 | tr ' ' '\\n' | grep -qx kvm")
babbie.succeed("test \"$(stat -c %U /var/home/pentaxis93)\" = pentaxis93")
babbie.succeed("test -e /var/lib/systemd/linger/pentaxis93")
babbie.succeed("su - pentaxis93 -c 'sudo -n true'")
babbie.succeed("grep -qF 'AAAAC3NzaC1lZDI1NTE5AAAAIHgnjHilbHarvrKmFtsDKBWo6zKY3mNm3sEtZNPHVaOy' /etc/ssh/authorized_keys.d/pentaxis93")
babbie.succeed("grep -qF 'AAAAC3NzaC1lZDI1NTE5AAAAIDhBMUeIzDqGBMRaz8OP7dnSv1xXZS4145xRLx0a7BCI' /etc/ssh/authorized_keys.d/pentaxis93")
babbie.succeed("test \"$(wc -l < /etc/ssh/authorized_keys.d/pentaxis93)\" -eq 2")
babbie.succeed("sshd -T | grep -qx 'passwordauthentication no'")
babbie.succeed("test \"$(hostname)\" = babbie")
babbie.succeed("nix config show trusted-users | grep -qw pentaxis93")
babbie.succeed("nix config show experimental-features | grep -qw flakes")
babbie.succeed("test \"$(timedatectl show -p Timezone --value)\" = UTC")
```

- [ ] **Step 2: Lock the inputs and run the VM test to see it fail**

Run: `$NIX flake lock`, then `tests/run --check babbie`
Expected: FAIL in evaluation, because `self.nixosModules.babbie` is not defined.

- [ ] **Step 3: Implement `hosts/babbie`, `modules/common.nix`, `modules/server.nix` and the remaining outputs**

- [ ] **Step 4: Run the checks**

Run: `tests/run --check toplevel babbie`, then `tests/run --quick`
Expected: both report passed; `--quick` prints `skipping the VM test babbie`.

- [ ] **Step 5: Commit**

```bash
git add flake.nix flake.lock hosts modules checks tests
git commit -m "Declare the babbie host with the operator's account and a check runner"
```

### Task 4: The terminal environment, the harnesses and the managed settings

**Files:**
- Create: `modules/terminal.nix` (an `inputs:` module)
- Modify: `modules/common.nix` (import it)

**Interfaces:**
- Consumes: `inputs.llm-agents`.
- Produces:
  - `environment.etc."claude-code/managed-settings.d/pentaxis93.json"` and `environment.etc."claude-code/managed-settings.d/weforge-method.json"`, generated with `pkgs.formats.json`. Claude Code refuses to start on a drop-in that is not a JSON object, so neither file is written by hand. Task 9 adds `hooks` to `pentaxis93.json` through the NixOS option `pentaxis93.claudeCode.settings` (`types.attrsOf types.anything`, merged), which this module declares and renders.
  - `pentaxis93.json` holds `statusLine = { type = "command"; command = "sh \"\${HOME-}/.claude/statusline-command.sh\""; }`, `env = { DISABLE_AUTOUPDATER = "1"; }`, `extraKnownMarketplaces."superpowers-marketplace" = { source = { source = "github"; repo = "obra/superpowers-marketplace"; }; autoUpdate = true; }` and `enabledPlugins."superpowers@superpowers-marketplace" = true`.
  - `weforge-method.json` holds `extraKnownMarketplaces."weforge-method".source = { source = "directory"; path = "/var/home/pentaxis93/.local/share/weforge/method"; }` and `enabledPlugins."weforge@weforge-method" = true`.

- [ ] **Step 1: Add the VM assertions**

```python
tools = "rg fd fzf jq bat lsd zoxide tree curl git ssh rsync lazygit hx lf shellcheck weechat uv python3 gcc make cmake pkg-config clang gdb lldb node npm bun pandoc 7zz atool unzip zip file less bw bws rad radicle-node tmux podman-compose rga direnv claude codex"
babbie.succeed(f"su - pentaxis93 -c 'for t in {tools}; do command -v $t >/dev/null || {{ echo missing $t; exit 1; }}; done'")
babbie.fail("su - pentaxis93 -c 'command -v cargo || command -v rustc || command -v rustup'")
babbie.succeed("su - pentaxis93 -c 'claude --version'")
babbie.succeed("su - pentaxis93 -c 'codex --version'")
for f in ["pentaxis93", "weforge-method"]:
    babbie.succeed(f"jq -e 'type == \"object\"' /etc/claude-code/managed-settings.d/{f}.json")
babbie.succeed("jq -e '.env.DISABLE_AUTOUPDATER == \"1\" and .statusLine.type == \"command\" and .enabledPlugins[\"superpowers@superpowers-marketplace\"]' /etc/claude-code/managed-settings.d/pentaxis93.json")
babbie.succeed("jq -e '.extraKnownMarketplaces[\"weforge-method\"].source.path == \"/var/home/pentaxis93/.local/share/weforge/method\" and .enabledPlugins[\"weforge@weforge-method\"]' /etc/claude-code/managed-settings.d/weforge-method.json")
babbie.succeed("nix config show extra-substituters | grep -qF https://cache.numtide.com")
babbie.succeed("test -e /lib64/ld-linux-x86-64.so.2")
```

- [ ] **Step 2: Run the VM test to see it fail**

Expected: FAIL with `missing rg` or with a missing managed-settings file.

- [ ] **Step 3: Implement `modules/terminal.nix`**

It sets `programs.zsh.enable`, `programs.direnv.enable` with `nix-direnv.enable`, `programs.tmux.enable` with `extraConfig = "set -g destroy-unattached off"`, and `programs.git.enable`. It enables `programs.nix-ld` with the libraries in nixpkgs' `programs.nix-ld.libraries` default plus those Playwright's Chromium needs: `nss`, `nspr`, `atk`, `at-spi2-atk`, `cups`, `libdrm`, `libxkbcommon`, `mesa`, `pango`, `cairo`, `alsa-lib` and the `xorg` set `libXcomposite`, `libXdamage`, `libXfixes`, `libXrandr`.

`environment.systemPackages` maps the command list in Step 1 to these nixpkgs attributes: `ripgrep fd fzf jq bat lsd zoxide tree curl git openssh rsync lazygit helix lf shellcheck weechat uv python3 gcc gnumake cmake pkg-config clang gdb lldb nodejs_24 bun pandoc _7zz atool unzip zip file less procps bitwarden-cli bws radicle-node tmux podman-compose ripgrep-all`. The two harnesses come from `inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}`. `unrar` is left out, because it is unfree and the module may not set `allowUnfree`.

`nix.settings.extra-substituters = [ "https://cache.numtide.com" ]`. `extra-trusted-public-keys` is the key printed in the README of the locked `llm-agents` revision, which read `niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g=` on 28 October 2026; copy it from the locked source, not from this line. The `env` key matters because the anti-goal forbids a harness that updates itself.

If `clang` and `gcc` collide in `systemPackages` (both provide `cc`), keep `gcc` and use `clang-tools` for clang's tools. Say so in the commit body.

- [ ] **Step 4: Run the VM test**

Expected: PASS for every assertion so far.

- [ ] **Step 5: Commit**

```bash
git add modules
git commit -m "Install the terminal environment, the pinned harnesses and their managed settings"
```

### Task 5: playwright-cli on Nix's Chromium

**Files:**
- Create: `modules/terminal/playwright-cli/default.nix`, `modules/terminal/playwright-cli/package.json`, `modules/terminal/playwright-cli/package-lock.json`
- Modify: `modules/terminal.nix` (add the package)

**Interfaces:**
- Produces: `pkgs.callPackage ./terminal/playwright-cli { }`, a `buildNpmPackage` of `@playwright/cli` exposing `bin/playwright-cli`, with `passthru.browsers = playwright-driver.browsers`. Its build fails unless the `playwright-core` version it bundles equals `playwright-driver.version`. Task 6 sets `PLAYWRIGHT_BROWSERS_PATH` to `passthru.browsers` in the home.

- [ ] **Step 1: Add the VM assertion**

```python
babbie.succeed("su - pentaxis93 -c 'cd $(mktemp -d) && PLAYWRIGHT_BROWSERS_PATH=$(cat /etc/pentaxis93/playwright-browsers) playwright-cli -s=vm-check open about:blank'")
```

`/etc/pentaxis93/playwright-browsers` is declared by this task as `environment.etc` text holding the browsers' store path. The test reads it until Task 6 adds the session variable; Task 6 then replaces the explicit assignment with a plain login shell.

- [ ] **Step 2: Run the VM test to see it fail**

Expected: FAIL with `missing playwright-cli` or `command not found`.

- [ ] **Step 3: Choose the version and generate the lockfile**

The dotfiles pinned `@playwright/cli@0.1.22`. Read `pkgs.playwright-driver.version` at the locked nixpkgs with `$NIX eval --raw .#nixosConfigurations.babbie.pkgs.playwright-driver.version`. Use the newest `@playwright/cli` release whose `playwright-core` dependency is exactly that version, or 0.1.22 if it already matches. In scratch, run `npm install --package-lock-only @playwright/cli@<version>` to produce `package.json` and `package-lock.json`, and copy both into the module directory.

- [ ] **Step 4: Write the package and add it, with `/etc/pentaxis93/playwright-browsers`, to `modules/terminal.nix`**

- [ ] **Step 5: Run the VM test**

Expected: PASS. If Chromium fails only for want of fonts, remove `fonts.fontconfig.enable = false` from `modules/server.nix`, rerun, and say why in the commit body.

- [ ] **Step 6: Commit**

```bash
git add modules
git commit -m "Package playwright-cli against nixpkgs' Playwright browsers"
```

### Task 6: Home Manager, the shell, git and SSH

**Files:**
- Create: `modules/home.nix` (an `inputs:` module), `modules/home/zsh/init.zsh`, `modules/home/zsh/aliases.zsh`, `modules/home/zsh/functions/{bw-copy,bw-generate,bw-help,bw-lock,bw-unlock,lf,wcc,wcd,wcs}`, `modules/home/git/gitignore`, `modules/home/bin/clip-copy`
- Modify: `modules/common.nix` (import it), `checks/babbie.nix` (Task 5's assertion uses a plain login shell)

**Interfaces:**
- Consumes: `inputs.home-manager`; Task 5's `passthru.browsers`.
- Produces: `home-manager.users.pentaxis93`, which Tasks 7–9 extend from their own files through `home-manager.users.pentaxis93.imports`. `home-manager.useGlobalPkgs = true; home-manager.useUserPackages = true;`.

- [ ] **Step 1: Render the server profile's templates**

Download chezmoi's latest release for linux-amd64 into this session's scratch directory and check it against the release's `checksums.txt`. Write a scratch `chezmoi.toml` whose `[data]` sets `profile = "server"` and takes `git_name` and `git_email` from `git -C /var/home/core/src/pentaxis93-dotfiles log -1 --format='%an%n%ae'`; both are already public in that repository's history. For each `.tmpl` file this task and Task 7 port, run `chezmoi --source /var/home/core/src/pentaxis93-dotfiles/home --config <scratch>/chezmoi.toml execute-template < <file>`. Replace every occurrence of the rendering account's name and home with `pentaxis93` and `/var/home/pentaxis93`. Read each rendered file whole before committing it. The files that need no rendering are copied as they are.

- [ ] **Step 2: Add the VM assertions**

```python
babbie.wait_for_unit("home-manager-pentaxis93.service")
babbie.succeed("su - pentaxis93 -c 'git config user.name' | grep -q .")
babbie.succeed("su - pentaxis93 -c 'test \"$(git config pull.rebase)\" = true'")
babbie.succeed("su - pentaxis93 -c 'ssh -G babbie' | grep -qx 'user pentaxis93'")
babbie.succeed("su - pentaxis93 -c 'ssh -G babbie' | grep -qx 'hostname babbie.tailee4ebe.ts.net'")
babbie.fail("su - pentaxis93 -c 'ssh -G babbie' | grep -q '^remotecommand'")
babbie.succeed("su - pentaxis93 -c 'ssh -G babbie-seat' | grep -qx 'remotecommand tmux new-session -A -s main'")
babbie.succeed("su - pentaxis93 -c 'ssh -G babbie-seat' | grep -qx 'requesttty yes'")
babbie.succeed("su - pentaxis93 -c 'echo $PATH' | tr : '\\n' | grep -qx /var/home/pentaxis93/.local/bin")
babbie.succeed("su - pentaxis93 -c 'test \"$EDITOR\" = helix'")
babbie.succeed("su - pentaxis93 -c 'zsh -ic \"whence -w bw-unlock\"' | grep -q function")
babbie.succeed("su - pentaxis93 -c 'zsh -ic \"alias lg\"' | grep -q lazygit")
babbie.succeed("machinectl shell pentaxis93@ /run/current-system/sw/bin/systemctl --user show-environment | grep '^PATH=' | tr := '\\n' | grep -qx /var/home/pentaxis93/.local/bin")
babbie.fail("su - pentaxis93 -c 'zsh -ic \"whence -w claude\"' | grep -q function")
```

- [ ] **Step 3: Run the VM test to see it fail**

Expected: FAIL at `home-manager-pentaxis93.service`.

- [ ] **Step 4: Implement `modules/home.nix`**

- The account: `home.username`, `home.homeDirectory = "/var/home/pentaxis93"`, `home.stateVersion = "26.05"`.
- `home.sessionPath = [ "$HOME/.local/bin" ]`.
- `home.sessionVariables = { EDITOR = "helix"; VISUAL = "helix"; PLAYWRIGHT_BROWSERS_PATH = "<browsers>"; }`. The user manager reads `environment.d`, so `systemd.user.sessionVariables` carries the same three plus `PATH = "$HOME/.local/bin:\${PATH}"`.
- `programs.zsh`: `enable`, `oh-my-zsh = { enable = true; theme = "robbyrussell"; plugins = [ "git" ]; }`, `autosuggestion.enable`, `syntaxHighlighting.enable`, `zsh-completions` in `home.packages`, and `initContent = builtins.readFile ./home/zsh/init.zsh`. `init.zsh` is the rendered `.zshrc` less these blocks: oh-my-zsh loading and the plugin list (Home Manager does these); PATH composition (`sessionPath` does it); the `dev` toolbox prompt; `NEWT_COLORS`; the Fedora fzf paths; and `zoxide init` (`programs.zoxide` and `programs.fzf` with zsh integration do these).
- `xdg.configFile."zsh/aliases.zsh"` and `xdg.configFile."zsh/functions"` come from the files above. The functions are the server profile's list less `claude`, `codex` and `dev`.
- `programs.git`: settings from the rendered `.gitconfig`, less `include.path` for the host file and `core.excludesfile`, which `programs.git.ignores` replaces from `modules/home/git/gitignore`.
- `programs.ssh`: `enable`, and `matchBlocks` for `babbie` (`hostname = "babbie.tailee4ebe.ts.net"; user = "pentaxis93";`), `babbie-seat` (the same, plus `extraOptions = { RequestTTY = "yes"; RemoteCommand = "tmux new-session -A -s main"; }`), `mani`, `oreb`, `weforge`, `git.weforge.build`, `github.com` and `*`. These are copied from the dotfiles' `private_dot_ssh/private_config` with `IdentityFile ~/.ssh/id_ed25519` and `IdentitiesOnly yes`. `babbie-host` is dropped.
- `home.file.".local/bin/clip-copy"`.

- [ ] **Step 5: Run the VM test**

Change Task 5's assertion to `su - pentaxis93 -c 'cd $(mktemp -d) && playwright-cli -s=vm-check open about:blank'`, and remove the `environment.etc."pentaxis93/playwright-browsers"` declaration from `modules/terminal.nix`.
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add modules checks
git commit -m "Declare the operator's home in Home Manager: shell, git, SSH and session variables"
```

### Task 7: The editors' and tools' configurations

**Files:**
- Create: `modules/home/tools.nix`, `modules/home/helix/{config.toml,languages.toml}`, `modules/home/lazygit/config.yml`, `modules/home/lf/{lfrc,preview,cleaner,icons}`, `modules/home/weechat/{alias,irc,keys,weechat,xfer}.conf`, `modules/home/playwright/cli.config.json`
- Modify: `modules/home.nix` (import `./home/tools.nix`)

**Interfaces:**
- Consumes: Task 6's rendered files and `home-manager.users.pentaxis93`.

- [ ] **Step 1: Add the VM assertions**

```python
for f in ["helix/config.toml", "helix/languages.toml", "lazygit/config.yml", "lf/lfrc", "lf/preview", "lf/cleaner", "lf/icons", "weechat/weechat.conf", "weechat/irc.conf"]:
    babbie.succeed(f"test -s /var/home/pentaxis93/.config/{f}")
babbie.succeed("test -x /var/home/pentaxis93/.config/lf/preview")
babbie.succeed("grep -qx 'save_config_on_exit = off' /var/home/pentaxis93/.config/weechat/weechat.conf")
babbie.succeed("jq -e '.browser.launchOptions.channel == \"chromium\"' /var/home/pentaxis93/.playwright/cli.config.json")
babbie.fail("grep -rqi chezmoi /var/home/pentaxis93/.config/lf/lfrc")
babbie.succeed("su - pentaxis93 -c 'hx --health >/dev/null'")
```

- [ ] **Step 2: Run the VM test to see it fail**

Expected: FAIL at `helix/config.toml`.

- [ ] **Step 3: Implement `modules/home/tools.nix`**

- Helix: `programs.helix.enable`, with `settings = builtins.fromTOML (readFile ./helix/config.toml)` and `languages = builtins.fromTOML (readFile ./helix/languages.toml)`. `programs.helix.package` is nixpkgs' helix; Home Manager adds it to the home, beside the system copy.
- lazygit: `xdg.configFile."lazygit/config.yml"`. `programs.lazygit` is not enabled, because it would write the same file.
- lf: `xdg.configFile` for `lfrc`, `icons`, and `preview` and `cleaner` with `executable = true`. Remove the lfrc binding that opens the chezmoi source. `programs.lf` is not enabled.
- WeeChat: `xdg.configFile."weechat/<name>.conf"` for each of the five. In the rendered `weechat.conf`, set `save_config_on_exit = off`: WeeChat would otherwise try to write its read-only files on exit. The declaration is the source, and `/set` changes last until WeeChat quits. Say so in a comment at the top of `modules/home/tools.nix`.
- `home.file.".playwright/cli.config.json"`.

- [ ] **Step 4: Run the VM test**

Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add modules
git commit -m "Carry the editors' and tools' configurations into the home"
```

### Task 8: The agent shortcuts, the status line and Codex's settings

**Files:**
- Create: `modules/home/agents.nix`, `modules/home/agent-shortcuts/{default.nix,cl,cx,agent_shortcuts.py,test_agent_shortcuts.py}`, `modules/home/claude/{statusline-command.sh,test_status_line.py}`, `modules/home/codex/{merge-settings.py,test_merge_settings.py}`
- Modify: `modules/home.nix` (import `./home/agents.nix`), `flake.nix` (checks `agent-scripts` and `codex-settings`)

**Interfaces:**
- Produces:
  - `pkgs.callPackage ./home/agent-shortcuts { }`: an `stdenvNoCC.mkDerivation` installing `$out/bin/{cl,cx}` and `$out/lib/agent-shortcuts/agent_shortcuts.py`, with `python3` in `buildInputs` so that the fixup phase patches the shebangs. `home.file.".local/bin/cl".source = "${pkg}/bin/cl"`, and likewise for `cx`. The scripts find their library through `Path(__file__).resolve().parent.parent`, which resolves into the package.
  - `merge-settings.py DECLARED_JSON CONFIG_TOML`: it merges the declared keys into the TOML file with `tomlkit`, keeping every other key and the comments. It creates the file and its directory when absent. When the existing file does not parse, it prints `codex settings: <path> is not valid TOML; declared keys not set` to stderr, leaves the file untouched and exits 0. It is run from `home.activation.codexSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] …` with `${pkgs.python3.withPackages (p: [ p.tomlkit ])}`. The declared keys are `check_for_update_on_startup = false` and `tui.status_line = [ "model-with-reasoning" "current-dir" "context-used" ]`. Home Manager `release-26.05`'s `programs.codex` has no `mutableSettings`, so this is the spec's named fallback; `programs.codex` is not enabled.
  - `checks.x86_64-linux.agent-scripts` runs both ported test files with `python3 -m unittest` (or `pytest` if they use it), and `shellcheck` on `statusline-command.sh`. `checks.x86_64-linux.codex-settings` runs `test_merge_settings.py`.

- [ ] **Step 1: Port the tests and write the merge tests**

Copy `tests/test_agent_shortcuts.py` and `tests/test_status_line.py` from pentaxis93-dotfiles beside their scripts. Change only the paths they load, and delete the status-line cases about Orca's hook. Write `test_merge_settings.py` with these tests:
- `test_absent_file_is_created_with_declared_keys`
- `test_operator_keys_survive`: an existing `model = "gpt-6.1-sol"` and `[projects."/x"] trust_level = "trusted"` remain after the merge.
- `test_declared_key_is_restored`: an existing `check_for_update_on_startup = true` becomes `false`.
- `test_comments_survive`
- `test_invalid_toml_is_left_alone`: the bytes are unchanged, the exit status is 0 and stderr has the message.
- `test_merge_is_idempotent`: two merges give identical bytes.

- [ ] **Step 2: Run the checks to see them fail**

Run: `tests/run --check agent-scripts codex-settings`
Expected: FAIL in evaluation, because the checks and scripts do not exist yet.

- [ ] **Step 3: Port the scripts and implement the merge**

`cl`, `cx` and `agent_shortcuts.py` are copied unchanged. `statusline-command.sh` is copied less its Orca block (the `orca_hook` lines), and its header names this repository as its source. `home.file.".claude/statusline-command.sh"` places it. Task 4's managed `statusLine` already calls it.

- [ ] **Step 4: Run the checks**

Run: `tests/run --check agent-scripts codex-settings`
Expected: PASS.

- [ ] **Step 5: Add the VM assertions and run the VM test**

```python
babbie.succeed("su - pentaxis93 -c 'command -v cl cx'")
babbie.succeed("su - pentaxis93 -c 'cl --help' | grep -q cl")
babbie.succeed("echo '{\"model\":{\"display_name\":\"Opus\"}}' | su - pentaxis93 -c 'sh ~/.claude/statusline-command.sh' | grep -q Opus")
babbie.succeed("su - pentaxis93 -c 'grep -qx \"check_for_update_on_startup = false\" ~/.codex/config.toml'")
babbie.succeed("test ! -L /var/home/pentaxis93/.codex/config.toml")
```

Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add modules flake.nix
git commit -m "Port the agent shortcuts and status line, and merge Codex's declared settings"
```

### Task 9: The workspace and the harness's worktrees

**Files:**
- Create: `modules/workspace.nix`, `modules/workspace/worktree-create`, `modules/workspace/worktree-remove`, `modules/workspace/test-hooks.sh`
- Modify: `modules/common.nix` (import `workspace.nix`), `hosts/babbie/default.nix` (set the paths), `flake.nix` (check `worktree-hooks`)

**Interfaces:**
- Produces:
  - Options in `modules/workspace.nix`, both `types.str` with no default: `pentaxis93.workspace.scratch` and `pentaxis93.workspace.worktrees`. `hosts/babbie` sets `/var/mnt/scratch` and `/var/mnt/worktrees`, and gives both mount points to the account with `systemd.tmpfiles.rules = [ "d /var/mnt/scratch 0755 pentaxis93 users -" "d /var/mnt/worktrees 0755 pentaxis93 users -" ]`.
  - The home's `xdg.configFile."weforge/workspace.toml"`, with `format_version = 1`, `scratch` and `worktrees` from the options.
  - `worktree-create`, which reads the hook's JSON on stdin (fields `name` and `cwd`). The repository's name is the base name of the directory holding `git -C "$cwd" rev-parse --path-format=absolute --git-common-dir`. It runs `git -C <that repository> worktree add -b "worktree-$name" "$root/<repository>/$name" HEAD` with all output to stderr, and prints the absolute path as its last stdout line. It exits non-zero, creating nothing, when `name` is empty or contains `/` or `..`, when the target exists, or when `cwd` is not in a Git repository.
  - `worktree-remove`, which reads `worktree_path`, refuses (exit 1) any path that is not strictly below `$root`, and otherwise runs `git worktree remove --force` on it from its main repository. This matches what Claude Code does when no hook is set. The branch is kept.
  - Both are packaged with `pkgs.writeShellApplication` (runtime inputs `git` and `jq`), with `$root` substituted from `pentaxis93.workspace.worktrees`. They are registered through Task 4's `pentaxis93.claudeCode.settings` as `hooks.WorktreeCreate` and `hooks.WorktreeRemove`, each `[ { hooks = [ { type = "command"; command = "<store path>"; } ]; } ]`.
  - `checks.x86_64-linux.worktree-hooks`: a `runCommand` with `git` and `jq` that runs `test-hooks.sh` against the two scripts built with `$root` set to a temporary directory.

- [ ] **Step 1: Write `test-hooks.sh` with these cases, each a function that exits non-zero on failure**

- `creates_under_repository_name`: in a temporary repository `demo`, `{"name":"bold-oak","cwd":"<demo>"}` prints `$root/demo/bold-oak`, which is a worktree on branch `worktree-bold-oak`.
- `names_the_main_repository_from_a_worktree`: the same call with `cwd` inside that worktree, and name `second`, gives `$root/demo/second`.
- `refuses_unsafe_names`: `""`, `a/b` and `..` each exit non-zero, and `$root` gains nothing.
- `refuses_existing_target`: a second `bold-oak` exits non-zero, and the first tree is unchanged.
- `refuses_outside_git`: a `cwd` outside any repository exits non-zero.
- `stdout_is_only_the_path`: stdout has exactly one line.
- `removes_inside_root`: removing `$root/demo/bold-oak` deletes the directory, and `git -C demo worktree list` no longer shows it, while the branch remains.
- `refuses_removal_outside_root`: `{"worktree_path":"/tmp/x"}` and `{"worktree_path":"<root>/../x"}` exit 1, and both paths, created first, still exist.

- [ ] **Step 2: Run the check to see it fail**

Run: `tests/run --check worktree-hooks`
Expected: FAIL in evaluation or at `creates_under_repository_name`.

- [ ] **Step 3: Implement the module and the two scripts**

- [ ] **Step 4: Run the check**

Run: `tests/run --check worktree-hooks`
Expected: PASS.

- [ ] **Step 5: Add the VM assertions and run the VM test**

```python
for d in ["/var/mnt/scratch", "/var/mnt/worktrees"]:
    babbie.succeed(f"test \"$(stat -c %U {d})\" = pentaxis93")
babbie.succeed("grep -qx 'worktrees = \"/var/mnt/worktrees\"' /var/home/pentaxis93/.config/weforge/workspace.toml")
babbie.succeed("grep -qx 'scratch = \"/var/mnt/scratch\"' /var/home/pentaxis93/.config/weforge/workspace.toml")
babbie.succeed("jq -e '.hooks.WorktreeCreate[0].hooks[0].type == \"command\" and .hooks.WorktreeRemove[0].hooks[0].type == \"command\"' /etc/claude-code/managed-settings.d/pentaxis93.json")
babbie.succeed("su - pentaxis93 -c 'mkdir -p ~/src/demo && cd ~/src/demo && git init -q && git commit -q --allow-empty -m x && echo \"{\\\"name\\\":\\\"vm\\\",\\\"cwd\\\":\\\"$PWD\\\"}\" | $(jq -r \".hooks.WorktreeCreate[0].hooks[0].command\" /etc/claude-code/managed-settings.d/pentaxis93.json)' | tail -n1 | grep -qx /var/mnt/worktrees/demo/vm")
```

Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add modules hosts flake.nix
git commit -m "Place the harness's worktrees and the Method's scratch on Babbie's bounded datasets"
```

### Task 10: The Radicle node

**Files:**
- Create: `modules/radicle.nix`, `checks/fixtures/radicle/radicle`, `checks/fixtures/radicle/radicle.pub`
- Modify: `modules/common.nix` (import it), `checks/fixture.nix` (`pentaxis93.radicle.listen = [ "192.0.2.10:8776" ]; pentaxis93.radicle.externalAddresses = [ ];`)

**Interfaces:**
- Produces: the options `pentaxis93.radicle.listen` and `pentaxis93.radicle.externalAddresses` (`types.listOf types.str`, no default), and `systemd.user.services.radicle-node`.

The rendered `config.json` is the old Babbie's, read on 28 October 2026. It is written in Nix with these values; only `listen` and `externalAddresses` come from the options:

```json
{
  "publicExplorer": "https://radicle.network/nodes/$host/$rid$path",
  "preferredSeeds": [
    "z6MkrLMMsiPWUcNPHcRajuMi9mDfYckSoJyPwwnknocNYPm7@iris.radicle.network:8776",
    "z6MkrLMMsiPWUcNPHcRajuMi9mDfYckSoJyPwwnknocNYPm7@irisradizskwweumpydlj4oammoshkxxjur3ztcmo7cou5emc6s5lfid.onion:8776",
    "z6Mkmqogy2qEM2ummccUthFEaaHvyYmYBYh3dbe9W4ebScxo@rosa.radicle.network:8776",
    "z6Mkmqogy2qEM2ummccUthFEaaHvyYmYBYh3dbe9W4ebScxo@rosarad5bxgdlgjnzzjygnsxrwxmoaj4vn7xinlstwglxvyt64jlnhyd.onion:8776"
  ],
  "cli": { "hints": true },
  "node": {
    "alias": "babbie",
    "listen": "<pentaxis93.radicle.listen>",
    "peers": { "type": "dynamic" },
    "connect": [
      "z6MkjhPJfa5NTXyCzafzYns8BgQVois3BDxjPm8oJhbduf5F@mani.tailee4ebe.ts.net:8776",
      "z6MkvmyaPn1RRY3T2CcRxRWQjCgkapnVbQSdyzKRpAiMZgjh@oreb.tailee4ebe.ts.net:8776",
      "z6MkusZXALaFL46hkVKbJEXNV3VHz3yd2qNBdD6t6rt8RHo2@seed.weforge.build:8776"
    ],
    "externalAddresses": "<pentaxis93.radicle.externalAddresses>",
    "network": "main",
    "log": "INFO",
    "relay": "auto",
    "limits": {
      "routingMaxSize": 1000, "routingMaxAge": 604800, "gossipMaxAge": 1209600,
      "fetchConcurrency": 1, "maxOpenFiles": 4096,
      "rate": { "inbound": { "fillRate": 5.0, "capacity": 1024 },
                "outbound": { "fillRate": 10.0, "capacity": 2048 } },
      "connection": { "inbound": 128, "outbound": 16 },
      "fetchPackReceive": "500.0 MiB"
    },
    "workers": 8,
    "seedingPolicy": { "default": "block" }
  }
}
```

The unit:
- `ExecStartPre`: `install -D -m 0644 <config> %h/.radicle/config.json`. `<config>` is a derivation that fails its build unless `rad config`, run with `RAD_HOME` set to a temporary directory holding the file, succeeds.
- `ExecStart`: `radicle-node --force`, followed by `--listen <addr>` for each address.
- `environment.RAD_PASSPHRASE = ""`.
- `unitConfig`: `ConditionUser = "pentaxis93"`, `ConditionPathExists = "%h/.radicle/keys/radicle"` and `StartLimitIntervalSec = 0`.
- `serviceConfig`: `Restart = "on-failure"` and `RestartSec = "2s"`.
- `wantedBy = [ "default.target" ]`. `RAD_HOME` is not set.

- [ ] **Step 1: Generate the fixture key and its DID**

Run: `ssh-keygen -t ed25519 -N '' -C '' -f checks/fixtures/radicle/radicle`, then copy both files into a scratch `RAD_HOME`'s `keys/` and run `RAD_HOME=<scratch> rad self --did`. Record the DID as `FIXTURE_DID` in the test script. The key is a snake-oil fixture, public by design; say so in a comment in `checks/babbie.nix`.

- [ ] **Step 2: Add the VM assertions**

```python
as_user = "machinectl shell pentaxis93@ /run/current-system/sw/bin/"
babbie.succeed(as_user + "systemctl --user is-system-running --wait || true")
babbie.fail(as_user + "systemctl --user is-failed radicle-node")
babbie.succeed(as_user + "systemctl --user show radicle-node -p ConditionResult | grep -qx ConditionResult=no")
babbie.succeed("install -d -o pentaxis93 -m 0700 /var/home/pentaxis93/.radicle/keys")
babbie.copy_from_host("${./fixtures/radicle/radicle}", "/var/home/pentaxis93/.radicle/keys/radicle")
babbie.copy_from_host("${./fixtures/radicle/radicle.pub}", "/var/home/pentaxis93/.radicle/keys/radicle.pub")
babbie.succeed("chown -R pentaxis93 /var/home/pentaxis93/.radicle && chmod 0600 /var/home/pentaxis93/.radicle/keys/radicle")
babbie.succeed(as_user + "systemctl --user start --no-block radicle-node")
babbie.sleep(10)
babbie.fail(as_user + "systemctl --user is-failed radicle-node")
babbie.succeed("test \"$(" + as_user + "systemctl --user show radicle-node -p NRestarts --value | tr -d '\\r')\" -gt 0")
babbie.succeed("ip addr add 192.0.2.10/32 dev lo")
babbie.wait_until_succeeds(as_user + "systemctl --user is-active radicle-node", timeout=60)
babbie.succeed(f"su - pentaxis93 -c 'rad self --did' | grep -qx {FIXTURE_DID}")
babbie.succeed("su - pentaxis93 -c 'rad config get node.alias' | grep -qx babbie")
babbie.succeed("su - pentaxis93 -c 'rad config get node.seedingPolicy.default' | grep -qx block")
babbie.succeed("test \"$(stat -c %a /var/home/pentaxis93/.radicle/config.json)\" = 644")
babbie.succeed(as_user + "systemctl --user kill -s KILL radicle-node")
babbie.wait_until_succeeds(as_user + "systemctl --user is-active radicle-node", timeout=60)
babbie.succeed("su - pentaxis93 -c 'rad node status'")
babbie.succeed("su - admin -c true; sleep 2; ! pgrep -u admin radicle-node")
```

Adjust the `machinectl shell` invocation if its output carries a trailing carriage return or exits zero on a remote failure. If it does, use `su - pentaxis93 -c 'XDG_RUNTIME_DIR=/run/user/1000 systemctl --user …'` throughout and say so in the test's comment. Either way, the assertions stay as written.

- [ ] **Step 3: Run the VM test to see it fail**

Expected: FAIL at `ConditionResult=no`, because the unit does not exist.

- [ ] **Step 4: Implement `modules/radicle.nix` and the fixture values**

- [ ] **Step 5: Run the VM test**

Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add modules checks
git commit -m "Run the Radicle node as the account's own service, configured as the old Babbie's"
```

### Task 11: The seat

**Files:**
- Create: `modules/tmux.nix`
- Modify: `modules/common.nix` (import it)

**Interfaces:**
- Produces: `systemd.user.services.tmux` with:
  - `serviceConfig`: `Type = "forking"`, `ExecStart = "${pkgs.zsh}/bin/zsh -lc 'exec ${pkgs.tmux}/bin/tmux new-session -d -s main'"`, `ExecStop = "${pkgs.tmux}/bin/tmux kill-server"`, `KillMode = "process"`, `OOMPolicy = "continue"` and `Restart = "on-failure"`.
  - `unitConfig.ConditionUser = "pentaxis93"`, `wantedBy = [ "default.target" ]`, `restartIfChanged = false` and `stopIfChanged = false`.

  The login zsh is this plan's addition to the spec. NixOS sets PATH on every unit, which hides `environment.d`'s PATH from a bare tmux. The login shell gives the server the same environment as an SSH login, including Home Manager's session variables. Say so in a comment.

- [ ] **Step 1: Add the VM assertions**

```python
babbie.wait_until_succeeds(as_user + "systemctl --user is-active tmux", timeout=60)
babbie.succeed(as_user + "systemctl --user show tmux -p OOMPolicy | grep -qx OOMPolicy=continue")
babbie.succeed(as_user + "systemctl --user cat tmux | grep -qx X-RestartIfChanged=false")
babbie.succeed(as_user + "systemctl --user cat tmux | grep -qx X-StopIfChanged=false")
babbie.succeed("su - pentaxis93 -c 'tmux has-session -t main'")
babbie.succeed("su - pentaxis93 -c 'tmux show-environment -g PATH' | tr := '\\n' | grep -qx /var/home/pentaxis93/.local/bin")
babbie.succeed("su - pentaxis93 -c 'tmux run-shell \"command -v cl\"' | grep -q /.local/bin/cl")
babbie.succeed("su - pentaxis93 -c 'tmux show -gv destroy-unattached' | grep -qx off")
babbie.succeed("loginctl enable-linger admin && sleep 3 && ! pgrep -u admin -x tmux")
babbie.succeed("su - pentaxis93 -c 'tmux new-window -d -t main \"sleep 600\"'")
babbie.succeed("pkill -KILL -u pentaxis93 -f 'sleep 600'")
babbie.succeed("su - pentaxis93 -c 'tmux has-session -t main'")
```

The last three lines model the OOM case by killing one process inside the unit's cgroup: the server and the session must survive.

- [ ] **Step 2: Run the VM test to see it fail**

Expected: FAIL at `is-active tmux`.

- [ ] **Step 3: Implement `modules/tmux.nix`**

- [ ] **Step 4: Run the VM test**

Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add modules
git commit -m "Keep a tmux server running from boot as the account's seat"
```

### Task 12: Rootless Podman

**Files:**
- Create: `modules/podman.nix`
- Modify: `modules/common.nix` (import it)

**Interfaces:**
- Consumes: `pentaxis93.local`.
- Produces:
  - `virtualisation.podman = { enable = true; dockerCompat = true; defaultNetwork.settings.dns_enabled = true; }`.
  - `virtualisation.containers.storage.settings.storage.rootless_storage_path = "${config.pentaxis93.local}/containers/$USER"`. The `driver` and `graphroot` stay at their defaults.
  - `systemd.tmpfiles.rules = [ "d ${local}/containers 0755 root root -" "d ${local}/containers/pentaxis93 0700 pentaxis93 users -" ]`. The root of `${local}` is `common`'s rule.

- [ ] **Step 1: Add the VM assertions**

```python
babbie.succeed("su - pentaxis93 -c 'podman load -i ${pkgs.dockerTools.examples.bash}'")
babbie.succeed("su - pentaxis93 -c 'podman run --rm --network none localhost/bash:latest bash -c true'")
babbie.succeed("su - pentaxis93 -c \"podman info --format '{{.Store.GraphRoot}}'\" | grep -q '^/var/lib/pentaxis93-local/containers/pentaxis93'")
babbie.succeed("su - pentaxis93 -c 'docker --version'")
```

Use the image name and tag that `podman load` reports for `dockerTools.examples.bash` if they differ from `localhost/bash:latest`.

- [ ] **Step 2: Run the VM test to see it fail**

Expected: FAIL at `podman load`, with command not found.

- [ ] **Step 3: Implement `modules/podman.nix`**

- [ ] **Step 4: Run the VM test**

Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add modules
git commit -m "Run rootless Podman with its storage on the local volume"
```

### Task 13: The Nix daemon and the builder

**Files:**
- Create: `modules/builder.nix`
- Modify: `hosts/babbie/default.nix` (import it), `checks/fixture.nix` (builder values)

**Interfaces:**
- Produces: the options `pentaxis93.builder.enable` (`types.bool`, no default) and `pentaxis93.builder.{hostName,sshUser,publicHostKey,keyFile}` (`types.str`, no default). `publicHostKey` is the base64 of the host key's public line, the form `nix.buildMachines` takes. Under `enable`:
  - `nix.settings.sandbox = true`.
  - `nix.settings.build-dir = "${local}/nix-build"`, with the tmpfiles rule `d ${local}/nix-build 0755 root root -`.
  - `nix.settings.max-jobs = 0`, `nix.distributedBuilds = true` and `nix.settings.builders-use-substitutes = true`.
  - `nix.buildMachines = [ { hostName; sshUser; sshKey = keyFile; publicHostKey; system = "x86_64-linux"; protocol = "ssh-ng"; supportedFeatures = [ "nixos-test" "big-parallel" "kvm" ]; } ]`.
  - `nix.gc.automatic = false` and `nix.settings.auto-optimise-store = false`.
- Fixture: `enable = true`, `hostName = "builder.invalid"`, `sshUser = "admin"`, `keyFile = "/etc/nix/fixture-builder-key"`, and `publicHostKey` set to the base64 (`printf '%s' "<line>" | base64 -w0`) of nixpkgs' `snakeOilEd25519PublicKey` from `nixos/tests/ssh-keys.nix` at the locked revision. Commit the literal and name its source in a comment.

- [ ] **Step 1: Add the VM assertions**

```python
babbie.succeed("test \"$(nix config show max-jobs)\" = 0")
babbie.succeed("nix config show sandbox | grep -qx true")
babbie.succeed("nix config show build-dir | grep -qx /var/lib/pentaxis93-local/nix-build")
babbie.succeed("test -d /var/lib/pentaxis93-local/nix-build")
babbie.succeed("grep -q '^ssh-ng://admin@builder.invalid x86_64-linux /etc/nix/fixture-builder-key ' /etc/nix/machines")
babbie.succeed("grep -q 'nixos-test' /etc/nix/machines && grep -q kvm /etc/nix/machines")
babbie.succeed("nix config show builders-use-substitutes | grep -qx true")
```

- [ ] **Step 2: Run the VM test to see it fail**

Expected: FAIL at `max-jobs`.

- [ ] **Step 3: Implement `modules/builder.nix` and the fixture values**

- [ ] **Step 4: Run the VM test**

Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add modules hosts checks
git commit -m "Evaluate in the guest and build on metal-1"
```

### Task 14: The documents, the full run and the merge

**Files:**
- Modify: `README.md`, `AGENTS.md`

**Interfaces:**
- Produces: `main` at the merged commit, `<MERGED>`, which weforge-infra pins.

- [ ] **Step 1: Check the module boundary**

Run: `grep -rnE 'sops|microvm|nixpkgs\.(pkgs|config|overlays)|specialArgs|allowUnfree|cargo|rustc|rustup|p93-governance|chezmoi|100\.[0-9]+\.[0-9]+\.[0-9]+' flake.nix hosts modules`
Expected: no output. Fixture lines in `checks/` are outside this grep.

- [ ] **Step 2: Rewrite `README.md` whole**

Write it for a reader who has never seen the repository. Cover what it declares, and the layout, in the rule's own words: `common` is what every host gets, and everything else is a module a host imports by name. Then how weforge-infra consumes `nixosModules.babbie`: the options table from the spec's "The interface to weforge-infra", with each option's meaning and no values. Then how to check: `tests/run`, its modes, and the three exports for a controller without Nix. Then what is deliberately not here: secrets, listen addresses, the guest's shell. Close with the December hosts in one sentence. Re-read `AGENTS.md` and make it agree.

- [ ] **Step 3: Format, then run everything**

Run: `$NIX fmt -- $(git ls-files '*.nix')`, then `tests/run`
Expected: `tests/run: all passed`.

- [ ] **Step 4: Commit, open the patch and ship**

```bash
git add -A && git commit -m "Describe the repository and how weforge-infra consumes it"
```

Open the patch from `babbie-host` with `superpowers:finishing-a-development-branch`; its description lists the checks run and their results. Merge it with `weforge:ship`. Record the merged commit as `<MERGED>`. Run `git ls-remote https://seed.weforge.build/z4CJuBukmtGdmNLCdVSGj5dRAWn5s.git refs/heads/main` and expect `<MERGED>`. Mark part 2 solved in the home issue.

---

## Phase C: the ecosystem and the close

### Task 15: weforge-ecosystem — the member row and the spec's copy

**Files (in weforge-ecosystem, worktree `/var/mnt/scratch/worktrees/weforge-ecosystem/nix-config-member` from `main`):**
- Modify: `README.md` (Members table)

**Interfaces:**
- Consumes: `rad:z4CJuBukmtGdmNLCdVSGj5dRAWn5s`.

- [ ] **Step 1: Open the sub-issue**

In weforge-ecosystem, `rad issue open --title "List pentaxis93-nix-config as a member" --label sub-issue`. Its body's first line is `Part of pentaxis93-nix-config (rad:z4CJuBukmtGdmNLCdVSGj5dRAWn5s) issue 8f7db5c4d2a275ae621c63f2bbbefd33ad39f05d.`. The body says: add the member row; delete branch `nix-config-design`, whose spec and plan now live in the home. Record its ID as `<SUB-ECO>`.

- [ ] **Step 2: Add the row and run the check**

Add `| pentaxis93-nix-config | The Nix configuration of the operator's machines | \`rad:z4CJuBukmtGdmNLCdVSGj5dRAWn5s\` |` after the `weforge-internal` row.
Run: `python3 checks/check.py`
Expected: exit 0.

- [ ] **Step 3: Commit, open the patch and ship**

```bash
git add README.md && git commit -m "List pentaxis93-nix-config as a member"
```

The patch description says `Resolves issue <SUB-ECO>.`. Merge it with `weforge:ship`.

- [ ] **Step 4: Retire the design branch**

The spec and this plan were committed only on `nix-config-design`, never on weforge-ecosystem's `main`, so removing the copy means removing the branch. Confirm with `git log main..nix-config-design --oneline` that it holds only the design's commits, and with `diff` that the home's copies of both files differ only by Task 1's ID edits. Then remove the worktree `/var/mnt/scratch/worktrees/weforge-ecosystem/nix-config-design`, the local branch, and the branch on the Radicle remote (`git push rad --delete nix-config-design`). Mark part 3 solved in the home issue.

### Task 16: Evidence and closing

**Files:**
- Create (in pentaxis93-nix-config, on a branch `evidence` from `main`): `docs/evidence/2026-10-babbie-host.md`

- [ ] **Step 1: Write the evidence record**

In the form weforge-infra's evidence takes: a heading, the plan and spec it belongs to, then numbered steps with commands and observed results, and no secret values. Record:
- the RID, the delegate revision, the seed URL's `ls-remote` result, and whether the operator seeded on Mani and Oreb;
- the weforge-infra patch and its merged commit, with the probe's results;
- `<MERGED>`, with `tests/run`'s full output summary and the VM test's duration;
- every decision this plan made beyond the spec: the importApply values for the "paths"; the login-zsh tmux start; the TEST-NET listen fixture; the Codex merge fallback; playwright-cli's version; fontconfig, if changed; `clang`, if changed;
- the weforge-ecosystem patch and the retired branch;
- what project 5 needs to know: the flake input `git+https://seed.weforge.build/z4CJuBukmtGdmNLCdVSGj5dRAWn5s.git?ref=main&rev=<MERGED>`; the six `pentaxis93.*` options and `pentaxis93.local`; that `nixosModules.babbie` imports `builder` itself; and that the module needs `radicle-node-1.10.3` permitted.

- [ ] **Step 2: Commit, open the patch and ship**

```bash
git add docs/evidence && git commit -m "Record the evidence of the babbie host module"
```

Open the patch with `superpowers:finishing-a-development-branch` and merge it with `weforge:ship`.

- [ ] **Step 3: Close the home issue**

Check that all three parts are marked solved, that `tests/run` passed on `<MERGED>`, and that the evidence file is on `main`. Then `rad issue state 8f7db5c4d2a275ae621c63f2bbbefd33ad39f05d --solved`.

- [ ] **Step 4: Rewrite the outline's status line and report**

Rewrite node `bbdccf89-e441-4242-80c9-837189e7f1c6` (the item's status line under "Create the configuration repository with Babbie as its first host") to: "Done <date>: pentaxis93-nix-config `rad:z4CJuBukmtGdmNLCdVSGj5dRAWn5s` at `<MERGED>`; evidence `docs/evidence/2026-10-babbie-host.md`. Project 5 pins it next." Follow the outline's branch "How we use this outline" for releasing the focus slot. Report to the operator: the RID, the seed request, `<MERGED>` and its input URL for project 5, and the decisions listed in the evidence.
