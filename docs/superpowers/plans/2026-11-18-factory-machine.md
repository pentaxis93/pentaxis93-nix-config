# The factory's machine: implementation plan

Date: 2026-11-18. Status: planned by a hand the Mayor charged on 2026-11-18,
from the approved spec with the operator's amendments of about 20:55Z, on
Opus by the operator's decision of about 19:59Z.
Slug: `factory-machine`. Home: pentaxis93-nix-config, with parts in
weforge-infra, the operator's dotfiles, weforge-commons, weforge-method, the
`weforge` command's repository and the weforge city.

**Spec:** `docs/superpowers/specs/2026-11-18-factory-machine-design.md`
(pentaxis93-nix-config).

> **For agentic workers:** the parts in weforge-infra, weforge-method and
> weforge-commons are rig parts, built by the dispatched path
> (`superpowers-build-from-convoy` over one convoy each, slung by the Mayor)
> from the build inputs `gc weforge-method derive` makes from this plan. A
> rig part's gates and deliveries are tasks outside its convoy, worked by
> the Mayor, a hand or the operator as each says. The parts in
> pentaxis93-nix-config, the operator's dotfiles, the `weforge` command's
> repository and the city are not rigs: each is a hand's, charged by the
> Mayor. A task's brief is what its bead carries, with this plan's Global
> Constraints and Decisions. Steps use checkbox (`- [ ]`) syntax.

**Goal:** guest 40 becomes `weforge`, WeForge's own machine, whose one working
account holds no root, no key that logs into another machine and nothing of
the operator's that the factory does not use; the acts the loop still needs
of the powers it loses are asked through a door, and the machine runs its own
restart deploy, so that the claim of the spec holds on the live machine and a
recorded proof run shows it.

**Architecture:** the rename goes first, by today's means, with the host's
configuration moving the guest's state in both directions so the window is
one deploy. Then two keys of the workers' own open one build service each,
an untrusted check account on `metal-1` and this guest's own client of the
compute pool. Then the door: a controller's account on this guest, reached by
one forced command, runs a fixed list of verbs from weforge-infra's canonical
main, among them a restart deploy that the machine confirms itself after a
fresh health check; the controller's key and token are replaced, not moved.
Then the account leaves `wheel`, `kvm` and the Nix daemon's trust, the
operator's own tools leave it, the connectors are hidden, and two units carry
files to and from the operator's devices; that deploy is the door's first
restart deploy. Then the workstations refresh their recovery checkouts
themselves, the machine's key comes off them, the record and the guidance are
written, the personal projects leave, and the proof run is recorded.

**Tech Stack:** NixOS 26.05 and Nix 2.34 flakes; NixOS VM tests
(`pkgs.testers.runNixOSTest`); deploy-rs through weforge-infra's `bin/deploy`;
sops-nix and weforge-infra's `ops` crate in Rust 1.98.0 (weforge-commons ADR
0014) for every program this change writes, the door among them; OpenSSH
forced commands; ZFS on `metal-1`; Tailscale; Radicle 1.10.3; Claude Code's
managed settings; chezmoi with the dotfiles' zsh and Python tests; Gas City
1.5.1+7497 and `bd` 1.3.2 as pinned in this repository.

## What the plan waits on

- **store-efficiency is built before this change,** by the operator's
  decision of 2026-11-18 (about 16:22Z). Part 1 is slung after
  store-efficiency's epic closes. This plan does not plan around it.
- **The rename's window is the Mayor's** (decision 12). This plan leaves its
  time open and states its two conditions as the spec gives them: before the
  window, the tenant's latest backup is read back as restorable and its time
  recorded; and the tailnet is checked for a device already named `weforge`.
  The Mayor's mail announcing the window says how long it expects and how
  the city is seen back (Delivery 3-1).
- **factory-identity's delivery** removes the stored GitHub login and the
  fine-grained GitHub token from the account. This change checks that they
  are gone (Gate 26-4) and does not remove them itself. If that delivery has
  not landed when the proof run starts, the proof run waits for it, and the
  Mayor says so on the epic.
- **The App is not registered on this machine** until part 17's deploy, unless
  the operator chooses otherwise (Delivery 17-4).

## How the parts are built

- **A rig part** (weforge-infra, weforge-method, weforge-commons) is made by
  `gc weforge-method derive <this plan> --part <n> --city ~/cities/weforge`.
  Its `#### Task <n>.<m>` sections are its convoy: they are built before the
  merge, and publish merges the part's one patch.
- **A gate** (`### Gate <n>-<k>`) is a task of a rig part that must close
  before the part is slung: a proof, an act of the operator's or a check of
  the Mayor's. **A delivery** (`### Delivery <n>-<k>`) is a task of a rig
  part after its merge: a deploy, an act on a machine, a proof on the live
  machine, or an act of the operator's. Gates and deliveries sit outside the
  part's `### Part` section, so derive does not read them; the planning
  session makes them by hand beneath the part in the rig's scope, and the
  part's chain runs gates, then the convoy's tasks, then deliveries, each
  blocked by the one before it alone. The Mayor slings a part only when its
  last gate is closed. Publish leaves the part open while a delivery is open;
  whoever closes the last delivery closes the part with the merge in the
  reason, as CONTRIBUTING's ship says.
- **A part that is not a rig's** (pentaxis93-nix-config, the dotfiles, the
  `weforge` command's repository, the city) is made beneath the change's
  epic in the city's scope. Every one of its tasks is a `#### Task` section,
  worked in order: a hand charged by the Mayor for the files, the patch
  delivered to the repository's main by the Mayor's form for a hand's
  branch, then the part's later tasks by whoever each names. Its branch is
  `factory-machine-<n>`, after the part's number.
- **A deploy is a task of its own,** labelled `deploy`, which says whether it
  restarts this machine and by which route it runs. Until Delivery 13-4, the
  route is today's: a deploy that does not restart this machine runs from
  it, and one that restarts it runs from Oreb or Mani, as the deploy guard
  decides and weforge-infra's operations guide says. From Delivery 13-4 on,
  a deploy from this machine asks the door; a deploy that restarts this
  machine still runs from a workstation, with the workstation's own operator
  key, until part 15's, the last by today's route. Part 17's deploy is the
  door's first restart deploy and proves it on the live machine; from it on,
  every deploy is the door's.

  **2026-12-20 amendment (change-path).** With change-path Part 1 deployed,
  a deploy that restarts this machine runs from it with `bin/deploy --restart`.
  A restart deploy that touches change-path's protected paths still goes
  through a workstation until the door takes over. Delivery 17-2 proves the
  first restart deploy through the door.
- **An act of the operator's** is a task for the Mayor to carry to the
  operator through the liaison, named where its part waits on it. Nothing of
  that part after it is slung or started before it closes.

## Global Constraints

Every task carries these in its brief.

- The spec is on pentaxis93-nix-config's `main` at its path. A brief that
  names a passage of it, as "the spec's "The door"", means that passage, read
  there whole; the brief and the Decisions win where they are more exact.
  The spec's claim, its six statements, its anti-goals and its constraints
  bind every task.
- **Nothing private.** Every bead, mail, patch, commit message, report and
  fixture is public text, weforge-infra's beads included: it names no
  address, no credential and no secret's value, and it names the change by
  its slug, never by a store ID. A secret is named by its role ("the
  fine-grained GitHub token"), not by its key in an encrypted file, outside
  weforge-infra's own files. The operator's own record is not named. Readings
  that would hold an address or a value stay under
  `/var/mnt/scratch/factory-machine/` and are summarised without them.
- **No sudo rule of any width** for the factory's account, no tailnet control
  for it, no free command through the door, and no request that carries a
  path, branch, option or text that becomes part of a command (the spec's
  anti-goals).
- **Every rule is given with its reason,** in the style of the texts it joins.
- **A test is seen failing first,** for the reason the behaviour is missing,
  then made to pass. A Rust test of a function not yet written fails to
  compile, so the task first declares the function with a body that does
  nothing.
- **Each repository's own checks** are the verification: pentaxis93-nix-config
  `tests/run` (`--quick` skips the VM; `--check NAME` selects);
  weforge-infra `tests/run --quick` and `tests/run --check NAME`, with the VM
  tests of the task named; weforge-method `nix flake check`; weforge-commons
  `cargo test`; the dotfiles' tests in their README's "Verify"; the
  `weforge` command's `Checks:` line in its AGENTS.md; the city `gc lint .`.
- One Nix command at a time; `free -m` first, and stop below 1 GiB
  available. A tool call ends after ten minutes, so a long run is started
  detached (`setsid -f nohup <command> < /dev/null >
  /var/mnt/scratch/factory-machine/<task>.log 2>&1`) and read from the log's
  end.
- On this machine `cargo` is the compute pool's client; set
  `CARGO_TARGET_DIR=/var/mnt/scratch/factory-machine/target`.
- A session works from `pwd -P`, never a path through a link.
- **History keeps its words.** Specs, plans, evidence, decision records'
  bodies and the planning store's records are not edited to change the
  machine's name. Only current texts are.
- Commit subjects are one imperative sentence in each repository's own
  style: no prefix where its history has none, and the dotfiles' type prefix
  (`feat:`, `fix:`, `docs:`) there. No em-dashes in any text.
- A part's blockers form one chain: each task is blocked by the one before it
  alone. No parent or blocking edge crosses scopes; the Mayor orders the
  parts.

## Decisions this plan makes

Within the spec and its "Left to the plan and the builder".

1. **Gates and deliveries.** derive makes every `Task` of a rig part a bead of
   its convoy (weforge-method `src/derive.rs`), so a step that must come
   before the build or after the merge is a gate or a delivery, made by hand
   in the same scope and chained with the convoy's tasks (How the parts are
   built). This keeps each part's merge single and its deploy a task of its
   own, as metal-one-space's plan kept its by-hand deploys.
2. **The two repositories named weforge.** The city's parts carry
   `member:weforge`, as native-continuity's and factory-definition's do. The
   `weforge` command's repository (`rad:zyT4ocmuv2yx1aT2B9CQVwtVoFzr`) carries
   `member:weforge-command`, so that each label names one repository; derive
   and the Mayor tell parts of one repository apart by their part number.
3. **The deploy guard learns the missing guest in part 1,** before the rename
   rather than with it. The guard runs from the caller's checkout, so it
   takes effect at its merge and costs nothing until a target stops declaring
   the guest; with it in part 1, no checkout of main between the rename's
   merge and its window lacks it.
4. **The move's declaration.** A guest declares the name it had before,
   `weforge.guests.<name>.formerName` (the builder may name it otherwise),
   and the dataset preparation acts on it as the spec's "How the state
   moves" says. The mark is a ZFS user property on the moved dataset, holding
   the earlier name. Both the parent and every place were made with an
   explicit mount point, which a `zfs rename` keeps, so the move sets each
   mount point anew, and the move back sets them back. The snapshot taken
   before the first move is `rpool/vm/<earlier>@before-rename` and is kept.
   The survey found the spec and an earlier evidence record disagreeing on
   whether a deploy stops the runner of a guest dropped from the declaration;
   the forward move stops the earlier name's runner and file-sharing daemon
   itself, so either is covered, and the VM test records which holds.
5. **The backup's account and Borg repository do not change** (the spec's
   "The rename"). weforge-infra derives the Storage Box folder, the custodian's
   reader path and three `ops` commands' paths from the tenant's name. The
   tenant's facts gain the folder its backup is kept in, which stays the
   earlier one for this tenant and defaults to the name for every other, and
   every reader uses that fact. Borg's archive names follow the host name, so
   archives from the rename on carry the new prefix: the custodian's pruning
   and `backup prove` read both prefixes for this tenant.
6. **What keeps the word babbie as an identity.** bd's `node_id` and the
   planning hub's first commit name a replica in the store's history, and the
   allowed signers that the seed and `install.sh` carry label a key inside
   released files. Each is kept as it is, as the node's DID is: the first two
   because they identify a replica, not a machine's name in use; the last
   because a released file's bytes do not change. The texts that read these
   labels say once that the machine's earlier name labels them.
7. **The health checks are made anew** as `weforge-healthy` and
   `weforge-backed-up`, since `secrets reconcile` makes a declared check by
   its name and writes its ping address; the old two are removed by the
   operator (Delivery 10-1). The builder may rename in place instead, and then
   that delivery removes nothing.
8. **The check builds' proof uses a forced-untrusted daemon.** Before any
   account exists, a whole check run goes through `metal-1`'s Nix daemon as an
   untrusted client by the store URL's remote program,
   `nix-daemon --force-untrusted`, over today's key (Gate 11-1). It reads what
   the check account will see, and changes nothing on `metal-1` but its
   store, which every check run already fills.
9. **The callers switch to the door when the controller's key leaves the
   home.** `bin/deploy` and `bin/ops`, run on this guest by the factory's
   account, ask the door once the door's key is placed and the factory's
   home holds no controller key, and run as today until then. The spec's
   "What callers see" asks that they run as today until the door is there;
   this makes "there" the moment the old key leaves the home (Delivery
   13-4), after the door is proven with the new key, so that part 13, which
   re-encrypts every secret to a recipient the door does not yet hold, runs
   by today's route, and parts 14 and 15, which remove the old recipient,
   run through the door with the new key: a reconcile that removed the old
   recipient while decrypting with it would fail at its next read.
10. **The restart deploy is asked as `bin/deploy --restart <target>`,** which
    sends the verb `deploy-restart`; a plain `bin/deploy .#metal-1` that would
    restart this machine is refused with the remedy naming `--restart`.

    **2026-12-20 amendment (change-path).** change-path Part 1 introduces this
    command before the door, with `bin/deploy --restart --prepare <target>` to
    prepare the candidate ahead of activation. The launcher calls the engine
    directly until Task 12.7's conditions for sending the verb are met.
11. **The new token is placed before the old is revoked.** The operator makes
    the secrets manager's new machine token and places it in the controller's
    account in part 12, and revokes the old one at Delivery 13-5, since
    `bin/ops` by today's route reads the old one until the old files leave
    the home.
12. **The list of secrets the old key can still read** is written on the
    host's scratch, never in a public text, and reaches the operator through
    the Mayor (Delivery 12-5). The operator's decision is recorded on the
    epic by the secrets' classes, in the spec's order of value, without a
    value or an encrypted file's key. The re-issue rides on the
    re-encryption without the old key: part 14 raises each chosen secret's
    declared generation (Task 13.3) beside the old key's removal, and part
    15's reconcile through the door issues them anew, so the two need one
    pair of merges, not two. A chosen passphrase, Borg key or Storage Box key
    is rotated by the operations guide's coordinated procedure in a change of
    its own, which the Mayor files.
13. **The temporary grant names this device alone.** Every WeForge guest
    carries `tag:guest`, so a grant from the tag would let each of them reach
    the workstations' SSH; the operator's policy names this device as the
    grant's source.
14. **This machine's Radicle `connect` entries for Mani's and Oreb's nodes
    stay** with the aliases' removal in part 20: they are the node's peers,
    which carry the personal projects' and weforge-infra's delegation, not a
    login.
15. **Data keys rotate when a recipient leaves** (Task 13.2). `sops
    updatekeys` keeps a file's data key, so without a rotation the old key
    and any earlier ciphertext in history would read every later value, and
    the spec's "decrypts nothing written from then on" would not hold.
16. **Part 5 leaves weforge-method's programs alone.** The pack's pin moves
    only while nothing under `src/` and the build's files differs from the
    installed build (`PROGRAM_PATHS`, `src/pin.rs`), so a text change there
    would hold every later pack change behind a delivery of programs. The
    messages under `src/` that name the machine change with the pack's next
    change of programs, which the Mayor files.
17. **The rename's reach is the spec's table.** The survey found the machine
    named in current files of repositories the table does not list
    (weforge-explorer's agent guidance, gazette-works' agent guidance,
    gazette-craft's skills, a weforge-docket test). Each is a small change of
    its own, filed by the Mayor for its repository, not a part of this plan.

18. **The signature's form** (the spec leaves it to the plan). A signed
    tag on the main commit, made from one of the operator's devices with
    git's SSH signing (`git -c gpg.format=ssh -c user.signingkey=<the
    device's key> tag -s door/<commit> <commit> -m "Signed for the door"`)
    after the operator has read the change in their own checkout (`git diff
    <last accepted>..<commit> -- <the paths the refusal names>`), and pushed
    alone, `git push rad refs/tags/door/<commit>`, never with a branch, so
    that no stale `main` lands in a namespace that becomes a delegate's at
    Delivery 19-1. The device's node carries it into its namespace of
    weforge-infra, which this machine's node fetches (Gate 12-2 proves it)
    and the door's fetch reads (Task 12.3). A tag, not a signed commit,
    because the factory writes the commits and the operator signs one after
    it exists.
19. **The rotation's interval is 90 days,** declared once, in the city's
    order that opens the task (Task 24.2), which the operations guide's
    procedure names, so that a credential copied before a rotation stops
    working within a quarter; its first fall is 90 days after part 15's last
    delivery.
20. **The signed paths are the four the operator named, read narrowly,
    and the signatures fall where the door first runs a change to them:**
    part 12's merge (its first run, Delivery 12-2), part 13's (Delivery
    13-2), part 14's (Gate 15-1) and part 15's (Delivery 15-1). "The door's
    own code" is the door's program and its declaration on this machine,
    not the whole `ops` crate it is built in: the crate, `bin/`, the flake's
    inputs and this machine's definition change in most of weforge-infra's
    merges (178 of 511 since 2026-10-18 touched `bin/`, `ops/` or `flake.*`,
    against 9 for the operator keys and the rules), and holding them would
    make the signature a step of nearly every change, against the decision's
    "such changes are rare". So part 17's new files in the crate need no
    signature, and the spec's first statement says plainly that those
    programs, their inputs and this machine's definition reach the
    controller's key unsigned. Whether that narrow set meets the decision's
    reason is the operator's to weigh (Left to the Mayor).

## The routine acts sessions make as `admin` today

The spec asks the plan to read weforge-infra's operations guide and a month
of deploying tasks for routine acts of the kind the four named acts are, and
to declare each the same way or name it as a person's. The reading was made
for this plan on 2026-11-18; its sources are the operations guide's sections
and the planning store's deploying tasks from 2026-10-18.

The store records fewer acts than the guide describes. Of the four the spec
names, only the seed's check has recorded runs in the month; the seed's
publish, a following guest's retry and starting Gazette's day are in the
guide and were approved in the brainstorm, with no recorded instance. Each
act found is sorted here; Task 12.2 declares what this table declares.

| Act | Machine | Seen | Sorted as |
| --- | --- | --- | --- |
| The seed's check: read the registry's and the observatory's versions, start the observatory's stats unit once and read that its output is newer than the deploy | seed | once in the guest; its versions also read from the public registry | **named act**, of the `run` form: a program the seed's definition installs, which prints the two versions and starts the unit |
| The seed's check, second step: `cargo xtask check-seed` against the seed's public endpoints from a `weforge` checkout at the pin | this machine (both recorded runs; the guide says Mani) | twice | **not an `admin` act**: it runs on this machine, its cargo through the pool, by Gate 12-1 |
| The seed's publish at a release of the `weforge` command | seed | in the guide; none in the month | **named act**, of the `run` form, with the door's bounded input (Task 12.3) |
| A following guest's retry: remove its failure marker, start its build unit | each following guest | in the guide; none in the month | **named acts**, one of each form per following guest |
| Starting Gazette's day after a deploy restarted its guest | gazette | in the guide; none in the month | **named act**, of the `start` form |
| Whether Gazette's day runs, before a deploy that changes its guest | gazette | once | **the door's `read`** of the declared unit |
| A machine's timers' and units' state after its deploy (the compute pool's eviction timer and unit, the store collector's timer), and its disk's use | compute-1, this machine | once each | **the door's `read`**: the machine's failed units and its health check's last result, which covers the disk's conditions |
| Starting a machine's health check after a deploy, which pings | compute-1, this machine | once each | **named act**, of the `start` form, one per machine |
| Reading a guest's backup job's journal after a failed backup | gazette | twice | **the door's `read`** of the declared unit |
| Reading a guest's backup exclusions | gazette | once | **not an `admin` act**: they are weforge-infra's declaration, read from its main |
| A drill's reads of a firewall table on this machine | this machine | about 150, one drill | **a named act** of the `run` form if the drill runs again; deleting the table is **a person's** |
| Manual starts of the store's collection | this machine | seven, ending 2026-11-11 | **none**: the collector has run on its timer since |
| Sending a file by Tailscale's file sharing | this machine | four | **the outbox** (Task 17.1) |
| A reboot of this machine | this machine | planned once, not shown run | **a person's** |
| Starting `metal-1`'s own store collection when its store neared its quota | metal-1 | once | **a person's**, as a recovery; declared as a named act if it recurs |
| Removing a guest's store and local disk images and starting it again | metal-1 | once, by a deploy script on a workstation | **a person's**: it destroys a tenant's state |
| Reading a deploy's unit journal and stopping or starting the mirror timer on a workstation | Oreb, Mani | about ten changes | **ends**: no deploy runs from a workstation after part 14, and the refresh pauses the mirror itself (part 18) |

Acts found after the build are declared by a merged change in one of the
three forms, or named as a person's (the spec's "A named act").

## Proofs first

Each item the spec leaves "to prove before the build relies on it", the task
that proves it, the first task that rests on it, and what happens if it fails.

| Proof | Task | Rests on it | If it fails |
| --- | --- | --- | --- |
| A whole check run passes through an untrusted connection to `metal-1`'s Nix daemon | Gate 11-1 | Task 11.1 | The spec's fallback, in its order: the setting an untrusted client cannot pass is found and set on `metal-1`'s daemon (Task 11.1 gains it); if that fails, checks build through this machine's own daemon, with the local store's headroom stated and concurrent check runs limited (Task 11.5's second form). The route taken is recorded on the part |
| The sessions' ordinary commands work as an untrusted Nix user | Task 16.1 | Task 16.4 | A setting a command needs is set machine-wide in `nix.settings`, as the caches are; a command that needs trust itself stops the part and is mailed to the Mayor |
| The managed setting hides the connectors from a new session, and what a process holding the login's credential can still reach | Task 16.2 | Task 16.6 | Stop and mail the Mayor: statement 5 and decision 7 rest on it |
| A pool run can reach the seed's public address | Gate 12-1 | Task 12.2 (the seed's check) | The seed check's second step is named beside the claim as a dependence, and a follow-up is filed for it (the spec's "The operator's host work") |
| A tagged guest can still send and receive by Tailscale's file sharing, and the policy admits the operator's devices to the tagged guest's seat and node | Gates 3-1 and 3-2 | Delivery 3-4 (the tag) and Task 17.1 | Policy: the operator's policy tests fail on save and nothing is tagged until they pass; file sharing: the inbox and the outbox stay as the two fixed places and the operator's devices carry files over their own logins (the spec's fallback); Task 17.1 then builds no tailnet half |
| The dataset's move keeps the guest's state forward and back, and the changed network card address breaks nothing | Task 1.2 (the VM test) | Delivery 3-2 (the window) | The part does not merge; a failing step returns the move to the builder, and the window waits |
| The restart deploy confirms and rolls back as designed, with the deploying side cut off in the middle of the switch | Tasks 12.8 and 12.9 (the VM test) | Delivery 17-2 | If the switch does not survive the cut, the door starts the activation on the host detached from the connection (the spec's fallback), and the VM test proves that form |
| A device's signed tag reaches this machine's storage and the door's fetch | Gate 12-2 | Task 12.12 | Part 12 is not slung; the Mayor brings Decision 18 back for another carrier |
| The measured restart from which the window is set | Deliveries 1-1 (where it restarts this machine), 3-2 and 11-2 record it | Task 12.9 | With no reading, Task 12.9 waits for the next restart of this machine and its reading |
| Which other routine acts sessions make as `admin` today | This plan's reading, above | Task 12.2 | Acts found later are declared by a merged change or named as a person's |
| Which secrets in weforge-infra's history the old key can still read | Delivery 12-5 | Part 14 | It is a list for the operator's decision, not a proof |

## The parts, in the spec's order

| Spec part | Parts here | Scope |
| --- | --- | --- |
| 1. The rename | 1 weforge-infra; 2 pentaxis93-nix-config; 3 weforge-infra; 4 the dotfiles; 5 weforge-method; 6 weforge-commons; 7 the `weforge` command; 8 the city; 9 pentaxis93-nix-config; 10 weforge-infra | rigs: 1, 3, 5, 6, 10; city: 2, 4, 7, 8, 9 |
| 2. The two build keys | 11 weforge-infra | rig |
| 3. The door | 12, 13, 14, 15 weforge-infra | rig |
| 4. What leaves the workers' account | 16 pentaxis93-nix-config; 17 weforge-infra | city: 16; rig: 17 |
| 5. The workstations refresh themselves | 18 the dotfiles; 19 weforge-infra | city: 18; rig: 19 |
| 6. The machine's key comes off the operator's devices | 20 pentaxis93-nix-config | city |
| 7. The record and the guidance | 21 weforge-commons; 22 weforge-method; 23 weforge-infra; 24 the city; 25 pentaxis93-nix-config | rigs: 21, 22, 23; city: 24, 25 |
| 8. The cleaning and the proof run | 26 weforge-infra | rig |

Within the rename the order is the spec's "The order within it": part 1 is
deployed under the old name before part 3 merges; part 2 merges before part
3; part 3 merges when the Mayor is ready to deploy it, and its window follows
at once; parts 4 to 10 follow the window. Each later spec part waits on the
whole of the one before, except where a part below says what it waits on.

---

## Spec part 1: the rename

### Part 1: weforge-infra, the dataset's move and the deploy guard

Repository weforge-infra, `rad:z4UfkCMB1pmskpWMQUutj8yr7aLF3`, private,
default branch `main`, rig `weforge-infra` (prefix `wi`). Built by the
dispatched path, slung after store-efficiency's epic closes; `tests/run
--quick` at publish's preflight, with the VM tests each task names run in its
own verification. It teaches the host's dataset preparation that a guest may
have been renamed, in both directions, and the deploy guard that a target may
no longer declare the guest it runs in, and it declares no rename yet: guest
40 is still `babbie` after it. Its deploy goes by today's route, from this
machine or from a workstation as the deploy guard's dry run decides
(Delivery 1-1). The part is done when the
move, its VM test, the guard's new refusal and their documents are on
`main`, and Delivery 1-1 has deployed them.

**Requirements**

1. The deploy guard refuses, from inside a guest, a deploy whose `metal-1`
   target no longer declares the guest it runs in.
2. A VM test of a host with a guest proves the move forward, the move back
   on a rollback, and that no path leaves an empty dataset in use, step by
   step in each direction.
3. The host's dataset preparation moves a renamed guest's state forward and
   back, stopping the earlier name's runner first, and creates a dataset only
   when neither move applies.
4. weforge-infra's operations guide says how a guest is renamed and what
   moves, and the comment on the dataset unit's name is right.

#### Task 1.1: the guard refuses a target that no longer declares its guest

**Covers:** 1

**Files:**
- Modify: `ops/src/deploy_guard.rs`, `ops/src/bin/deploy-guard.rs`
- Modify: `tests/deploy-launcher.sh`
- Test: `ops/src/deploy_guard.rs` (its `mod tests`), `tests/deploy-launcher.sh`

**Brief:**

The spec's "The order within it", item 3, and Decision 3. Today the guard
reads the running guest's name from `/etc/weforge/tenant`, builds the
candidate `metal-1` toplevel, runs its `switch-to-configuration
dry-activate` on the host, and refuses when that would stop or restart the
guest's runner, its file-sharing daemon or a unit they require. A target
from which the guest's declaration is gone may pass that test while still
stopping the guest. The guard gains a step before the dry run: it evaluates
whether the candidate `metal-1` configuration still declares a guest named
as the running one (the attribute `weforge.guests.<tenant>` of the target's
configuration, read by the same evaluation the build uses), and refuses when
it does not, in weforge-infra's refusal form (`refused: <reason>` and `to
proceed: <remedy>`, exit 3), the reason naming the guest and the remedy
saying to deploy from a workstation. A target that declares the guest goes on
to the dry run as today. `decide()` takes the evaluated fact as a field of its
evidence, so the rule is unit-tested on plain data.

Tests, seen failing first: `refuses_a_target_without_the_guest` (evidence
whose target does not declare the tenant: refused, exit 3, the reason names
the tenant); `allows_a_target_that_still_declares_the_guest` (the existing
allowing cases, with the field set, still allow); `missing_declaration_evidence_refuses`
(no answer from the evaluation: refused, as missing evidence is today). In
`tests/deploy-launcher.sh`, a case whose stub evaluation answers that the
guest is undeclared, expecting the refusal and no `deploy` call.

Verify: `tests/run --check ops deploy-launcher`, then `tests/run --quick`.

Commit: subject `Refuse a deploy from a guest whose target no longer declares it`.

- [ ] **Step 1: write the failing tests** and declare the new evidence field;
      run `tests/run --check ops deploy-launcher`; expected: the new cases
      fail on their assertions.
- [ ] **Step 2: implement the evaluation step and the rule.**
- [ ] **Step 3: run the checks**; expected: pass.
- [ ] **Step 4: commit.**

#### Task 1.2: the dataset preparation learns the rename, proven by its VM test

**Covers:** 2, 3

**Files:**
- Create: `tests/nixos/guest-rename.nix`
- Modify: `flake.nix` (register `guest-rename`)
- Modify: `os/hypervisor/guests.nix` (the option, and the unit
  `weforge-guest-dataset-<name>`)
- Modify: `tests/places.nix`
- Test: `tests/nixos/guest-rename.nix`, `tests/places.nix`

**Brief:**

The spec's "How the state moves" and its "Tests" ("The rename's VM test"),
whole, with Decision 4; the move itself is that passage's first two bullets
and the fourth's first half. The VM test is written first and seen failing,
and the move is then written until it passes, in one task and one commit, so
that main never holds a failing check.

The option `formerName` (nullable, default null) on a declared guest. A
declared guest's options are a strict submodule, so a test that sets the
option fails to evaluate until it exists: the option is declared first, with
nothing reading it, so that the test fails for the reason the move is
missing.

The VM test. Model the host on `tests/nixos/guest.nix`: a host node
importing `os/hypervisor/guests.nix` that creates `rpool` and `rpool/vm`
itself, with a small guest `alpha` declaring one share place and one volume
place. The test script, in order:

1. Boot with `alpha` declared. Write a marker file into the guest's state
   (`/srv/guests/alpha`), one into each place, and note the guest's MAC.
2. Switch to a configuration that declares the same guest as `beta` with
   `formerName = "alpha"`. Assert, each step by name: `microvm@alpha` and
   `microvm-virtiofsd@alpha` are inactive; the snapshot
   `rpool/vm/alpha@before-rename` exists; `rpool/vm/beta` and its children
   exist and `rpool/vm/alpha` does not; each mount point is the new name's
   (`/srv/guests/beta`, `/srv/places/beta/<place>`), and `findmnt` agrees;
   `/var/lib/microvms/beta` exists and `/var/lib/microvms/alpha` does not;
   the moved dataset carries the mark naming `alpha`; `microvm@beta` is
   active and every marker file is there; the guest's MAC changed and the
   guest answers on its granted address.
3. Switch back to the first configuration, as a rollback does. Assert the
   inverse, step by step: `microvm@beta` stopped first and its filesystems
   unmounted; `rpool/vm/alpha` back with its mount points; the runner's state
   directory back; the mark cleared; the snapshot still there;
   `microvm@alpha` active with every marker file.
4. Assert that at no point did a second, empty dataset exist for either name
   (`zfs list -H -o name -r rpool/vm` after each switch names one guest
   dataset with its places).
5. With neither dataset nor mark, a newly declared guest `gamma` gets a
   created dataset, as today.
6. With `beta` declared and its dataset marked `alpha`, a configuration that
   declares both `beta` and a new guest named `alpha` creates an empty
   `rpool/vm/alpha` for the new guest and leaves `beta`'s dataset where it
   is.

Register it in `flake.nix` beside `guest`. The check name equals the file
name, so `tests/run --quick` treats it as a VM test.

The move. The unit's script gains, before today's create-if-missing:

- When `rpool/vm/<name>` is missing and `formerName` is set and
  `rpool/vm/<formerName>` exists: stop `microvm@<formerName>` and
  `microvm-virtiofsd@<formerName>` and wait until both are inactive; unmount
  the earlier dataset's places and the dataset; snapshot
  `rpool/vm/<formerName>@before-rename` (recursive) unless it exists; `zfs
  rename` it with its children to `rpool/vm/<name>`; set the parent's and
  each place's mount point to the new name's paths; move
  `/var/lib/microvms/<formerName>` to `/var/lib/microvms/<name>`; set the
  mark (a user property, the builder names it) to `<formerName>`.
- When `rpool/vm/<name>` is missing and a dataset under `rpool/vm` carries the
  mark `<name>`, and that dataset's own name is declared as no guest in this
  generation (a rollback to the generation that declares the earlier name,
  never a new guest that happens to reuse an earlier name): stop the later
  name's runner and file-sharing daemon first (the
  later name is that dataset's own last component), unmount its filesystems,
  rename it back, set its and each place's mount point back, move the
  runner's state directory back, and clear the mark. The snapshot stays.
- Only when neither holds does it create, as today.

Each step is idempotent, so a run interrupted between steps completes on the
next start, and each failure exits non-zero before the guest starts, since the
identity unit requires the dataset unit. The reverse branch needs no
declaration, so the generation of this part, which declares no rename, already
holds it: a rollback from part 3's generation lands here.

`tests/places.nix` asserts the script's text by `hasInfix`; add assertions
that the script names the mark, the snapshot and the runner's state
directory, and that the create branch follows both moves.

Verify: `tests/run --check guest-rename` fails on step 2's first assertion
before the move is written; then `tests/run --check places guest-rename
guest`, then `tests/run --quick`.

Commit: subject `Move a renamed guest's state forward and back in the dataset preparation`,
holding the VM test.

- [ ] **Step 1: declare the option** with nothing reading it, then write the
      VM test and register it.
- [ ] **Step 2: run `tests/run --check guest-rename`**; expected: FAIL at the
      move's first assertion, since the preparation creates an empty
      `rpool/vm/beta`.
- [ ] **Step 3: add the text assertions to `tests/places.nix`**; run `tests/run
      --check places`; expected: FAIL.
- [ ] **Step 4: write both branches.**
- [ ] **Step 5: run `tests/run --check places guest-rename guest`**; expected:
      pass, the VM test's every step.
- [ ] **Step 6: run `tests/run --quick`**, then commit the test and the move
      together.

#### Task 1.3: the rename's documents

**Covers:** 4

**Files:**
- Modify: `docs/operations.md` (a section "Rename a guest"), `os/host/metal-1/disk.nix`
  (the comment naming the dataset unit)

**Brief:**

A section in the operations guide, beside creating and destroying a guest:
what a guest's name derives (its dataset and places, mount points, runner
state, MAC and link-local address, tap, health check's name, the tenant's
backup folder by Decision 5), that `formerName` makes the host move the
state in the deploy that renames and back in a rollback, that the move stops
the earlier runner itself, that the snapshot `@before-rename` is kept, that
the deploy guard refuses a rename's deploy from inside the guest, and that
`formerName` is removed in a later change once the rename is proven. Correct
the comment in `os/host/metal-1/disk.nix` that names
`weforge-guest-<tenant>` as the dataset's preparer: it is
`weforge-guest-dataset-<tenant>`. Use the documentation skill
(`weforge-method.documentation`).

Verify: `tests/run --quick`.

Commit: subject `Say how a guest is renamed`.

- [ ] **Step 1: write the section and the comment.**
- [ ] **Step 2: run the checks and commit.**

### Delivery 1-1: the deploy of `metal-1` under the old name (deploy)

Labelled `deploy`. **Restarts this machine: as the guard decides.** The spec
expects the dataset unit's change to restart the guest; the unit is a
oneshot without `RemainAfterExit`, and a changed inactive unit is not
restarted, so the guard's dry run settles it. By today's route: from this
machine if the guard allows it, otherwise from Oreb or Mani as
weforge-infra's operations guide says, at a seam the Mayor picks, as for any
restart of this machine: no build running, no hand mid-step, its own handoff
taken, and the liaison told.

- [ ] **Step 1:** in weforge-infra's checkout at part 1's merge commit,
      `bin/deploy --skip-checks .#metal-1` on this machine; if the guard
      refuses it as restarting this guest, the same on a workstation,
      detached, until `Deployment confirmed.` with no rollback line.
- [ ] **Step 2: the measured restart,** where the deploy restarted this
      machine. Record, from the deploy's own log and this machine's journal,
      the time from the host's activation to: the guest's `weforge-health`
      succeeding, the city's supervisor active, and sshd accepting. Write the
      readings, in seconds, on the part, or that it did not restart.
- [ ] **Step 3:** on the host, `systemctl show -p ExecStart
      weforge-guest-dataset-babbie` names part 1's script, and `zfs list -r
      rpool/vm/babbie` shows the dataset unchanged.
- [ ] **Step 4: close** this task with the commit, the deploy's time and the
      measured restart; close the part with its merge.

Verify: the host runs part 1's merge, the guest is up as `babbie`, and the
part holds the measured restart.

### Part 2: pentaxis93-nix-config, the host under its new name

Repository pentaxis93-nix-config, `rad:z4CJuBukmtGdmNLCdVSGj5dRAWn5s`,
public, default branch `main`, branch `factory-machine-2`. Not a rig: the
city's scope beneath the change's epic, `member:pentaxis93-nix-config`. A
hand's, charged by the Mayor after part 1's merge (it need not wait on Delivery
1-1). It renames the host in this repository and keeps the old module output
as an alias, so that weforge-infra, which imports `nixosModules.babbie`
today, keeps building until part 3 bumps its input. It changes no machine:
part 3's deploy carries it. Done when the patch is merged to main.

**Requirements**

1. The VM check names the machine `weforge` and holds the new aliases with
   forwarding off.
2. The host is `hosts/weforge`, the flake's output `nixosModules.weforge`,
   with `nixosModules.babbie` kept as the same value; the host name, the
   node's alias and the SSH aliases are the new ones; the README and agent
   guidance follow.

#### Task 2.1: the check under the new name

**Covers:** 1

**Files:**
- Rename: `checks/babbie.nix` to `checks/weforge.nix`
- Modify: `checks/weforge.nix`, `flake.nix` (the check's name), `tests/run`
  (`vm_checks=(weforge)`)

**Brief:**

The spec's rename table, its first row. The check's test name, node name and
assertions become `weforge`: `test "$(hostname)" = weforge`; `ssh -G weforge`
and `ssh -G weforge-seat` with the tailnet's name for the machine (the
tailnet's domain stays as the check states it today); `rad config get
node.alias` is `weforge`. Assert for both aliases `ssh -G <alias> | grep -qx
'forwardagent no'` and `grep -qx 'forwardx11 no'`, the sixth statement's
explicit setting. Assert `ssh -G babbie` no longer names the machine (its
host name is `babbie` itself, the default for an unknown alias). Assert
`nix eval .#nixosModules.babbie` and `.#nixosModules.weforge` both exist (in
a flake check, as `builtins.hasAttr` over `self.nixosModules`). The check's
other assertions are unchanged here; part 16 inverts them.

Verify: `tests/run --check weforge` fails on the host name before Task 2.2.

Commit: with Task 2.2's.

- [ ] **Step 1: rename and edit the check; register it under its new name.**
- [ ] **Step 2: run `tests/run --check weforge`**; expected: FAIL on the host
      name.

#### Task 2.2: the host, its outputs and its names

**Covers:** 2

**Files:**
- Rename: `hosts/babbie/` to `hosts/weforge/`
- Modify: `hosts/weforge/default.nix` (`networking.hostName = "weforge"`),
  `flake.nix` (`nixosModules.weforge`, `nixosModules.babbie =
  self.nixosModules.weforge` with a comment that it goes once weforge-infra
  imports the new name, `nixosConfigurations.weforge`, `toplevel`),
  `modules/radicle.nix` (`node.alias = "weforge"`), `modules/home.nix` (the
  aliases `weforge` and `weforge-seat` in place of `babbie` and
  `babbie-seat`, each with `ForwardAgent = "no"` and `ForwardX11 = "no"`;
  the comments that name the machine), `modules/gascity.nix`,
  `modules/beads.nix`, `modules/weforge-method.nix` (comments only, by
  Decision 6: `node_id` and the hub's first commit stay), `README.md`,
  `AGENTS.md`

**Brief:**

The spec's rename table, first row, and its "The order within it", item 2.
The alias `weforge` replaces the one of that name for a server that no longer
exists; there is none in this repository today, so nothing else goes. The
README's and AGENTS.md's current text say `weforge` for the machine; a
sentence where the earlier name is history (the host's evidence record's
title, the cutover) keeps it. `nixosConfigurations.weforge` is the fixture
configuration. `docs/evidence/` is not edited.

Verify: `tests/run --check weforge toplevel`, then `tests/run`.

Commit: subject `Name the factory's machine weforge, keeping the old module output for now`.

- [ ] **Step 1: make the renames and edits.**
- [ ] **Step 2: run `tests/run --check weforge toplevel`**; expected: pass.
- [ ] **Step 3: run `tests/run` whole**, commit Tasks 2.1 and 2.2 together,
      push the branch and open its patch.

Verify: the patch is merged to main and the merge recorded on the part.

### Gate 3-1: the tailnet's policy for a tagged guest (the operator, carried by the Mayor)

Before part 3 is slung. The spec's "The tailnet device", decisions 13 and 18,
and Decision 13. The Mayor carries to the operator, through the liaison, one
change to the tailnet's policy, which the operator makes in the console and
saves, and which Tailscale checks against its own tests on save:

- a temporary grant from this device alone (a `hosts` entry for its tailnet
  address, not `tag:guest`) to the two workstations' SSH, with a policy test
  that accepts it and denies this device everything else on the workstations;
- the operator's devices admitted to `tag:guest` on the seat's port and the
  node's port, with a policy test accepting both from each device;
- the existing tests that deny a guest the workstations' SSH kept, with this
  device excepted only by the temporary grant.

The operator saves it, and the save's acceptance of the tests is the proof.
The Mayor records on the part that the policy is saved with its tests,
without addresses. Nothing is tagged yet. If the tests fail on save, nothing
of part 3 is slung and the Mayor brings the failure back to the operator.

### Gate 3-2: file sharing with a tagged device (a hand)

Before part 3 is slung. The spec's "The tailnet device", its last paragraph.
A hand reads Tailscale's documentation of file sharing and of tagged devices
(and of any grant that opens file sharing to a tagged device) and records
what it says, with its address. Then a trial against a guest that is tagged
today, by today's means: the operator sends one small file from a device to
that guest (carried by the Mayor), and the hand, as `admin` there, runs
`tailscale file get` into a scratch directory and records whether it
arrived; then sends one back with `tailscale file cp` and the operator says
whether it arrived. The hand removes the files and records the outcome on the
part: file sharing serves a tagged guest, or it does not.

If it does not, Task 17.1 builds no tailnet half: the inbox and the outbox
stay as the two fixed places, and the operator's devices carry files to and
from them over their own logins (the spec's fallback). Either way part 3
goes on.

### Gate 3-3: the Mayor's readiness for the rename (the Mayor)

Before part 3 is slung, since publish merges it and from that merge every
deploy of `metal-1` makes the move. The Mayor slings part 3 when it is ready
to deploy it soon after the merge: no other change's deploy of `metal-1`
planned in between, part 2 merged, Delivery 1-1 closed, Gates 3-1 and 3-2
closed. It records that judgement on the part.

### Part 3: weforge-infra, the rename

Repository weforge-infra (as part 1). Built by the dispatched path, slung by
Gate 3-3. It bumps the `pentaxis93-nix-config` input to part 2's merge and
renames every current declaration of guest 40 to `weforge`, with
`formerName = "babbie"`, so that its deploy is the rename's window. Its
deploy restarts this machine and edge, and goes by today's route from a
workstation at the Mayor's moment (Delivery 3-2). Done when the rename is on
main, deployed, read back, and the device is tagged.

**Requirements**

1. The input names part 2's merge and the guest imports
   `nixosModules.weforge`.
2. The tenant, its guest directory, its encrypted files and their rules,
   its backup facts, the custodian's two secrets and the health checks are
   named `weforge`, with `formerName = "babbie"`, and the backup's folder kept.
3. The guest's tailnet client is declared to take the machine's host name.
4. The tests, fixtures, `ops` code, policy checks, the controller key's name
   among the operator keys and the current documents name `weforge`.

#### Task 3.1: the input and the module's name

**Covers:** 1

**Files:**
- Modify: `flake.nix`, `flake.lock` (the `pentaxis93-nix-config` input to
  part 2's merge), `os/guest/babbie/default.nix` (imports
  `nixosModules.weforge`)

**Brief:**

Bump the input with `nix flake lock --update-input pentaxis93-nix-config`
after setting its `rev` to part 2's merge commit, as weforge-method's
`docs/delivery.md` does for its own input. The guest imports the new output
name. Nothing else changes in this task, so its check isolates the input.

Verify: `tests/run --check guest-babbie guest-policy`.

Commit: subject `Take pentaxis93-nix-config's host under its new name`.

- [ ] **Step 1: bump and import.**
- [ ] **Step 2: run the checks.** The guest's host name is now `weforge` while
      its tenant is still `babbie`, so the policy check `hostName == tenant`
      is expected to fail here, and only it; any other failure is this
      task's to fix.
- [ ] **Step 3: commit nothing yet:** this task's change is committed with
      Task 3.2's, which makes the tenant `weforge`, so that main never holds
      a failing check.

#### Task 3.2: the tenant and its state's names

**Covers:** 2

**Files:**
- Rename: `os/guest/babbie/` to `os/guest/weforge/`, with its encrypted files
- Modify: `os/host/metal-1/tenants.nix`, `os/host/metal-1/default.nix`
  (`weforge.guests.weforge` with `formerName = "babbie"`), `machines.toml`
  (`[tenants.weforge]`, with the backup folder kept by Decision 5),
  `.sops.yaml` (regenerated, never by hand), the custodian's secrets, the
  readers of the backup folder in `ops/src/cmd/vm_create.rs`,
  `ops/src/cmd/vm_destroy.rs`, `ops/src/cmd/backup_recover.rs`,
  `ops/src/bin/custodian.rs`, and the custodian's guest definition
- Test: `os/lib/tenants-test.nix` (the MAC and link-local values for
  `weforge`), the `ops` crate's tests for the backup folder fact

**Brief:**

The spec's rename table, second row, and Decisions 5 and 7. The encrypted
files move with `git mv`; their keys inside (the tenant's two pings, the
custodian's two secrets named for the tenant) are renamed by `bin/ops
secrets reconcile weforge` and `bin/ops secrets reconcile custodian`, by
today's route from this machine, which regenerates `.sops.yaml`, makes the
new health checks by name and writes their ping addresses, and removes the
keys no longer declared. The custodian's passphrase and prune key for this
tenant keep their values under the new names: the builder copies each value
across inside the encrypted file with `sops` (decrypting only into memory,
never to a file or a log), since a newly minted passphrase would not open the
existing Borg repository. A test in the `ops` crate: the backup folder of a
tenant is its fact when given and its name otherwise
(`backup_folder_defaults_to_the_name`, `backup_folder_follows_the_fact`),
seen failing first. The custodian's prune and `backup prove` read archives
under both host-name prefixes for this tenant; a test for each, on plain
data, with the prefixes `babbie-` and `weforge-`.

Verify: `tests/run --check ops guest-policy fixture-policy metal-1-policy
custodian`, then `tests/run --quick`.

Commit: subject `Rename guest 40 to weforge, keeping its backup's place`.

- [ ] **Step 1: write the `ops` tests**; expected: FAIL.
- [ ] **Step 2: rename, edit and reconcile.**
- [ ] **Step 3: run the checks**; expected: pass.
- [ ] **Step 4: commit.**

#### Task 3.3: the tailnet client's host name

**Covers:** 3

**Files:**
- Modify: `os/mixin/tailnet-guest.nix`, `os/guest/weforge/default.nix`,
  `os/checks.nix`

**Brief:**

The spec's rename table, the tailnet's row. Guest 40 is enrolled by hand and
declares no host name today (`weforge.tailnet.enroll = false`). Declare for
it that the client takes the machine's host name (the client's own `--hostname`
setting from `networking.hostName`, applied by a unit as root at boot with
`tailscale set`, which needs no enrollment), so that the device's name follows
the declaration. Enrollment stays false: the tag is the operator's act
(Delivery 3-4). Replace the policy check that the guest does not enroll with
one that it does not enroll and that its declared tailnet host name is its
host name.

Verify: `tests/run --check guest-policy guest-weforge`.

Commit: subject `Declare the tailnet name of the factory's machine`.

- [ ] **Step 1: change the policy check**; expected: FAIL.
- [ ] **Step 2: declare the host name.**
- [ ] **Step 3: run the checks and commit.**

#### Task 3.4: the tests, the code and the current documents

**Covers:** 4

**Files:**
- Rename: `tests/nixos/guest-babbie.nix` to `tests/nixos/guest-weforge.nix`,
  `tests/nixos/fixtures/babbie-secrets.yaml` to `weforge-secrets.yaml`
- Modify: `flake.nix` (the check `guest-weforge`), `tests/nixos/fixtures/README.md`,
  `tests/fixture-host.nix`, `tests/nixos/tenants.nix`,
  `tests/deploy-launcher.sh`, `ops/src/deploy_guard.rs` (tests' names),
  `ops/tests/support/deploy-dry-activate.txt`, `ops/src/cmd/vm_create.rs`
  (the gates on the machine's name), `ops/src/compute/*.rs` and
  `ops/src/cmd/compute_prove.rs` (fixtures), `os/checks.nix` (the guest's
  checks), `keys/operators.json` (the controller key's name, `weforge-orca`),
  the comments in `os/guest/gazette/default.nix`, `os/mixin/backup.nix`,
  `os/mixin/tailnet-guest.nix`, and `AGENTS.md`, `README.md`,
  `docs/operations.md`, `docs/recovery.md`, `docs/prerequisites.md`,
  `docs/bootstrap.md`

**Brief:**

The spec's rename table, second row, and "Texts on branches not yet merged".
Every current file's `babbie` becomes `weforge` where it names the machine;
the old server's aliases (`babbie-old`, `babbie-host`) stay, since that
machine is not renamed; the seed's allowed signers keep their label
(Decision 6); `docs/superpowers/` and `docs/evidence/` are not edited. The
`ops` code's gates on the machine's name now test `weforge`. Where the
prerequisites guide says the guest enrolls as the operator's own device, it
says it is enrolled by hand and tagged as a guest, with the temporary grant
from it to the workstations' SSH until the machine's key comes off them.
`grep -rni babbie` over the current files then finds only the earlier name's
declared uses: `formerName`, the backup folder fact, the two prefixes, the
old server's aliases and the allowed signers' label.

Verify: `tests/run --quick`, then `tests/run --check guest-weforge`.

Commit: subject `Name the factory's machine weforge in the checks, code and documents`.

- [ ] **Step 1: rename and edit.**
- [ ] **Step 2: run the checks**; expected: pass.
- [ ] **Step 3: the grep**, recording its remaining lines in the commit
      message's body by file, then commit.

### Delivery 3-1: the window's two conditions and its announcement (the Mayor)

After part 3's merge, at once, since from it any deploy of `metal-1` makes
the move. The two conditions the spec gives (the spec's "Who runs it"):

- [ ] **Step 1: the backup.** In a checkout of weforge-infra at the commit
      before part 3's merge, where the tenant is still `babbie`, `bin/ops
      backup prove babbie` by today's route passes; record the newest
      archive's time on the part.
- [ ] **Step 2: the tailnet.** `tailscale status` on this machine lists no
      device named `weforge`; a device of that name would make the client
      take a numbered name. If one is listed, the Mayor carries its removal
      to the operator and the window waits.
- [ ] **Step 3: the announcement.** The Mayor mails the city's sessions and
      the liaison: the window's start, how long it expects (the measured
      restart from Delivery 1-1 with its margin), and how the city is seen
      back (the city's supervisor active and the Mayor's mail after it).

Verify: the part records the archive's time, the empty name, and the mail's
time.

### Delivery 3-2: the window (deploy)

Labelled `deploy`. **Restarts this machine: yes**, and edge, whose
configuration changes with the policy's hash; by today's route, from Oreb or
Mani, at the moment the Mayor picks (decision 12).

- [ ] **Step 1:** the Mayor's handoff taken. By the operator's hand, on
      the workstation, in weforge-infra's checkout at part 3's merge,
      `bin/deploy --skip-checks .#metal-1`, detached, until `Deployment confirmed.` with no rollback
      line. A rollback is the move back: read `zfs list -r rpool/vm` on the
      host, confirm `rpool/vm/babbie` is back with the mark cleared and the
      guest up, and mail the Mayor; do not retry.
- [ ] **Step 2: the measured restart,** as in Delivery 1-1, written on the
      part.
- [ ] **Step 3:** on the host, `rpool/vm/weforge` with its places and the
      mark naming `babbie`, the snapshot `rpool/vm/babbie@before-rename`,
      `microvm@weforge` active, `/var/lib/microvms/weforge` present.

Verify: the guest answers as `weforge` and the city's supervisor is active.

### Delivery 3-3: read back at once (a hand)

- [ ] **Step 1:** `hostname` is `weforge`; `rad self` shows the unchanged DID
      and `rad config get node.alias` is `weforge`; the node's advertised
      address follows the declaration.
- [ ] **Step 2:** each planning scope's hub address on this machine
      (`.beads/config.yaml`'s sync remote, a local path today) still
      resolves, and a `bd sync` of the city's scope passes.
- [ ] **Step 3:** `tailscale status --self` names the device `weforge`; if
      not, the Mayor carries setting the name to the operator with Delivery
      3-4.
- [ ] **Step 4:** the city's supervisor active, the Mayor back, and the
      health checks `weforge-healthy` and `weforge-backed-up` receiving pings
      (read with the read-only Healthchecks key as the guest's checks do).

Verify: the part records each reading.

### Delivery 3-4: the tag (the operator, carried by the Mayor)

At the rename (decision 13). The operator tags the device `tag:guest` in the
tailnet's console, sees from a device that the policy admits it to the seat
(`ssh` to the machine's tailnet name) and to the node's port, and sets the
device's name to `weforge` if it does not follow the declaration. Then a hand
on this machine runs `ssh -o BatchMode=yes -o IdentitiesOnly=yes -i
~/.ssh/id_ed25519 pentaxis93@<each device's tailnet name> true`, which the
temporary grant admits to the device's SSH: a device the key is off refuses it
with `Permission denied (publickey)`, not a timeout. The hand records both
outcomes. The part closes with this task, its merge in the reason.

Verify: the operator's word, carried by the Mayor, and the two outcomes on the
part.

### Part 4: pentaxis93-dotfiles, the operator's devices follow the name

Repository pentaxis93-dotfiles, `rad:z22zEcMkDezFezCdr3wvNvA2KZZ92`, default
branch `main`, branch `factory-machine-4`. Not a rig: the city's scope,
`member:pentaxis93-dotfiles`. A hand's, charged after Delivery 3-3. It gives
the devices the machine's new aliases with forwarding off, its node's new
address and the hub's address, with a check that holds the forwarding
setting. Done when the patch is merged and the operator has applied it on
both devices.

**Requirements**

1. The tests hold the aliases `weforge` and `weforge-seat` with agent and
   display forwarding off, and the node's address under the new name.
2. The SSH configuration, the Radicle configuration and the README name the
   machine `weforge`.
3. The operator applies the change on both devices and sets the hubs'
   addresses there.

#### Task 4.1: the tests

**Covers:** 1

**Files:**
- Modify: `tests/test_surface.zsh`, `tests/test_render_profiles.zsh`

**Brief:**

The spec's sixth statement and its rename table's peers row. In the surface
test, replace the assertions on `Host babbie` with: `Host weforge` and `Host
weforge-seat` exist, each with `HostName` the machine's tailnet name, `User
pentaxis93`, `ForwardAgent no` and `ForwardX11 no`; `weforge-seat` has
`RequestTTY yes` and `RemoteCommand tmux new-session -A -s main`; no `Host
babbie` block. `babbie-old babbie-host` stays (the old server). The
surface test forbids a path segment `/weforge` under the home; an SSH
alias is not a path, and the assertion stays. In the render test, `ssh -G
weforge` and `ssh -G weforge-seat` print `forwardagent no` and `forwardx11
no` for both profiles, and the Radicle connect entry for this machine's node
names its tailnet name `weforge`.

Verify: `zsh tests/test_surface.zsh` and `zsh tests/test_render_profiles.zsh`
fail on the new assertions.

Commit: with Task 4.2's.

- [ ] **Step 1: write the assertions**; expected: FAIL.

#### Task 4.2: the configuration

**Covers:** 2

**Files:**
- Modify: `home/private_dot_ssh/private_config`,
  `home/private_dot_radicle/config.json.tmpl`, `README.md`

**Brief:**

The two Host blocks as Task 4.1 asserts, replacing `Host babbie`, with a
comment that forwarding is off because what reaches the machine's account,
its sessions hold (the spec's sixth statement). The Radicle template's two
connect entries name `weforge`. The README's current text names the
machine `weforge`; its hub line names the hub on the machine at its current
path (`~/.local/share/weforge/beads/hub.git` under the account's home, by
the machine's tailnet name), and its line on a `weforge` alias for the
server that was reinstalled goes, since that alias is gone. The CHANGELOG
gains an entry.

Verify: every test in the README's "Verify".

Commit: subject `Follow the factory's machine to its new name, with forwarding off`.

- [ ] **Step 1: edit.**
- [ ] **Step 2: run every test**; expected: pass.
- [ ] **Step 3: commit, push and open the patch.**

#### Task 4.3: applied on the devices (the operator, carried by the Mayor)

After the merge, by the operator's hand:
`chezmoi apply` runs on Oreb and on Mani, and each planning scope's hub
address there is set to the machine's new name
(each checkout's `.beads/config.yaml` sync remote, as the dotfiles' README
says). Until then their old aliases do not resolve, and the tailnet name is
what they type (the spec's "The order within it", item 6). The Mayor records
the operator's word on the part and closes it with the merge.

Verify: the operator's word on the part.

### Part 5: weforge-method, current texts name the machine weforge

Repository weforge-method, `rad:z2LuffJQq988nTwt4xePkdaD8kpYE`, public,
default branch `main`, rig `weforge-method` (prefix `wm`). Built by the
dispatched path after Delivery 3-3; `nix flake check` at publish's preflight.
A small change of its own (the spec's rename table, last row). It changes
nothing under `PROGRAM_PATHS` (Decision 16), so the pin moves at its merge
with no delivery of programs. Done when it is merged.

**Requirements**

1. The pack's current texts outside its programs name the machine
   `weforge`, and the delivery guide names the check `guest-weforge`.

#### Task 5.1: the pack's current texts

**Covers:** 1

**Files:**
- Modify: `README.md`, `AGENTS.md`, `docs/delivery.md`, `docs/roadmap.md`,
  `orders/pin.toml`, `doctor/pin-level/help.md`, and the comments in
  `tests/wake.rs`, `tests/notebook.rs` and `tests/capacity_table.rs` that
  name the machine

**Brief:**

Each current mention of Babbie that names the machine becomes `weforge`
(the city's machine); `docs/delivery.md`'s `tests/run --check guest-babbie`
becomes `--check guest-weforge`. Its route for a deploy that restarts the
machine stays as it is: part 22 rewrites it to the door's line. Nothing
under `src/`, `Cargo.*`, `flake.*`, `nix/` or `rust-toolchain.toml`
changes: the messages in `src/pin.rs`, `src/wake.rs` and
`src/channel/message.rs` wait for the pack's next change of programs
(Decision 16). The tests that forbid machine names in the Mayor's
fragment, the liaison's prompt and the charge's record are unchanged.
`skills/PROVENANCE.md` names a repository, not the machine, and stays.
History under `docs/superpowers/` and `docs/evidence/` is not edited.

Verify: `nix flake check` (detached, read from the log's end).

Commit: subject `Name the city's machine weforge in the pack's current texts`.

- [ ] **Step 1: edit; run `cargo test`** for any message a test reads.
- [ ] **Step 2: run the flake check and commit.**

### Part 6: weforge-commons, current texts name the machine weforge

Repository weforge-commons, `rad:z4AwmzGV2fgzyck7sCvy8cwNqeJpY`, public,
default branch `main`, rig `weforge-commons` (prefix `wc`). Built by the
dispatched path after Delivery 3-3; `cargo test` at publish's preflight. Done
when it is merged.

**Requirements**

1. CONTRIBUTING and AGENTS.md name the machine `weforge`.

#### Task 6.1: CONTRIBUTING and AGENTS.md

**Covers:** 1

**Files:**
- Modify: `CONTRIBUTING.md`, `AGENTS.md`

**Brief:**

The city runs on `weforge`; the planning store's history is published from
the machine's node, named by its unchanged DID, in that node's namespace (the
branch `gascity-pilot` is in that namespace); the hubs are on the machine.
`.gitignore`'s entry names a path, and the builder keeps it unless it names
the machine in use. ADR bodies are not edited.

Verify: `cargo test`.

Commit: subject `Name the city's machine weforge in CONTRIBUTING and AGENTS`.

- [ ] **Step 1: edit, run `cargo test`, commit.**

### Part 7: weforge, the command's current texts

Repository weforge (the `weforge` command), `rad:zyT4ocmuv2yx1aT2B9CQVwtVoFzr`,
public, default branch `main`, branch `factory-machine-7`. Not a rig: the
city's scope, `member:weforge-command` (Decision 2). A hand's, charged after
Delivery 3-3. Done when the patch is merged.

**Requirements**

1. `docs/release.md` names this machine's node by its new alias, and says
   once that its key's label in the allowed signers is the earlier name.

#### Task 7.1: the release guide

**Covers:** 1

**Files:**
- Modify: `docs/release.md`

**Brief:**

Its lines naming the build host's delegate key, the delegates who sign and a
record's creator name the node `weforge`; the allowed signers' label stays
`babbie` (Decision 6), so the guide says once that the label is the node's
earlier name. `ssh babbie-host` names the old server and stays.
`release/install.sh` and `xtask/src/check_versions.rs` are not changed.

Verify: the repository's `Checks:` line.

Commit: subject `Name the delegate's node weforge in the release guide`.

- [ ] **Step 1: edit, run the checks, commit, push and open the patch.**

### Part 8: the city, current texts name the machine weforge

Repository weforge, the city at `~/cities/weforge`,
`rad:zBHqhkM1cFioJbwsVithywp6wLVx`, default branch `main`, branch
`factory-machine-8`. The city's scope, `member:weforge`. A hand's, charged
after Delivery 3-3. Its route for a deploy that restarts the machine stays as
it is here; part 24 rewrites it. Done when the patch is merged and the pin's
next move carries it.

**Requirements**

1. The city's current texts name the machine `weforge`.

#### Task 8.1: the city's texts

**Covers:** 1

**Files:**
- Modify: `city.toml` (its header comment), `agents/mayor/prompt.template.md`,
  `AGENTS.md`, `README.md`

**Brief:**

Each current mention of Babbie becomes `weforge`. If factory-definition's
part 4 has moved the Mayor's prompt into the pack by then, the prompt's line
is edited where it lives, in weforge-method, as a task added to that part's
build, and this task edits the city's other files.

Verify: `gc lint .`.

Commit: subject `Name the city's machine weforge`.

- [ ] **Step 1: edit, run `gc lint .`, commit, push and open the patch.**

### Part 9: pentaxis93-nix-config, the old module output removed

Repository pentaxis93-nix-config (as part 2), branch `factory-machine-9`. The
city's scope, `member:pentaxis93-nix-config`. A hand's, after part 3's merge
(weforge-infra then imports `nixosModules.weforge`). Done when the patch is
merged.

**Requirements**

1. The flake has no `nixosModules.babbie`, and its check says so.

#### Task 9.1: the alias goes

**Covers:** 1

**Files:**
- Modify: `flake.nix`, `checks/weforge.nix`, `README.md`

**Brief:**

Remove `nixosModules.babbie` and its comment; the check's assertion that both
outputs exist becomes one that `babbie` does not. The README's consumption
section names `nixosModules.weforge` alone.

Verify: `tests/run`.

Commit: subject `Drop the module output under the machine's earlier name`.

- [ ] **Step 1: change the check**; expected: FAIL.
- [ ] **Step 2: remove the output; run `tests/run`; commit, push, open the patch.**

### Part 10: weforge-infra, the earlier name removed

Repository weforge-infra (as part 1). Built by the dispatched path after
Delivery 3-4, once the rename is proven (the spec's "How the state moves",
its last bullet). It changes the dataset preparation's declaration, so its
effect reaches the host with the next deploy of `metal-1`, part 11's, and
needs no deploy of its own. Done when merged, the obsolete health checks
removed, and the rename's mark cleared after part 11's deploy.

**Requirements**

1. Guest 40 declares no `formerName`; the move's machinery stays.

#### Task 10.1: `formerName` removed

**Covers:** 1

**Files:**
- Modify: `os/host/metal-1/default.nix`, `os/checks.nix`

**Brief:**

Remove `formerName = "babbie"`. Add a policy check that no guest of
`metal-1` declares a `formerName` that is itself declared as a guest, so a
rename cannot shadow a live guest. The backup folder fact and the two
prefixes stay (Decision 5).

Verify: `tests/run --check metal-1-policy guest-rename`, then `tests/run --quick`.

Commit: subject `Drop the factory's machine's earlier name from the declaration`.

- [ ] **Step 1: write the policy check; remove the declaration; run; commit.**

### Delivery 10-1: the obsolete health checks removed (the operator, carried by the Mayor)

After the merge. The operator removes `babbie-healthy` and `babbie-backed-up`
in the checks' console (Decision 7), since `secrets reconcile` removes a
secret but not a check. The Mayor records the word.

Verify: the operator's word on the part.

### Delivery 10-2: the rename's mark cleared (a hand, as `admin`)

After part 11's deploy of `metal-1` (Delivery 11-2), which carries this
part's declaration. By today's route, as `admin` on `metal-1`, `zfs inherit`
the mark's property on `rpool/vm/weforge`, so that no later declaration
reads the dataset as renamed; the snapshot `rpool/vm/babbie@before-rename`
stays until the proof run is recorded. The part closes with this task, its
merge in the reason.

Verify: the operator's word on the part.

---

## Spec part 2: the two build keys

### Gate 11-1: a whole check run through an untrusted connection (a hand)

Before part 11 is slung. The spec's "Checks, on `metal-1`", its second
paragraph, and Decision 8. Read-only toward `metal-1`, beyond the builds every
check run already makes there.

- [ ] **Step 1: the store.** In a scratch worktree of weforge-infra under
      `/var/mnt/scratch/factory-machine/gate-11-1/`, never committed, edit
      `bootstrap/builder` so that the store URL it builds gains
      `remote-program=nix-daemon --force-untrusted` among its parameters
      (URL-encoded). `nix store info --store <that URL>` prints `Trusted:
      0`; if it prints 1, the flag was not honoured: record it and go to
      Step 4.
- [ ] **Step 2: weforge-infra's whole run** through that store: the scratch
      worktree's `tests/run` with no arguments, detached, logged under
      `/var/mnt/scratch/factory-machine/gate-11-1-infra.log`.
- [ ] **Step 3: this repository's whole run**: `NIX_CHECK_STORE=<that URL>
      tests/run`, logged likewise; and one build through this machine's own
      daemon with `--builders` naming the same URL, to read statement 2's
      third path.
- [ ] **Step 4: the reading.** Each run passes, or fails at a named step. For
      a failure, read Nix's warning `ignoring the client-specified setting`
      and the error, name the setting an untrusted client cannot pass, and
      record it. Record on the part: which route the build takes, (a)
      untrusted as it is, (b) untrusted with named settings set on `metal-1`'s
      daemon, which Task 11.1 then declares and Step 2 is run again with them
      passed by `--option` as a trusted client would to show they suffice, or
      (c) the local daemon, with this machine's store headroom (`df` of the
      store volume, its collector's threshold) and the number of check runs
      that may run at once so that the store cannot fill before a
      collection; and whether this machine's own daemon builds through the
      untrusted connection.

Verify: the part records the route and its readings.

### Part 11: weforge-infra, the check account and this guest's pool account

Repository weforge-infra (as part 1). Built by the dispatched path after Gate
11-1. It gives `metal-1` an account for check builds that is not trusted, and
`compute-1` a client account for this guest, each opened by a key of this
guest's own; switches this guest's runners to them; and, if Gate 11-1 says
builds pass, points this machine's own daemon's builder connection at the
check account. Its deploys: `compute-1` first, from this machine; then
`metal-1`, which restarts this machine, from a workstation. Done when merged,
deployed, and a check run and a cargo run go through the new keys.

**Requirements**

1. `metal-1` has a check account that is in no privileged group, not a
   trusted Nix user, and admits only this guest's check key, from this
   guest's addresses, restricted, with `nix-daemon --stdio` forced; and
   whatever settings Gate 11-1 named.
2. This guest holds a check key and a pool key as secrets readable by the
   factory's account, with their public halves committed.
3. `compute-1` has a client account for this guest admitting only its pool
   key, under the pool's own rules.
4. This guest's compute client uses its own account and key.
5. This guest's check runners use the check account (or, by Gate 11-1's
   route (c), the local daemon under its limit).
6. This machine's daemon's builder connection uses the check account where
   Gate 11-1 showed builds pass; otherwise statement 2 stands as written.
7. The operations guide says which key opens what.

#### Task 11.1: the check account on `metal-1`

**Covers:** 1

**Files:**
- Modify: `os/hypervisor/guests.nix` or a new `os/host/metal-1/checks-account.nix`
  (the builder's choice), `os/checks.nix`
- Test: `os/checks.nix` (`metal-1-policy`)

**Brief:**

The spec's "Checks, on `metal-1`", first paragraph, and its three policy
checks' first two. A system account (the builder names it; this plan calls it
the check account) with no shell of its own beyond what the forced command
needs, in no group but its own, not in `trusted-users` or `allowed-users`
beyond the default, whose key lines are all forced and restricted from this
guest: `restrict,from="<this guest's granted addresses>",command="nix-daemon
--stdio" <the check key>`, from the public half Task 11.2 commits, and, where
Task 11.6 applies, the same line for root's builder key. Gate 11-1's named
settings, if any, set in `metal-1`'s `nix.settings`. Policy checks, seen
failing first: `check-account-forced-keys` (its keys are exactly those
lines, each with that `from=` and that command),
`check-account-untrusted` (not in `trusted-users`, no privileged group).

Verify: `tests/run --check metal-1-policy`.

Commit: with Task 11.2's, since the key line needs the public half.

- [ ] **Step 1: write the policy checks**; expected: FAIL.
- [ ] **Step 2: declare the account.**

#### Task 11.2: this guest's two keys

**Covers:** 2

**Files:**
- Modify: `os/guest/weforge/default.nix` (two secrets), the guest's encrypted
  file (by reconcile), `os/guest/weforge/check_ssh_key.pub` and
  `os/host/compute-1/clients/weforge.pub` (new)

**Brief:**

The spec's "The two build keys", first paragraph. Declare the check key and
the pool key as SSH-key secrets of this guest, placed readable by the
factory's account (owner the account, mode 0400), minted as other guests'
pool keys are: `bin/ops secrets reconcile weforge` by today's route, then
`bin/ops secrets public-key weforge <name>` into each public file. Policy
checks: each secret's owner and mode.

Verify: `tests/run --check guest-policy metal-1-policy`.

Commit: subject `Give the factory's machine a check account on metal-1 and its own build keys`
(Tasks 11.1 and 11.2).

- [ ] **Step 1: declare, reconcile, write the public halves.**
- [ ] **Step 2: run the checks**; expected: pass; commit.

#### Task 11.3: this guest's client account on `compute-1`

**Covers:** 3

**Files:**
- Modify: `os/host/compute-1/default.nix`, `tests/compute-policy.nix`

**Brief:**

The spec's "Cargo, on the compute pool". A client named for this guest,
`weforge`, with its key from `clients/weforge.pub`, as the `gazette` client
is declared; the pool's rules hold for it as for any client. The policy
check: this guest's pool account admits only its pool key
(`weforge-client-one-key`), seen failing first.

Verify: `tests/run --check compute-policy compute-1`.

Commit: subject `Give the factory's machine its own client of the compute pool`.

- [ ] **Step 1: the policy check**; expected: FAIL.
- [ ] **Step 2: declare; run; commit.**

#### Task 11.4: this guest's compute client

**Covers:** 4

**Files:**
- Modify: `os/guest/weforge/default.nix`, `os/checks.nix`

**Brief:**

The guest's compute client uses account `weforge` and the pool key's placed
path, in place of the `operator` account and the controller key in the
account's home. The policy check that asserted the old pair asserts the new.

Verify: `tests/run --check guest-policy guest-weforge`.

Commit: subject `Run the factory's cargo through its own pool account`.

- [ ] **Step 1: change the check**; expected: FAIL.
- [ ] **Step 2: change the client; run; commit.**

#### Task 11.5: this guest's check runners

**Covers:** 5

**Files:**
- Modify: `bootstrap/builder`, `tests/run`, `os/guest/weforge/default.nix`
  (route (c) only)
- Test: `tests/test-runner.nix` (or the check that covers `tests/run`'s store
  selection)

**Brief:**

By Gate 11-1's route. Routes (a) and (b): on a guest whose check key is
placed (its placed path exists and is readable), `bootstrap/builder`'s store
is the check account at `metal-1` with that key; otherwise as today. So the
change can merge before its deploy, and a workstation goes on as it does. A
test of the selection, seen failing first, with the key's path stubbed.
Route (c): the runners on this guest build through the local daemon, and a
lock limits concurrent check runs to the number Gate 11-1 recorded, with the
store's headroom stated in the operations guide. Record in the commit's body
which route this is.

Verify: `tests/run --check test-runner` (or the covering check), then
`tests/run --quick`.

Commit: subject `Build checks on this guest through its check account`
(routes a and b) or `Build checks on this guest through its own daemon, limited` (route c).

- [ ] **Step 1: the selection's test**; expected: FAIL.
- [ ] **Step 2: the selection; run; commit.**

#### Task 11.6: this machine's daemon's builder connection

**Covers:** 6

**Files:**
- Modify: `os/guest/weforge/default.nix` (`pentaxis93.builder.sshUser`),
  `os/hypervisor/guests.nix` (the builder key's admission), `os/checks.nix`

**Brief:**

The spec's statement 2, its third path. If Gate 11-1 recorded that this
machine's own daemon builds through the untrusted connection: its builder
connection uses the check account, and `metal-1` admits the guest's root-held
builder key to the check account (as a second forced line) and no longer to
`admin`; the policy check that builders equal this guest with an `admin`
forced command becomes one for the check account. If not: nothing changes
here, and this task records in the operations guide that the path is as
statement 2 names it. Either way the policy checks pass.

Verify: `tests/run --check metal-1-policy guest-policy guest-weforge`.

Commit: subject `Send the factory's machine's own builds through the check account`,
or none if nothing changes.

- [ ] **Step 1: by Gate 11-1's record, change the check and the declaration, or record the path.**
- [ ] **Step 2: run the checks; commit.**

#### Task 11.7: the operations guide

**Covers:** 7

**Files:**
- Modify: `docs/operations.md`

**Brief:**

A passage on what each of this guest's keys opens: the check key, one
untrusted `nix-daemon` on `metal-1`; the pool key, this guest's own client
of the pool; the builder key, root's, as Task 11.6 left it; and that the
workstations go on as they do. The route Gate 11-1 recorded, and for route
(c) the headroom and limit.

Verify: `tests/run --quick`.

Commit: subject `Say what the factory's machine's build keys open`.

- [ ] **Step 1: write, run, commit.**

### Delivery 11-1: the deploy of `compute-1` (deploy)

Labelled `deploy`. **Restarts this machine: no.** By today's route from this
machine: `bin/deploy --skip-checks .#compute-1` at part 11's merge, detached,
until `Deployment confirmed.` with no rollback line.

Verify: on `compute-1`, the client `weforge` exists (`getent passwd weforge`
as `admin`).

### Delivery 11-2: the deploy of `metal-1` (deploy)

Labelled `deploy`. **Restarts this machine: yes** (its secrets and compute
client change); by today's route from Oreb or Mani, at the Mayor's seam, as
Delivery 1-1.

Verify: `Deployment confirmed.`; the two keys placed on this machine with
their owner and mode; the measured restart recorded on the part, as in
Delivery 1-1's Step 2.

### Delivery 11-3: the new routes in use (a hand)

- [ ] **Step 1:** in a fresh clone of weforge-method under
      `/var/mnt/scratch/factory-machine/cargo-probe`, `cargo build --locked`
      passes through the pool as account `weforge`.
- [ ] **Step 2:** `tests/run --quick` of this repository and of weforge-infra
      pass on this machine by the route Gate 11-1 recorded.
- [ ] **Step 3:** from this machine, an `ssh` with the check key asking for a
      shell, and one asking for another command, are refused; with the pool
      key, a command other than `run` or `mirror` is refused.
- [ ] **Step 4:** record each on the part and close it with the merge.

Verify: the part's four readings.

---

## Spec part 3: the door

### Gate 12-1: a pool run reaches the seed's public address (a hand)

Before part 12 is slung. The spec's "The operator's host work", its last
paragraph. The step itself: in a clone of the `weforge` command's
repository under `/var/mnt/scratch/factory-machine/seed-probe`, at the
seed's pinned tag with the tags fetched from the seed, `cargo xtask
check-seed --expect <the pinned tag>`, whose cargo is the pool's client, as
the operations guide's "Deploy the seed" step 2 runs it. Record the outcome
on the part. If it fails for want of the seed's address from the pool,
Task 12.2 declares the seed's check without its second step, the step is
named beside the claim as a dependence in the proof record (Task 26.1), and
the hand files a follow-up in weforge-infra's scope, `gc --city
~/cities/weforge bd --rig weforge-infra create "The seed check's second step
cannot run through the pool" --deps discovered-from:<this task> -p 3`.

Verify: the part records the outcome, and the follow-up where one is filed.

### Gate 12-2: a device's tag reaches this machine's storage (a hand, with the operator)

Before part 12 is slung: Decision 18 rests on it, and this machine's storage
of weforge-infra holds only its own node's namespace today. The operator, on
Oreb, tags a commit of weforge-infra's main `door/test-<date>`, signed in
Decision 18's form, and pushes only that tag (`git push rad
refs/tags/door/test-<date>`). A hand on this machine shows the tag under
that device's namespace in this node's storage (`git for-each-ref
refs/namespaces/<the device's node DID>/refs/tags/door/` in the storage),
and in what `git-upload-pack` advertises for that storage, and verifies its
signature with the device's key. Then the operator deletes the tag on
Oreb and pushes the deletion. Record the outcome on the part. If the tag
does not arrive, part 12 is not slung: the hand mails the Mayor, which
brings it back, since Decision 18's form needs another carrier.

Verify: the tag's arrival and its verification on the part.

### Part 12: weforge-infra, the door and the restart deploy

Repository weforge-infra (as part 1). Built by the dispatched path after
Gate 12-1 and part 11's close. It is the spec's "The door" and "The restart
deploy", whole: the controller's account on this guest, the door with its
verbs, its read and its named acts, the check on named acts, the callers
asking it once the old route ends (Decision 9), the restart deploy with its
unit, its VM test and its window, root's jobs over the account's paths, and
the documents. Its deploy restarts this machine, by today's route; its
deliveries make the new controller key and token. Done when merged, deployed,
the new key made inside the controller's account, the new token placed, and
the list of secrets in history before the operator.

**Requirements**

1. The door reads a request as a verb and a target from a fixed list, and an
   optional commit, refusing everything else in weforge-infra's form.
2. Named acts are declared in one of three forms, the four first acts among
   them, and a check refuses any other form and any person's verb.
3. Each run holds one lock, brings a clean clone to canonical main as this
   machine's node holds it, fetched over SSH into the factory's account for
   one forced upload, runs only that commit's programs, refuses another
   commit, writes the request, commit and outcome to the journal, keeps the
   commit in the controller's storage, and streams the output.
4. `read` returns a declared unit's status and bounded journal, or a
   machine's failed units and health result, and `read`, `version` and
   `secrets public-key` do not wait on the lock.
5. The controller's account exists on this guest, reached by the door key
   alone, with its key, token and clone; the factory's account admits the
   door's fetch key for one forced command; the backup takes the
   controller's home; a VM test proves the door.
6. `secrets reconcile` returns its commit as a patch on the door's output.
7. `bin/deploy` and `bin/ops` on this guest ask the door once the door's key
   is placed and the factory's home holds no controller key.
8. A VM test proves the restart deploy's confirmation and rollback with the
   connection cut in the middle of the switch.

   **2026-12-20 amendment (change-path).** Part 12 inherits
   `tests/nixos/restart-deploy.nix` from change-path Part 1 and extends it to
   the door in Task 12.8.
9. The restart deploy: the guard, the marker, the window from the measured
   restart, the boot unit that confirms after a fresh health check of the
   current boot over a settle period, and the rollback's record.

   **2026-12-20 amendment (change-path).** Part 12 inherits the engine in
   `ops/src/restart_deploy/` and `ops/src/bin/restart-deploy.rs`, the unit in
   `os/mixin/restart-deploy.nix`, and the window rule with one period of the
   health check's timer added. The unit waits for the current boot's health
   check timer to produce a passing run. Task 12.9 integrates them with the
   door.
10. No root job carries another account's file to where the factory's
    account can read it, and none opens or removes a path inside the
    account's directories as root.
11. The operations and recovery guides say how the door is asked, that a
    secret takes two merges, and that a restore removes the old credential
    files.
12. The door refuses a commit in which a signed path changed since the last
    commit it ran, and its first commit, without a signature from one of the
    operator's devices, verified against the devices named at the last
    commit it ran.
13. Each request carries the calling session's label, held to a strict
    pattern, written to the journal and never part of a command.
14. `controller next-key` makes, promotes and retires the controller's
    next key in its account; while a key is replaced the door offers both
    and the pool and check accounts admit two; and the operations guide
    states each covered credential's rotation.

#### Task 12.1: the request

**Covers:** 1

**Files:**
- Create: `ops/src/door/request.rs`, `ops/src/door/mod.rs`
- Modify: `ops/src/lib.rs`
- Test: `ops/src/door/request.rs` (`mod tests`)

**Brief:**

The spec's "A request" and its verb table, and its "Failures". The door reads
`SSH_ORIGINAL_COMMAND` (and nothing else from the caller but, for the seed's
publish, its input, Task 12.2) as words: a verb, a target and optionally
`--commit <40 hex>`. A pure function `parse(words, declared) -> Result<Request,
Refusal>` over plain data, where `declared` lists the declared machines,
tenants, units per machine and named acts. Verbs: `deploy` (`metal-1`,
`compute-1`), `deploy-restart` (`metal-1`), `secrets reconcile <machine>`,
`secrets public-key <machine> <secret name>` (the name one of that
machine's declared SSH-key secrets, not only a plain word), `backup prove
<tenant>`, `verify`, `compute prove`, `version`, `read <machine> [<unit>]`,
`act <name> [<version>]` (a version only for an act whose declaration takes
one, and only a version the merged release record holds), `controller
next-key` (Task 12.14). Anything else, an
undeclared target, an extra word, a word that is not plain (the builder's strict pattern: letters, digits, `-`, `.`, `_`,
`@`, no leading dash), or a person's verb (`vm create`, `vm destroy`,
`backup restore`, `backup recover`, `host install`, `host reset`, `host
rescue`, any free command) is refused with the list; a person's verb's
refusal says it is a person's. The refusal form is `ops/src/outcome.rs`'s.
Tests, seen failing first, one per verb accepted, one per person's verb
refused naming it a person's, `refuses_an_undeclared_target`,
`refuses_an_option_in_a_target`, `refuses_an_extra_word`,
`accepts_a_commit_of_forty_hex`, `refuses_a_short_commit`,
`refuses_an_undeclared_secret_name`, `refuses_a_version_the_record_lacks`,
`refuses_a_version_for_an_act_that_takes_none`.

Verify: `tests/run --check ops`.

Commit: subject `Read a request to the door as a verb and a target from a fixed list`.

- [ ] **Step 1: declare the types and an empty `parse`; write the tests**; expected: FAIL.
- [ ] **Step 2: implement; run; commit.**

#### Task 12.2: the named acts and their check

**Covers:** 2

**Files:**
- Create: `os/door-acts.nix` (the declarations; the builder may place them
  elsewhere in the os tree), `ops/src/door/acts.rs`
- Modify: `os/checks.nix`
- Test: `os/checks.nix`, `ops/src/door/acts.rs` (`mod tests`)

**Brief:**

The spec's "A named act", whole, with this plan's "The routine acts sessions
make as `admin` today". Each declaration: a name, one machine, and one of
three forms: `{ start = "<unit>"; }`, `{ removeMarker = { service =
"<name>"; file = "<relative path>"; }; }` (under that service's state
directory), or `{ run = "<program>"; }` naming a program the machine's own
definition installs for the purpose (with arguments the door builds). The
first acts, from the plan's reading: the seed's check (start the
observatory's stats unit, after reading the two programs' versions, with
its second step through the pool where Gate 12-1 passed), the seed's
publish (run `weforge-seed-publish`, its declaration taking a version, with
the door's input in Task 12.3's framing), a following guest's retry (remove its failure marker,
then start its build unit: two acts, one per form, or one `run` of a
program the guest installs that does both), and starting Gazette's day; and
every act the reading sorted as declared. The policy check: every
declaration is exactly one form, names a declared machine, and its unit or
program is one the machine declares; a declaration naming any of the
person's verbs, or a unit or program among `vm-*`, `borg*` extraction,
`zfs`, `nixos-rebuild`, `switch-to-configuration`, is refused
(`named-act-forms`, `named-act-no-person-verb`), each seen failing first on a
fixture declaration. In Rust, `acts.rs` builds the command of each form on
plain data, with tests that a removal never leaves the service's state
directory (`..` or an absolute path refused) and that a `run` adds only the
arguments its form defines.

Verify: `tests/run --check ops guest-policy`.

Commit: subject `Declare the loop's routine acts in three forms, and check them`.

- [ ] **Step 1: the policy checks and Rust tests**; expected: FAIL.
- [ ] **Step 2: the declarations and the builder; run; commit.**

#### Task 12.3: the door's run

**Covers:** 3

**Files:**
- Create: `ops/src/door/run.rs`, `ops/src/bin/door.rs` (the builder names
  the program)
- Modify: `ops/Cargo.toml`, `ops/package.nix`
- Test: `ops/src/door/run.rs` (`mod tests`), `ops/tests/door.rs`

**Brief:**

The spec's "What it runs", whole, and its "Failures". The program, run as
the controller's account by sshd's forced command:

- reads the request (Task 12.1); for `read`, `version` and `secrets
  public-key`, runs without the lock from the last commit it accepted, kept
  in a worktree of its own apart from the clone the lock resets; for every
  other verb takes one lock for the whole run, waiting a bounded time
  (the builder's) and then refusing as busy;
- once it holds the lock: removes a git lock left by an interrupted run,
  resets and cleans its clone, fetches canonical main
  (`+refs/heads/main:refs/remotes/node/main`, the storage's top-level
  branch) and each device's door tags
  (`+refs/namespaces/<device node DID>/refs/tags/door/*:refs/door/signed/<DID>/*`,
  for the DIDs in the placed signers file, Task 12.12) from this machine's
  node's storage over SSH into the factory's account with the fetch key
  (Task 12.5), the controller's git configured with `protocol.file.allow =
  never` and `transfer.fsckObjects = true`, checks main out by its exact
  commit, and refuses a request naming another commit, running nothing; if
  canonical main cannot be read, it refuses and runs nothing;
- keeps the commit it runs in a repository only the controller's account
  writes (a ref per run under `refs/door/`), so the record is the code that
  ran;
- writes the request, the commit and the outcome to the journal, never an
  argument's secret or a decrypted value;
- runs that commit's program for the verb (its own `bin/deploy` or `bin/ops`
  path, with the door's clone in place of a checkout and a declared vantage
  host for `verify`), streams its output and exits with its status;
- for the seed's publish, reads its input as a bounded stream of files in
  the merged record's order, taking names and sizes from the record and only
  bytes from the stream, unpacking nothing, and hands them to the publisher,
  which checks every byte as today.

Unit tests on plain data: the lock's decision for each verb, the commit's
refusal, the stream's framing (a short file, a long file, an extra byte, all
refused), the journal line holding no argument the request marks secret.
`ops/tests/door.rs` runs the program against a fixture clone and a fixture
remote, with the test double for `ssh` and `deploy`, and asserts the kept
ref and the refusals.

Verify: `tests/run --check ops`.

Commit: subject `Run a door request from canonical main, with one lock and a kept commit`.

- [ ] **Step 1: the tests**; expected: FAIL.
- [ ] **Step 2: implement; run; commit.**

#### Task 12.4: the read

**Covers:** 4

**Files:**
- Create: `ops/src/door/read.rs`
- Test: `ops/src/door/read.rs` (`mod tests`)

**Brief:**

The spec's verb table, the `read` row, and statement 3. `read <machine>
<unit>`: the unit's `systemctl status` and its journal, bounded in lines and
time (the builder's bounds, stated in the operations guide), reached as
`admin` with the controller's key; `read <machine>`: the machine's failed
units and its health check's last result. Only declared machines and units.
Tests on plain data: the commands built for each form, the bounds applied,
an undeclared unit refused.

Verify: `tests/run --check ops`.

Commit: subject `Read a declared unit's status and bounded journal through the door`.

- [ ] **Step 1: the tests**; expected: FAIL.
- [ ] **Step 2: implement; run; commit.**

#### Task 12.5: the controller's account and the door's VM test

**Covers:** 5

**Files:**
- Create: `os/mixin/door.nix`, `tests/nixos/door.nix`
- Modify: `os/guest/weforge/default.nix`, `os/mixin/backup.nix` (the
  controller's home), `flake.nix` (register `door`), `os/checks.nix`

**Brief:**

The spec's "The door", its account paragraph, and "The accounts" table's
controller row. A system account (the builder names it), home under
`/var/lib/`, mode 0700, holding the controller's key, the secrets manager's
token and its clone. It has no password and a real shell, since sshd runs a
forced command through the account's shell, reached only by the forced
command (as the check account on `metal-1` is). The door sets
`WEFORGE_INFRA_OPERATOR_KEY` and `WEFORGE_INFRA_BUILDER_KEY` to the
controller's key in that home, at the path Delivery 12-3 writes, and `bin/ops`
reads the token from that home's configuration. sshd admits to the account
one key, the door key, from this machine's own addresses, `restrict`, with
the door as the forced command; no other key. Two new secrets of this guest,
minted as Task 11.2's keys are (`bin/ops secrets reconcile weforge` by today's
route, `bin/ops secrets public-key` into committed public files): the door
key, placed readable by the factory's account, whose public half the
controller's account admits; and the fetch key, placed readable by the
controller's account alone, whose public half the factory's account admits
(weforge-infra declares the line on the account, beside pentaxis93-nix-config's
keys) as `restrict,from="127.0.0.1,::1",command="git-upload-pack <this node's
storage path of weforge-infra>"`. The backup's paths gain the controller's
home. The account's units log no secret. Policy checks: the
door key's single forced line; the fetch key's single forced line on the
factory's account; the controller's home in the backup. The VM test, a guest
node with the door and a fixture door key, fixture controller key and a
fixture weforge-infra remote in the factory's account: each listed verb
accepted (with the deploy tool stubbed), every other request refused, a
person's verb refused as a person's, a commit that is not main refused, the
kept ref present after each run, a shell refused on the door key and on the
fetch key, and the factory's account unable to read the controller's home.

Verify: `tests/run --check door guest-policy guest-weforge`.

Commit: subject `Give the controller its own account on the factory's machine, behind the door`.

- [ ] **Step 1: the policy checks and the VM test**; expected: FAIL.
- [ ] **Step 2: declare; run; commit.**

#### Task 12.6: a reconciled secret comes back as a patch

**Covers:** 6

**Files:**
- Modify: `ops/src/door/run.rs`, `ops/src/cmd/secrets.rs` (or where
  reconcile commits)
- Test: `ops/tests/door.rs`

**Brief:**

The spec's "A secret takes two merges". Through the door, `secrets reconcile
<machine>` commits in the door's clone and writes that commit to its output
as a patch (`git format-patch --stdout` of it), holding only encrypted files
and public facts; the door writes nothing into the factory's storage. Test:
a fixture reconcile's output applies with `git am` onto main in a fixture
checkout, and holds no file outside the encrypted files and `.sops.yaml`.

Verify: `tests/run --check ops`.

Commit: subject `Return a reconciled secret from the door as a patch`.

- [ ] **Step 1: the test**; expected: FAIL.
- [ ] **Step 2: implement; run; commit.**

#### Task 12.7: the callers ask the door

**Covers:** 7

**Files:**
- Modify: `bin/deploy`, `bin/ops`
- Test: `tests/deploy-launcher.sh`, a new `tests/ops-launcher.sh` with its check

**Brief:**

**2026-12-20 amendment (change-path).** `bin/deploy --restart` and its
`--prepare` form already come from change-path Part 1. This task adapts the
existing launcher to send `deploy-restart` when the door takes over, under
the conditions below.

The spec's "What callers see" and Decisions 9 and 10. On a guest
(`/etc/weforge/tenant` present), when the door key's placed path is readable
and the operator key's default path and the token file are absent, each
command asks the door over SSH as the controller's account with the door
key, passing the verb and target it was given (and `--commit` with the
caller's checkout's commit for `deploy` and `deploy-restart`), and prints the
door's output; `bin/deploy --restart .#metal-1` sends `deploy-restart`. A
verb off the list answers that it is a person's. Otherwise each runs as
today. Tests with the stubs: the door's path taken only when both
conditions hold; today's path otherwise; `--restart` mapped; a person's verb
answered as a person's without a call.

Verify: `tests/run --check deploy-launcher ops-launcher`.

Commit: subject `Ask the door from the factory's machine once the old route ends`.

- [ ] **Step 1: the tests**; expected: FAIL.
- [ ] **Step 2: implement; run; commit.**

#### Task 12.8: the restart deploy's VM test

**Covers:** 8

**Files:**
- Create: `tests/nixos/restart-deploy.nix`
- Modify: `flake.nix` (register `restart-deploy`)

**Brief:**

**2026-12-20 amendment (change-path).** Extend the existing
`tests/nixos/restart-deploy.nix` to run the restart deploy through the door
and reuse its check registration in `flake.nix`. This replaces the file
creation and check registration above. In case 1 below, the controller's
unit waits for a passing run of the current boot's health check timer. Keep
the rollback case. In case 3, prove that the engine's detached activation
survives the connection cut. The engine starts `activate-rs` detached in
all cases, including with the caller still connected.

The spec's "The restart deploy", step 3 and its last paragraphs, and its
"Tests" ("The restart deploy's VM test at both ends"). A host node running a
guest that holds the door (with fixtures), and the deploy tool's activation.
Three cases: (1) a good deploy through `deploy-restart`: the guest restarts,
its boot unit finds the marker, runs the health check afresh, holds over the
settle period, confirms, and the host keeps the new generation, with the
journal's record; (2) a deploy after which the guest's health check fails:
no confirmation, the host rolls back at the window's end and restarts the
guest into the earlier system, and the boot unit records the rollback and
clears the marker; (3) the deploying side's connection cut in the middle of
the switch (kill the SSH connection while the activation runs): the
activation completes and the confirmation still decides. Case 3 settles the
spec's open question: if the switch does not survive, Task 12.9 starts the
activation detached and this case proves that form. Short windows for the
test.

Verify: `tests/run --check restart-deploy` fails before Task 12.9, passes after.

Commit: with Task 12.9's.

- [ ] **Step 1: write the test**; expected: FAIL.

#### Task 12.9: the restart deploy

**Covers:** 9

**Files:**
- Modify: `ops/src/door/run.rs`, `os/mixin/door.nix` (the boot unit)
- Test: `tests/nixos/restart-deploy.nix`, `ops/src/door/run.rs` (`mod tests`)

**Brief:**

**2026-12-20 amendment (change-path).** Call the existing engine from
`ops/src/door/run.rs` and import `os/mixin/restart-deploy.nix` in
`os/mixin/door.nix` to move the confirmation unit into the controller's
account. The marker moves into that account's state. Keep change-path's
window rule, including the additional period of the health check's timer.

The engine always starts the profile's `activate-rs` directly, detached on
the host, with magic and auto rollback. Only the engine may start activation
because the deploy-rs client would confirm automatically as soon as its
wait for the confirmation file succeeded, without waiting for a passing
health run of the new boot. The confirmation unit waits for the health
check's timer to produce a passing run from the current boot. The decision
on detached activation is item 16 under "Answered from silence" in
weforge-infra's
`docs/superpowers/specs/2026-12-20-change-path-design.md`. This amendment
governs the unit's account, how it obtains a health result, how activation
starts and how the window is calculated.

The spec's "The restart deploy", steps 1 to 4 and the boot unit's paragraphs,
whole. `deploy-restart`: run the guard; if the deploy does not restart this
machine, proceed as a plain `deploy`; otherwise write a marker in the
controller's state (commit, where the host waits for confirmation, deadline),
start the deploy with the confirmation window, and, by Task 12.8's case 3,
start the activation detached from the connection if the switch does not
survive the cut. The boot unit, root's, declared here: at boot, if a marker
exists and its deadline has not passed, start the machine's health check
afresh and accept only a run of the current boot, then hold over the settle
period (the builder's length, stated) while the health check goes on
succeeding, the city's supervisor stays up and sshd and the door go on
accepting; then confirm to the host with the controller's key, record the
outcome in the journal, clear the marker. A marker past its deadline: record
the rollback, clear it. The window: the longer of the measured restarts in
Deliveries 1-1 and 3-2, plus the settle period, plus a margin of half the
measured restart, written as a constant with that reasoning in its comment.
Unit tests on plain data: the marker's decisions (fresh, past deadline,
absent) and the window's arithmetic.

Verify: `tests/run --check restart-deploy ops door`, then `tests/run --quick`.

Commit: subject `Run a deploy that restarts the factory's machine from inside it, confirmed by the machine`
(Tasks 12.8 and 12.9).

- [ ] **Step 1: the unit tests**; expected: FAIL.
- [ ] **Step 2: implement; run the VM test's three cases; commit.**

#### Task 12.10: root's jobs over the account's paths

**Covers:** 10

**Files:**
- Modify: `os/mixin/backup.nix`, `os/mixin/backup-copy.sh`, and any job the
  check finds
- Test: `tests/nixos/guest-weforge.nix` (a subtest)

**Brief:**

The spec's "The backup and the health check run as root over paths the
factory's account controls". The plan's survey found the backup's pre-hook
opening lock files under the account's home as root, its copier walking the
node's storage and copying its policies database as root with `cp`, `chown
--reference` and `chmod --reference`, and `backup restore` removing and
extracting home paths as root (a person's act, not the loop's). Make every
step that opens, copies or removes a path under the account's home run as
the account (`runuser -u <account> --`), writing into a staging directory
the account owns, from which root reads only by a file descriptor the
account's half hands it (as Task 17.1's units do), or take the account's
own copies by a user unit before the job. The health check reads no home
file and stays. The subtest: with the account's lock file and policies
database replaced by links to the controller's key, the backup job runs, and
no copy of the key exists anywhere the factory's account can read.

Verify: `tests/run --check guest-weforge`.

Commit: subject `Keep root from following the factory's paths in the backup`.

- [ ] **Step 1: the subtest**; expected: FAIL.
- [ ] **Step 2: change the jobs; run; commit.**

#### Task 12.11: the guides

**Covers:** 11

**Files:**
- Modify: `docs/operations.md`, `docs/recovery.md`

**Brief:**

The operations guide: how a session asks the door (`bin/deploy`,
`bin/deploy --restart`, `bin/ops` with the listed verbs), the verbs and
named acts, the read's bounds, that a secret takes two merges and how the
patch is applied, the restart deploy and its window, the busy and refused
answers. The recovery guide: the door broken is a person's recovery from a
workstation with its own operator key; a restore of an archive made before
the replacement puts the old key and token back in the factory's home, dead,
and the person restoring removes them. The rest of the guides' rewrite to
the door's line is part 23's.

Verify: `tests/run --quick`.

Commit: subject `Say how the door is asked, and how a restore leaves the old credentials`.

- [ ] **Step 1: write, run, commit.**

#### Task 12.12: the signed paths

**Covers:** 12

**Files:**
- Create: `os/signed-paths.nix` (the builder may place it elsewhere; it names
  itself among the paths), `ops/src/door/signed.rs`
- Modify: `ops/src/door/run.rs`, `ops/src/door/acts.rs` (read the
  declarations' file directly), `tests/nixos/door.nix`
- Test: `ops/src/door/signed.rs` (`mod tests`), `tests/nixos/door.nix`

**Brief:**

The spec's "The signed paths" and decision 16, with Decisions 18 and 20.
The declaration lists the paths: the door's own program (`ops/src/door/`,
`ops/src/bin/door.rs`) and its declaration on this machine
(`os/mixin/door.nix`); `keys/operators.json`; the recipients, `.sops.yaml`
and every `os/{host,guest}/*/ssh_host_ed25519_key.pub` they are rendered
from; the named acts' declarations, which the door reads from their own file
and not through `flake.nix`; and the declaration itself. The signers are the
file the operator places in the controller's account (Delivery 12-2): each
device's signing key and its node's DID, and nothing main holds can change
it. Before running a commit, the door diffs those paths between it and the
last commit it accepted (none for its first run: every path counts as
changed). If any differs, it looks for the tag `door/<commit>` on that
commit among the device tags it fetched (Task 12.3), and verifies it with
`git verify-tag` against an allowed-signers file built from the placed
file alone. No valid tag: refuse, naming the commit and the changed paths,
and saying that a device's signature is a person's act. A signed run is
journalled as signed, and only an accepted commit becomes the last accepted.
Before any `secrets reconcile`, the door renders the recipients' rules as
`ops` does (`sops::rules`) and refuses if they differ from the committed
`.sops.yaml`, so a recipient changes only by a signed change. Tests on plain
data: each path's change needs a signature; a change elsewhere does not; a
tag by a key not in the placed file, or on another commit, is refused; a
swapped host public key makes the rendered rules differ and the reconcile is
refused. The door's VM test gains: a fixture main changing
`keys/operators.json` refused, then run once a fixture device key in the
placed file signs it; a first commit that names a new key in
`keys/operators.json` and signs with it refused; a reconcile after a swapped
host key refused.

Verify: `tests/run --check ops door`.

Commit: subject `Hold weforge-infra's signed paths behind a device's signature at the door`.

- [ ] **Step 1: the tests**; expected: FAIL.
- [ ] **Step 2: implement; run; commit.**

#### Task 12.13: the caller's label

**Covers:** 13

**Files:**
- Create: `ops/src/door/journal.rs` (the native protocol)
- Modify: `ops/src/door/request.rs`, `ops/src/door/run.rs`, `bin/deploy`,
  `bin/ops`, `tests/nixos/door.nix`
- Test: `ops/src/door/request.rs` (`mod tests`), `tests/ops-launcher.sh`

**Brief:**

The spec's "A request" and decision 20. A request carries `--label
<label>`, matching `^[A-Za-z0-9._@/][A-Za-z0-9._@/-]{0,63}$` (no leading
dash), and exempt from Task 12.1's plain-word rule; anything else is
replaced by `invalid` rather than refused, so a request is never lost for
its label; a request with none is `unlabelled`. The door writes the label
beside the request in the journal by journald's native protocol on its
socket, never through a command such as `logger`, and passes it to no
command, environment or file name. `bin/deploy` and `bin/ops` on this guest send the session's name
(`GC_SESSION_NAME`, else `GC_ALIAS`, else `unlabelled`). Tests on plain
data: a label kept, an invalid one replaced, none defaulted; the VM test
asserts the label in the journal and in no process's arguments but the
door's own.

Verify: `tests/run --check ops door ops-launcher`.

Commit: subject `Journal the calling session's label at the door`.

- [ ] **Step 1: the tests**; expected: FAIL.
- [ ] **Step 2: implement; run; commit.**

#### Task 12.14: the controller's next key and the rotation

**Covers:** 14

**Files:**
- Create: `ops/src/door/next_key.rs`
- Modify: `ops/src/door/request.rs`, `ops/src/door/run.rs`,
  `os/host/compute-1/default.nix`, `os/hypervisor/guests.nix` (two keys
  while a rotation is open), `tests/compute-policy.nix`, `os/checks.nix`,
  `docs/operations.md`
- Test: `ops/src/door/next_key.rs` (`mod tests`), `tests/nixos/door.nix`

**Brief:**

The spec's "The credentials' rotation" and decision 21, with Decision 19.
`controller next-key`, under the lock, a small state machine on the
controller's home: with no next key, make one (`ssh-keygen -t ed25519 -N
""`) beside the current and print its public half; with one that the
operator keys of the accepted main do not yet name alone, print it again;
once the accepted main's operator keys name the next key and not the
current, make the next current and remove the old. While a next key exists,
the door offers both keys: both as SSH identities to `bin/deploy` and
`bin/ops`, and both as age identities to `sops` (as `bin/ops` derives one
from a key today), so no step confirms or decrypts with a key the machines
no longer admit. The policy that admits this guest's pool key on
`compute-1`, and its check key on `metal-1`, admits two keys of this guest's
while a rotation is open and one otherwise, each still forced and
restricted. The operations guide gains "Rotate the factory machine's
credentials", whose interval is the city's order's (Task 24.2), with each
credential's sequence:

- The controller's key: `controller next-key`; a change adding its public
  half to the operator keys (signed); the door's reconcile of every machine,
  its patch merged (signed); deploys of every machine through the door, the
  restart deploy for this one; a change removing the old key (signed); the
  door's reconcile, with Task 13.2's rotation, merged (signed); the deploys
  again; `controller next-key`, which retires the old key.
- The door key: its declared generation raised; the door's reconcile merged;
  the controller's account admitting both public halves until this
  machine's restart deploy places the new; then the old half removed
  (signed, since the admission is the door's declaration) and deployed.
- The check key and the pool key, each: its generation raised; the door's
  reconcile merged; the new public half committed beside the old where
  `metal-1` or `compute-1` admits it; `compute-1` and `metal-1` deployed
  through the door; the old half removed and deployed again.
- The token: made by the operator, placed in the controller's account,
  tested through the door's `verify`, the old revoked.
- The App's key: made by the operator at GitHub and placed for the minter as
  factory-identity's procedure says, the old deleted at GitHub.

Tests: the verb's three states on a fixture home; the policy checks with one
and two keys, refusing three or a key not this guest's; the VM test asserts
the private halves are readable by the controller's account alone and that
both identities are offered while a next key exists.

Verify: `tests/run --check ops door`.

Commit: subject `Let the door make the controller's next key, and state the credentials' rotation`.

- [ ] **Step 1: the tests**; expected: FAIL.
- [ ] **Step 2: implement and write the guide; run; commit.**

### Delivery 12-1: the deploy of `metal-1` (deploy)

Labelled `deploy`. **Restarts this machine: yes**; by today's route from Oreb
or Mani, at the Mayor's seam, as Delivery 1-1. The callers still run as
today (Decision 9).

Verify: `Deployment confirmed.`; the controller's account, the door key and
the fetch key present with their owners; `ssh` with the door key asking for a
shell, and asking for a verb off the list, are each refused. The door's
first fetch is Delivery 12-2's.

### Delivery 12-2: the devices' keys placed, and the door's first commit signed (the operator, carried by the Mayor)

The spec's "The signed paths": the signers are a file the operator places,
and the first commit the door runs is signed. First the operator, from their
device, as `admin` becoming the controller's account, places the file of
their devices' signing keys and their nodes' DIDs at the path Task 12.12
names (`install -m 0400`), as they place the token. Then the first
signature. A hand asks the door for `verify`, a verb under the lock that fetches main
and applies the signed-path check, and records the refusal, which names the
commit to sign and the signed paths that changed since the last commit the
door accepted. The Mayor carries that commit and those paths to the
operator, who reads the change in their own checkout on Oreb or Mani (`git
diff <last accepted>..<commit> -- <the paths>`), signs that exact commit in
Decision 18's form and pushes only the tag. The hand asks for `verify`
again: it now runs on that commit. If another merge has landed meanwhile,
the refusal names the newer commit and the signature is asked again for it.

Verify: the file placed; the refusal and the run on the part.

### Delivery 12-3: the new controller key, by the door (a hand)

The spec's "The controller's credentials are replaced" and "The credentials'
rotation": the first run of the rotation. A hand asks the door, with the
door key, for `controller next-key`; the door makes the key in the
controller's account, at the path Task 12.5 passes as the operator key, and
prints its public half, which the hand writes on the part for part 13. The
private half never leaves that account's home.

Verify: the public half on the part; the factory's account cannot read the
private half (`test ! -r`); the journal records the request with its label.

### Delivery 12-4: the new token (the operator, carried by the Mayor)

The operator makes a new machine token for the secrets manager, scoped as the
current one, and places it in the controller's account as `admin` becoming
that account (`install -m 0400` at the path `bin/ops` reads under that
home). The old token is revoked at Delivery 13-5 (Decision 11). The Mayor
records the operator's word.

Verify: the operator's word on the part; Delivery 13-3's `verify` through
the door reads the new token.

### Delivery 12-5: the secrets the old key can still read (a hand)

The spec's "Replacing the key does not reach back". A hand lists, from
weforge-infra's history (`git log --all -- '*.yaml'` and `.sops.yaml`'s
history), each secret encrypted to the old key at any commit, with what its
holder could do with it, and proposes which are re-issued in the spec's
order of value: what opens a service from outside WeForge's machines first,
then keys that log into a machine, then passphrases that guard data behind
those. The list is written to `/var/mnt/scratch/factory-machine/secrets-in-history.md`
and never into a public text (Decision 12).

Verify: the file exists; the part says so.

### Delivery 12-6: which are re-issued (the operator, carried by the Mayor)

The Mayor carries the list to the operator through the liaison. The
operator's decision is recorded on the epic by classes, without values or
files' keys, as the operator's, with its date and reason or the note that
none was given. The part closes with this task, its merge in the reason.
Part 13 does not wait on this task or on Delivery 12-4 (it is slung after
Delivery 12-3); part 14 waits on this task.

Verify: the decision on the epic.

### Part 13: weforge-infra, the new controller key admitted

Repository weforge-infra (as part 1). Built by the dispatched path, slung
after Delivery 12-3, since it needs only the new key's public half. Its one
change adds the new controller key to the operator keys and the secrets'
recipients, by today's route, while the old key still decrypts, as the
operations guide's rotation says; and teaches `secrets reconcile` to rotate a
file's data key when a recipient leaves it, which part 15 relies on. Its
deploys go to every machine; the one of `metal-1` restarts this machine and
every guest whose `admin` keys change. After them the door is proven with the
new key, the old files leave the factory's home, and the old token is
revoked. Done when the factory's home holds no credential of the
controller's.

**Requirements**

1. The operator keys and the recipients hold the new controller key, every
   secret re-encrypted to it, and the old key still admitted.
2. `secrets reconcile` gives a file a new data key whenever a recipient
   leaves it, so that a key that has left decrypts nothing written after.
3. A secret's declaration carries a generation, and `secrets reconcile`
   issues the secret anew when its declared generation exceeds the held
   one, so that a re-issue is a change of declaration alone.

#### Task 13.1: the new key joins

**Covers:** 1

**Files:**
- Modify: `keys/operators.json`, every encrypted file (by reconcile),
  `.sops.yaml` (regenerated)

**Brief:**

Add the new key from Delivery 12-3's public half, with the same flags as the
old controller key, as the operations guide's key rotation says (its "add"
half). Then `bin/ops secrets reconcile <machine>` for each machine, by
today's route: its first call re-encrypts every file to the new recipient
with `sops updatekeys`, which the old key can still do since it stays a
recipient. Robot's keys follow the guide's rotation; where that needs an act
at Robot's console, the Mayor carries it to the operator before Delivery
13-1.

Verify: `tests/run --quick`; each encrypted file's metadata lists the new
recipient's public age key (read from the file's `sops` metadata, never by
decrypting into a file).

Commit: subject `Admit the controller's new key beside the old`.

- [ ] **Step 1: add; reconcile each machine; run; commit.**

#### Task 13.2: a leaving recipient takes no data key with it

**Covers:** 2

**Files:**
- Modify: `ops/src/sops.rs` (`ensure_rules`)
- Test: `ops/src/sops.rs` (`mod tests`), `ops/tests/` (a fixture repository)

**Brief:**

The spec's "The controller's credentials are replaced": after the old key
leaves, it "decrypts nothing written from then on". `ensure_rules` brings a
file's recipients to the rules with `sops updatekeys`, which wraps the same
data key for the new set, so a holder of the old key and any earlier
ciphertext from history could still recover the data key and read every
later value. When a file's recipients lose one, `ensure_rules` follows
`updatekeys` with `sops rotate --in-place`, which makes a new data key and
re-encrypts every value. A test on a fixture repository with two age
identities: remove one recipient, reconcile, and the removed identity
decrypts neither the file nor, with the file's earlier data key, any value
in it (the file's `mac` and every value's ciphertext differ from before);
adding a recipient does not rotate.

Verify: `tests/run --check ops`.

Commit: subject `Rotate a file's data key when a recipient leaves it`.

- [ ] **Step 1: the test**; expected: FAIL, the data key unchanged.
- [ ] **Step 2: rotate on removal; run; commit.**

#### Task 13.3: a declared generation re-issues a secret

**Covers:** 3

**Files:**
- Modify: `os/mixin/` where a secret is declared (its option gains
  `generation`, default 1), `ops/src/cmd/vm_create.rs` (`fill_secrets`),
  `ops/src/secret.rs`
- Test: `ops/src/cmd/vm_create.rs` (`mod tests`)

**Brief:**

The spec's "Replacing the key does not reach back": the operator decides
which secrets are re-issued, and after part 13 no session holds a key that
decrypts a file, so a re-issue must be a change of declaration alone, made
real by the door's reconcile. A secret's declaration gains `generation`; the
held file records each secret's generation beside its value (absent means
1). `fill_secrets` issues a secret anew when its declared generation exceeds
the held one: a minted SSH key or token is minted again, a value copied from
the secrets manager is copied again; a passphrase is refused with the
existing `lost_passphrase` reason, since a new Borg passphrase would not
open the repository. Tests on plain data: generation equal, nothing issued;
greater, a minted and a copied secret issued anew; a passphrase refused.

Verify: `tests/run --check ops`.

Commit: subject `Issue a secret anew when its declared generation rises`.

- [ ] **Step 1: the tests**; expected: FAIL.
- [ ] **Step 2: implement; run; commit.**

### Delivery 13-1: the deploys (deploy)

Labelled `deploy`. `compute-1` from this machine (**restarts this machine:
no**), then `metal-1` from Oreb or Mani (**restarts this machine: yes**, and
every guest whose `admin` keys change), at the Mayor's seam, by today's
route. Both keys stay admitted, so the deploy tool's confirmation works by
either.

Verify: each `Deployment confirmed.`

### Delivery 13-2: part 13's merge signed (the operator, carried by the Mayor)

Part 13 changes the operator keys and the recipients, two signed paths, so
the door refuses its main until a device signs it. A hand asks the door for `verify`, a verb under the lock that fetches main
and applies the signed-path check, and records the refusal, which names the
commit to sign and the signed paths that changed since the last commit the
door accepted. The Mayor carries that commit and those paths to the
operator, who reads the change in their own checkout on Oreb or Mani (`git
diff <last accepted>..<commit> -- <the paths>`), signs that exact commit in
Decision 18's form and pushes only the tag. The hand asks for `verify`
again: it now runs on that commit. If another merge has landed meanwhile,
the refusal names the newer commit and the signature is asked again for it.

Verify: the refusal and the run on the part.

### Delivery 13-3: the door with the new key (a hand)

Asked directly with the door key, since the callers still run as today:
`version` names part 13's merge, `verify` passes,
and a plain `deploy` of `compute-1` passes; the journal holds each request
with its commit, and the controller's storage holds each kept commit.

Verify: the three readings on the part.

### Delivery 13-4: the old files leave the factory's home (a hand, as the factory's account)

The factory's account itself, so that root removes nothing by a path it
controls, moves the old controller key pair and the old token file (at the
paths `bin/deploy` and `bin/ops` read by default) into
`/var/mnt/scratch/factory-machine/old-controller/` (mode 0700), kept for
the proof run's trial (Gate 26-4). It finds and removes every other copy in
its home by content: the SHA-256 of each moved file compared with every
regular file under the home below 64 KiB. From then `bin/deploy` and
`bin/ops` on this machine ask the door (Decision 9): `bin/ops version`
answers through it, and its journal shows the request.

Verify: no file under the home matches either sum; `bin/ops version`
answered through the door.

### Delivery 13-5: the old token revoked (the operator, carried by the Mayor)

The operator revokes the old machine token of the secrets manager. The Mayor
records the word and closes the part with the merge.

Verify: the operator's word on the part.

### Part 14: weforge-infra, the old controller key leaves the declaration

Repository weforge-infra (as part 1). Built by the dispatched path after
part 13's close and Delivery 12-6. Its one change removes the old
controller key from the operator keys and raises the declared generation of
each secret the operator chose to re-issue (Task 13.3). It is declaration
alone and runs no reconcile: the door runs only merged main, so the
re-encryption and the re-issue are part 15's, from this merge (the spec's
"A secret takes two merges"). Until part 15 merges, the held files lag the
declaration; the Mayor runs no deploy in between. Done when merged and the
operator has replaced the chosen values the secrets manager holds.

**Requirements**

1. The operator keys no longer hold the old controller key, and each chosen
   secret's declared generation is raised.

#### Task 14.1: the old key leaves, and the chosen generations rise

**Covers:** 1

**Files:**
- Modify: `keys/operators.json`, the declarations of the chosen secrets

**Brief:**

Remove `weforge-orca` from the operator keys. For each secret the operator
chose (Delivery 12-6) that weforge-infra mints or copies from the secrets
manager, raise its declared `generation` by one. A chosen passphrase, Borg
key or Storage Box key is not changed here: the operations guide forbids
deleting a Borg passphrase, and its rotation is a coordinated change of its
own, which the Mayor files (Left to the Mayor). A secret an outside service
issues is issued anew by the operator (Delivery 14-1), and its generation is
raised here so that reconcile copies the new value. List the secrets by role
in the commit's body.

Verify: `tests/run --quick`.

Commit: subject `Remove the controller's old key and raise the chosen secrets' generations`.

- [ ] **Step 1: edit; run; commit.**

### Delivery 14-1: the outside services' new values (the operator, carried by the Mayor)

For each chosen secret an outside service issues, the operator issues a new
one at the service, replaces the value in the secrets manager, and tests its
intended capability, as the operations guide's rotation says, keeping the
old valid until Delivery 15-4. The Mayor records the word and closes the
part with the merge.

Verify: the operator's word on the part.

### Gate 15-1: part 14's merge signed (the operator, carried by the Mayor)

Before part 15 is slung: part 14 changes the operator keys, a signed path,
and part 15's reconcile runs through the door from part 14's main. A hand asks the door for `verify`, a verb under the lock that fetches main
and applies the signed-path check, and records the refusal, which names the
commit to sign and the signed paths that changed since the last commit the
door accepted. The Mayor carries that commit and those paths to the
operator, who reads the change in their own checkout on Oreb or Mani (`git
diff <last accepted>..<commit> -- <the paths>`), signs that exact commit in
Decision 18's form and pushes only the tag. The hand asks for `verify`
again: it now runs on that commit. If another merge has landed meanwhile,
the refusal names the newer commit and the signature is asked again for it.

Verify: the refusal and the run on the part.

### Part 15: weforge-infra, every secret re-encrypted without the old key

Repository weforge-infra (as part 1). Built by the dispatched path after
part 14's close. Its convoy's session asks the door to reconcile every
machine from part 14's main, which removes the old recipient, gives every
file a new data key (Task 13.2), mints the chosen secrets anew and copies
the outside services' new values, and returns each result as a patch; the
part's one merge is those patches. Its deploys remove the old key from every
`admin` and place the re-issued secrets; the one of `metal-1` is the last by
today's route. Done when deployed and the old outside values revoked.

**Requirements**

1. Every encrypted file is re-encrypted without the old recipient under a
   new data key, and every chosen secret holds a new value.

#### Task 15.1: the door's reconcile of every machine, applied

**Covers:** 1

**Files:**
- Modify: every encrypted file and `.sops.yaml`, by the door's patches

**Brief:**

The spec's "A secret takes two merges". For each machine of
`machines.toml`, `bin/ops secrets reconcile <machine>`, which on this machine
asks the door; apply each patch the door returns with `git am` in order. Then
check, recording on the task without values: no file's metadata names the
old recipient; each file's `mac` differs from its value at part 14's merge;
each chosen secret's held generation equals its declared one, and for an SSH
key the door's `secrets public-key` differs from its public half before.

Verify: `tests/run --quick`.

Commit: the door's patches, as they come, with the subject each carries.

- [ ] **Step 1: reconcile each machine through the door; apply the patches.**
- [ ] **Step 2: the checks; run; push.**

### Delivery 15-1: part 15's merge signed (the operator, carried by the Mayor)

Part 15 changes the recipients, a signed path, so the door's deploy waits
for its signature. A hand asks the door for `verify`, a verb under the lock that fetches main
and applies the signed-path check, and records the refusal, which names the
commit to sign and the signed paths that changed since the last commit the
door accepted. The Mayor carries that commit and those paths to the
operator, who reads the change in their own checkout on Oreb or Mani (`git
diff <last accepted>..<commit> -- <the paths>`), signs that exact commit in
Decision 18's form and pushes only the tag. The hand asks for `verify`
again: it now runs on that commit. If another merge has landed meanwhile,
the refusal names the newer commit and the signature is asked again for it.

Verify: the refusal and the run on the part.

### Delivery 15-2: the deploy of `compute-1` (deploy)

Labelled `deploy`. **Restarts this machine: no.** Through the door,
`bin/deploy .#compute-1`. The new key confirms it.

Verify: the door's journal records the deploy confirmed.

### Delivery 15-3: the deploy of `metal-1` (deploy)

Labelled `deploy`. **Restarts this machine: yes**, and every guest whose
secrets or `admin` keys change; by today's route from Oreb or Mani, with
the workstation's own operator key, at the Mayor's seam: the last deploy by
today's route. The door's restart deploy is not proven before part 17.

Verify: `Deployment confirmed.`; from this machine, the kept copy of the old
key is refused as `admin` on `metal-1` (`ssh -o BatchMode=yes -o
IdentitiesOnly=yes -i <the kept copy> admin@<metal-1> true`).

### Delivery 15-4: the old outside values revoked (the operator, carried by the Mayor)

The operator revokes, at each outside service, the value it replaced in
Delivery 14-1. The Mayor records the word and closes the part with the
merge.

Verify: the operator's word on the part.

---

## Spec part 4: what leaves the workers' account

### Part 16: pentaxis93-nix-config, the account holds only what the factory needs

Repository pentaxis93-nix-config (as part 2), branch `factory-machine-16`.
The city's scope, `member:pentaxis93-nix-config`. A hand's, charged after
part 14's close. It is the spec's "What leaves the workers' account" for
this repository, and "The check": its two proofs come first. It changes no
machine; part 17's bump and restart deploy carry it. Done when the patch is
merged.

**Requirements**

1. The sessions' ordinary commands are shown to work as an untrusted Nix
   user, and the managed setting shown to hide the connectors.
2. The VM check holds the claim's account: sudo refuses; not in `wheel` or
   `kvm`; not a trusted Nix user; in `systemd-journal`; no operator's tool;
   connectors off.
3. The account leaves `wheel`, `kvm` and `trusted-users`; the shared module
   no longer lets `wheel` use sudo without a password; the account joins
   `systemd-journal`; the caches stay machine-wide.
4. The personal vault's CLI, its shell functions and test, and the IRC
   client with its configuration move to a module only the workstations
   import; the secrets manager's CLI leaves.
5. The managed settings switch the account's connectors off.
6. No tmpfiles rule under the account's home can be steered by the account.
7. The README and agent guidance state the account's facts.

#### Task 16.1: the proof of the sessions' commands as an untrusted user (a hand)

**Covers:** 1

**Brief:**

The spec's first proof list item two. Read the commands the sessions run
with Nix: each repository's `Checks:` line and `tests/run`, weforge-infra's
`bin/nix`, `bin/deploy` and `bootstrap/builder`, the pack's delivery guide,
CONTRIBUTING, and a week of the city's session logs where kept, for
settings passed to the daemon (`--option`, `NIX_CONFIG`, `--builders`,
`--max-jobs`, `--impure` paths into the store, `nix copy` into the local
store, `nix store delete`). For each, record whether Nix restricts it for an
untrusted client (Nix's `restricted settings`: a setting the daemon ignores
with the warning `ignoring the client-specified setting ... because it is a
restricted setting and you are not a trusted user`). Then, on this machine,
run this repository's `tests/run --quick` and weforge-infra's `tests/run
--quick` with the local daemon's trust withheld: through the store
`ssh-ng://<the factory's account>@localhost?remote-program=nix-daemon
--force-untrusted`, if a key the account admits is at hand, or otherwise in
Task 16.3's VM check, which runs the same commands as the untrusted account.
A setting a command needs is set machine-wide in `nix.settings` in Task
16.4; a command that needs trust itself stops the part, and the hand mails
the Mayor. Record the findings on the part.

Verify: the part records each command's setting and the outcome.

- [ ] **Step 1: read and record.**
- [ ] **Step 2: run, or name Task 16.3's assertions, and record.**

#### Task 16.2: the proof of the managed setting (a hand)

**Covers:** 1

**Brief:**

The spec's proof list item three, and decision 7. Claude Code's documented
setting `disableClaudeAiConnectors` turns off claude.ai connectors, and a
`true` from any source wins over a later `false`. A hand writes
`{"disableClaudeAiConnectors": true}` to
`/var/mnt/scratch/factory-machine/connectors/settings.json` and runs `claude
-p --settings <that file> --output-format stream-json --verbose "Reply with
the word ready."`, reading the init event's list of MCP servers and tools:
no `claude.ai` server and no `mcp__claude_ai_` tool; then the same without
the settings file, which lists them, to show the reading sees them. Then a
second run with the file and a user setting file that sets the key `false`:
still none. Record on the part, with the documentation's addresses, and
record what a process holding the login's credential can still reach (the
account's connector service, by the credential in the home), for statement
5's text.

Verify: the part records the three readings.

- [ ] **Step 1: the three runs, recorded.**

#### Task 16.3: the check of the claim's account

**Covers:** 2

**Files:**
- Modify: `checks/weforge.nix`

**Brief:**

The spec's "The check". Invert and widen: `babbie.succeed("su - pentaxis93
-c 'sudo -n true'")` becomes a `fail`; `id -nG pentaxis93` contains neither
`wheel` nor `kvm` and contains `systemd-journal`; `nix config show
trusted-users` does not list `pentaxis93`; as the account, `nix store
info` prints `Trusted: 0`; as the account, `nix build` of a trivial local
derivation and `nix eval` of a fixture flake succeed (Task 16.1's commands);
`journalctl -u sshd -n 1` as the account succeeds; `command -v bw bws
weechat` as the account each fail and `zsh -ic "whence -w bw-unlock"`
fails; no file under `~/.config/weechat`; the managed settings hold
`disableClaudeAiConnectors == true` (`jq -e` over
`/etc/claude-code/managed-settings.d/*.json`); the tool list's `bw`,
`bws` and `weechat` and the weechat files' loop go. The fixture's `admin`
account in the check stays as it is.

Verify: `tests/run --check weforge` fails on the first inverted assertion.

- [ ] **Step 1: write the assertions**; expected: FAIL.

#### Task 16.4: the account's groups, sudo and trust

**Covers:** 3

**Files:**
- Modify: `modules/common.nix`, `hosts/weforge/default.nix`

**Brief:**

The spec's "Root", "The Nix daemon", "The group `kvm`" and "The journal".
In `modules/common.nix`: `extraGroups` loses `wheel` and `kvm`, and gains
`systemd-journal`, declared on this host alone if the workstations, when
they join, should not have it (this host's file, then); the line
`security.sudo.wheelNeedsPassword = false` goes; `trusted-users` loses
`pentaxis93` (the workstations state their own when they join). The caches
stay as `modules/terminal.nix` declares them, machine-wide, and any setting
Task 16.1 named is declared there. A comment says why each went, with the
claim's words.

Verify: `tests/run --check weforge` passes its groups, sudo and trust
assertions.

Commit: with Tasks 16.3 to 16.7, one commit per task after Task 16.3's test.

- [ ] **Step 1: edit; run `tests/run --check weforge`**; expected: those
      assertions pass, the later ones still fail; commit `Take root, kvm and
      the daemon's trust from the factory's account`.

#### Task 16.5: the operator's own tools move to the workstations

**Covers:** 4

**Files:**
- Create: `modules/workstation.nix`
- Modify: `modules/terminal.nix` (drop `bitwarden-cli`, `bws`, `weechat`),
  `modules/home.nix`, `modules/home/tools.nix` (weechat's files),
  `modules/home/zsh/aliases.zsh` (the `bw` aliases), `modules/home/zsh/init.zsh`
  (the vault's auto-lock), `flake.nix` (`nixosModules.workstation`, and the
  check that ran `tests/bitwarden.zsh` moved into a check of that module),
  `README.md`
- Move: `modules/home/zsh/functions/bw-*` and `modules/home/weechat/` under
  the workstation module's tree; `tests/bitwarden.zsh` stays, run by the new
  check

**Brief:**

The spec's "What is the operator's alone". The workstation module carries
the vault's CLI, its functions, aliases and auto-lock, and the IRC client
with its configuration, and no host imports it yet; Oreb and Mani import it
when they join (AGENTS.md's December note). A flake check builds a minimal
configuration importing it and runs `tests/bitwarden.zsh` against its
functions, as the VM check did. The secrets manager's CLI leaves this
repository; weforge-infra's own tools carry it for the door (Task 17.2),
and the README's consumption section stops listing `bws` as an unfree
package the consumer must permit, while `checks/fixture.nix` drops its
permit.

Verify: `tests/run --check weforge` passes its tool assertions; the new
check passes.

- [ ] **Step 1: move and edit; run; commit `Move the operator's own tools to a workstation module`.**

#### Task 16.6: the connectors off

**Covers:** 5

**Files:**
- Modify: `modules/terminal.nix` (`pentaxis93.claudeCode.settings`), or
  `hosts/weforge/default.nix` if the workstations should keep their
  connectors (the builder's reading of the shared module's rule)

**Brief:**

The spec's "The connectors" and decision 7. `disableClaudeAiConnectors =
true` in the managed settings this host writes, which a session cannot
change, with a comment that it hides the operator's account's connectors
from every session, and what it does not do (statement 5). Since the
workstations' connectors are the operator's own, it is declared for this host
alone.

Verify: `tests/run --check weforge` passes its managed-settings assertion.

- [ ] **Step 1: declare; run; commit `Hide the account's connectors from every session on the factory's machine`.**

#### Task 16.7: the tmpfiles rules under the home, and the guidance

**Covers:** 6, 7

**Files:**
- Modify: `hosts/weforge/default.nix`, `modules/beads.nix`, `README.md`,
  `AGENTS.md`

**Brief:**

The spec's "The backup and the health check run as root over paths the
factory's account controls", for this repository's rules. The host's and
the beads module's `d` and `L+` rules under the account's home are run by
root at boot and at activation. systemd-tmpfiles refuses an unsafe path
transition (a link owned by another user on the way), but `L+` removes the
path it replaces: move every rule under the home to the account's own
tmpfiles (`systemd.user.tmpfiles.rules` through Home Manager, run as the
account), keeping only rules under `/var/mnt/` as root's. The VM check
asserts the directories and the link exist with their owners after boot,
as it does today. The README and AGENTS.md say the account's facts: no
root, not trusted, in the journal's group, and where the operator's tools
went. The whole account section's rewrite is part 25's.

Verify: `tests/run`.

- [ ] **Step 1: move the rules; edit the guidance; run `tests/run` whole; commit `Run the home's tmpfiles as the factory's account`, push, open the patch.**

### Part 17: weforge-infra, the file-sharing units, the machine's checks and the bump

Repository weforge-infra (as part 1). Built by the dispatched path after
part 16's merge. It gives the account the two file-sharing units (or, by
Gate 3-2, only the fixed places), the controller's account the secrets
manager's CLI, the machine its two root checks, and bumps the input to part
16's merge. Its deploy is the door's first restart deploy, and proves it on
the live machine. Done when deployed through the door, and the claim's
account is read back on the live machine.

**Requirements**

1. Two units carry files: one receives into the account's inbox, one sends
   from its outbox to a declared device, each in two halves joined by
   staging only root writes, as the spec's "Files to and from the operator's
   devices" says; or, by Gate 3-2, the inbox and outbox are made as the
   fixed places with no tailnet half.
2. The door's tools carry the secrets manager's CLI without the system's.
3. Two checks of the machine find no secret's exact value in the journals
   of the units that handle a secret, and no key in the account's home
   admitted as `admin`, and neither gates a restart deploy's confirmation.
4. The input names part 16's merge, and the policy checks hold the account's
   claim.

#### Task 17.1: the file-sharing units

**Covers:** 1

**Files:**
- Create: `os/mixin/file-share.nix`, `ops/src/file_share.rs` (the account's
  halves), `ops/src/bin/file-share.rs` (the builder names it)
- Modify: `os/guest/weforge/default.nix`, `flake.nix`
- Test: `ops/src/file_share.rs` (`mod tests`), `tests/nixos/guest-weforge.nix`
  (a subtest)

**Brief:**

The spec's "Files to and from the operator's devices", whole. Receiving:
root's half takes files from the tailnet client into a staging directory
only root writes (`tailscale file get` into it); the account's half moves
each into `~/inbox` as a regular file under a name made safe. Sending: the
account's half takes a file placed in `~/outbox/<device>/`, opens it
following no link (`O_NOFOLLOW`, regular files only), copies its bytes to
root's half through a pipe, and removes the file itself once root reports it
sent; root's half writes the bytes into its staging and runs `tailscale file
cp -- <staged file> <device>:`. The device must be on the declared list of
the operator's devices; the name must match the strict pattern (letters,
digits, `.`, `-`, `_`, no leading dash or dot) and is passed after `--`.
Root never opens, writes or removes a path inside `~/inbox` or `~/outbox`.
Rust tests on plain data: names accepted and refused, a device off the list
refused. The subtest: a file in the outbox is read as the account; a link
there to another account's file is not followed and nothing is sent; with
the tailnet client stubbed, a file sent arrives in the stub's record.

Verify: `tests/run --check ops guest-weforge`.

Commit: subject `Carry files to and from the operator's devices without giving the account the tailnet client`.

- [ ] **Step 1: the tests**; expected: FAIL.
- [ ] **Step 2: implement; run; commit.**

#### Task 17.2: the door's tools without the system's secrets manager CLI

**Covers:** 2

**Files:**
- Modify: `tests/nixos/door.nix`

**Brief:**

`bin/ops` takes `bws` from weforge-infra's own tools through
`bin/with-tools`, not from the system path that part 16 empties of it. The
door's VM test gains a subtest, seen failing first if the system path is its
source: with no `bws` on the guest's system path, `bin/ops version` through
the door, and a reconcile of a fixture machine whose secret is copied from a
stubbed secrets manager, still run.

Verify: `tests/run --check door`.

Commit: subject `Hold that the door's tools carry the secrets manager's CLI`.

- [ ] **Step 1: the subtest; run; commit.**

#### Task 17.3: the machine's two root checks

**Covers:** 3

**Files:**
- Create: `os/mixin/claim-checks.nix`, `ops/src/claim_checks.rs`
- Modify: `os/guest/weforge/default.nix`, the health check's conditions
- Test: `ops/src/claim_checks.rs` (`mod tests`), `tests/nixos/guest-weforge.nix`

**Brief:**

The spec's "The journal" and "The check". Two oneshots on a timer, each its
own unit, whose failure shows in the door's `read` of the machine and in
their own health check's ping, and neither in `weforge-health`: a session
can write a secret it holds into the journal, or a public operator key into
its home, and a check inside the restart deploy's confirmation would let it
roll every restart deploy back. (a) Root's: for every secret this machine
holds (sops' placed files, the controller's key and token, the door, fetch
and build keys), search the journal entries whose trusted `_SYSTEMD_UNIT`
is a unit that handles a secret (the minter's, the door's, the tailnet
client's, the units that place secrets at activation, sshd's and `admin`'s
sudo log), which no session can forge, for its exact value, and fail on a
match printing only the secret's role, never the value. (b) The factory's
account's own, unprivileged: for every private key file in its home
(`~/.ssh/` and any file `ssh-keygen -y` reads, opened with no link
followed), derive its public half and fail if `keys/operators.json` (which
every `admin` admits) or any declared forced line for `admin` holds it.
Rust tests on plain data for both matches; the subtest plants a fixture
secret in the door's journal and an admitted private key in the home and
sees each check fail, then pass with both removed, and sees a secret
written by a session with `logger` leave (a) passing.

Verify: `tests/run --check ops guest-weforge`.

Commit: subject `Check that no secret reaches the journal and no admin key sits in the factory's home`.

- [ ] **Step 1: the tests**; expected: FAIL.
- [ ] **Step 2: implement; run; commit.**

#### Task 17.4: the bump and the account's policy

**Covers:** 4

**Files:**
- Modify: `flake.nix`, `flake.lock`, `os/checks.nix`, `tests/nixos/guest-weforge.nix`

**Brief:**

The input to part 16's merge. The policy check that the guest imports the
public module gains: the factory's account is in neither `wheel` nor `kvm`
and is not a trusted Nix user, and no sudo rule names it. The guest's VM
test's assertions that relied on the account's sudo use `admin` instead.

Verify: `tests/run --check guest-policy guest-weforge`, then `tests/run --quick`.

Commit: subject `Take the factory's account without root`.

- [ ] **Step 1: the policy check**; expected: FAIL before the bump.
- [ ] **Step 2: bump; run; commit.**

### Delivery 17-1: the vault logged out (the operator, carried by the Mayor)

Before the deploy, since the deploy removes the vault's CLI. The operator,
from their device over their own login, logs the personal vault out on this
machine and deletes its state (`bw logout`, then its configuration
directory). The Mayor records the word.

Verify: the operator's word on the part.

### Delivery 17-2: the door's first restart deploy (deploy)

Labelled `deploy`. **Restarts this machine: yes**, through the door:
`bin/deploy --restart .#metal-1` from this machine, at the Mayor's seam,
with nothing outside reaching in.

- [ ] **Step 1:** the Mayor's handoff taken; the request sent; the city stops
      with the machine.
- [ ] **Step 2:** after the restart, the journal holds the boot unit's
      record: confirmed on part 17's merge, or rolled back. A rollback is
      read with the door's `read`, brought to the Mayor, and not retried.

Verify: the journal's record names part 17's merge, confirmed; the city's
supervisor is back.

### Delivery 17-3: the claim's account on the live machine (a hand)

As the factory's account, recorded on the part: `sudo -n true` refuses; `id
-nG` holds neither `wheel` nor `kvm`; `nix store info` says `Trusted: 0`;
`tailscale set --hostname weforge` (the current name, so a mistaken success
changes nothing) and `tailscale up` are refused; a file placed
in `~/outbox/<a device>/` arrives there (the operator's word) or, by Gate
3-2, the fixed places exist; a new session's init lists no connector
(Task 16.2's reading, without the settings file); the two root checks pass;
the stored GitHub login and the fine-grained token are gone where
factory-identity has delivered, or the part says it has not.

Verify: the part's readings.

### Delivery 17-4: the App (the operator, carried by the Mayor)

The App may now be registered on this machine: the operator, from their
device, as `admin`, becoming the minter's user for the one command, as
factory-identity's texts say, unless they choose otherwise. The Mayor
carries the choice and records it; the part closes with this task, its merge
in the reason.

Verify: the operator's choice on the part.

---

## Spec part 5: the workstations refresh themselves

### Part 18: pentaxis93-dotfiles, the workstations refresh themselves

Repository pentaxis93-dotfiles (as part 4), branch `factory-machine-18`. The
city's scope, `member:pentaxis93-dotfiles`. A hand's, after part 17's close.
It is the spec's "The operator's host work and the workstations", its third
paragraph. Done when merged, applied on both devices, and each device's first
refresh read.

**Requirements**

1. A test holds the refresh's units and their enabling for the workstation
   profile.
2. A user timer on each workstation fetches weforge-infra's main through
   that workstation's own node, fast-forwards the reviewed checkout and
   builds the recovery outputs, pausing the mirror while it runs.
3. The operator applies it on both devices, and each first run is read.

#### Task 18.1: the test

**Covers:** 1

**Files:**
- Create: `tests/test_infra_refresh.py`

**Brief:**

In `tests/test_planning_store.py`'s style: the rendered workstation profile
holds `weforge-infra-refresh.service` and `.timer` (`OnCalendar=hourly`,
`RandomizedDelaySec`, `Persistent=true`), the enabling script for the
workstation profile alone, and the service's script's steps in order
(fetch through the node, stop the mirror timer, wait for the mirror service,
fast-forward only, the four builds online then offline, start the mirror
timer again); the server profile holds none of it.

Verify: `python3 -m unittest discover -s tests -p 'test_*.py'` fails on the
new test.

- [ ] **Step 1: write it**; expected: FAIL.

#### Task 18.2: the units

**Covers:** 2

**Files:**
- Create: `home/dot_config/systemd/user/weforge-infra-refresh.service`,
  `home/dot_config/systemd/user/weforge-infra-refresh.timer`,
  `home/dot_local/libexec/executable_weforge-infra-refresh` (the script),
  `home/run_after_enable-weforge-infra-refresh.sh.tmpl`
- Modify: `README.md`, `CHANGELOG.md`

**Brief:**

The spec's paragraph, and weforge-infra's bootstrap guide's refresh steps
turned around. The script: `rad sync --fetch` of weforge-infra in
`~/src/weforge-infra`, then `git fetch rad main`; the same for
`~/src/pentaxis93-nix-config`, so that the revision weforge-infra's lock
pins is there for the override; stop `weforge-mirror.timer` and wait while
`weforge-mirror.service` is active; refuse a dirty reviewed checkout; `git
merge --ff-only rad/main` into it, refusing anything else; build `.#ops`,
`.#tools`, `.#kexec-installer` and `.#recovery-sources` into
`~/.local/state/weforge-infra/recovery`, each with the bootstrap guide's
override of the `pentaxis93-nix-config` input and `--no-write-lock-file`, so
the checkout stays clean for the next fast-forward, and again with
`--offline`; start the timer again on every exit. Oreb's lower build limits as the guide
gives them. A workstation that is off catches up when it is next on
(`Persistent=true`). The README says what it does and that it replaces the
controller's push.

Verify: every test in the README's "Verify".

Commit: subject `Let each workstation refresh its weforge-infra recovery checkout itself`.

- [ ] **Step 1: write; run every test**; expected: pass; commit, push, open the patch.

#### Task 18.3: applied, and the first runs read (the operator, carried by the Mayor)

After the merge, by the operator's hand:
`chezmoi apply` runs on Oreb and on Mani and, after the first run on each,
`systemctl --user status weforge-infra-refresh` and the recovery
directory's newest build are read. The Mayor
records the word and closes the part with the merge.

Verify: the operator's word on the part.

### Part 19: weforge-infra, the bootstrap guide and the workstations' nodes as delegates

Repository weforge-infra (as part 1). Built by the dispatched path after
part 18's merge. It rewrites the bootstrap guide's refresh so that each
workstation refreshes itself, and, by decision 15, this machine's node makes
Mani's and Oreb's nodes delegates of weforge-infra at a threshold of one.
Done when merged and the delegates are three.

**Requirements**

1. The bootstrap and operations guides say each workstation refreshes
   itself and the controller pushes nothing to it.

#### Task 19.1: the guides

**Covers:** 1

**Files:**
- Modify: `docs/bootstrap.md`, `docs/operations.md`

**Brief:**

Replace the refresh in which the controller pushes the reviewed commit to
each workstation and the workstation merges it with the dotfiles' timer
(Task 18.2): what it fetches, through which node, what it builds, and that a
workstation that was off catches up. The mirror's section says the refresh
pauses it.

Verify: `tests/run --quick`.

Commit: subject `Have each workstation refresh its recovery checkout itself`.

- [ ] **Step 1: write, run, commit.**

### Delivery 19-1: the delegates (a hand)

This machine's node runs `rad id update` on weforge-infra adding Mani's and
Oreb's node DIDs as delegates and to the private repository's allow list,
with the threshold one, as the operator's other private repositories have.
`rad inspect --delegates` then lists three. The part closes with the merge.

Verify: the three delegates on the part.

---

## Spec part 6: the machine's key comes off the operator's devices

### Part 20: pentaxis93-nix-config, the devices' aliases and the key

Repository pentaxis93-nix-config (as part 2). The city's scope,
`member:pentaxis93-nix-config`. By decision 4 the key comes off the devices
at once, ahead of the other parts: the operator removes it, and this
machine's aliases for the devices left with change key-off, which also holds
them gone in the check. The operator removes the temporary grant; the proofs
record each refusal. Done when both refusals are recorded.

**Requirements**

1. The check holds that this machine has no SSH alias for the devices.
2. The aliases `mani` and `oreb` leave this machine's SSH configuration.
3. The machine's key is refused on both devices while the grant stands, then
   the network refuses once it is removed.

#### Task 20.1: the check and the aliases

**Covers:** 1, 2

Done by change key-off (2026-11-27). The VM check asserts that `ssh -G mani`
and `ssh -G oreb` resolve to no tailnet name (each host name is the alias
itself), and the aliases left `modules/home.nix`. Radicle's `connect`
entries stay (Decision 14).

#### Task 20.2: the key removed (the operator, carried by the Mayor)

At once, by decision 4: the operator removes this machine's key from Mani's
and Oreb's authorized keys (no repository declares them), Oreb's on
2026-11-27 and Mani's when it is next on. The Mayor records the word.

Verify: the operator's word on the part.

#### Task 20.3: the key's refusal (a hand)

While the grant stands. From this machine, as the factory's account, `ssh
-o BatchMode=yes -o IdentitiesOnly=yes -i ~/.ssh/id_ed25519 pentaxis93@<each
device's tailnet name> true`: each refused with `Permission denied
(publickey)`. The hand records both, with the time, for the proof record.

Verify: the two refusals on the part.

#### Task 20.4: the grant removed (the operator, carried by the Mayor)

The operator removes the temporary grant and its policy test from the
tailnet's policy (Gate 3-1). The Mayor records the word.

Verify: the operator's word on the part.

#### Task 20.5: the network's refusal (a hand)

The same command as Task 20.3: each now fails before authentication (the
connection refused or timed out). The hand records both; from then statement
4 is struck in the proof record, and the route through a workstation is a
person's recovery. The Mayor closes the part with the merge.

Verify: the two refusals on the part.

---

## Spec part 7: the record and the guidance

### Part 21: weforge-commons, the record

Repository weforge-commons (as part 6). Built by the dispatched path after
part 20's close. Done when the record is merged.

**Requirements**

1. ADR 0034 records that the factory's workers hold only what the factory
   needs, the claim and its six statements, and which acts are a person's,
   and amends ADR 0015 and ADR 0019; the README indexes it.

#### Task 21.1: ADR 0034

**Covers:** 1

**Files:**
- Create: `docs/adr/0034-the-factory-s-workers-hold-only-what-the-factory-needs.md`
- Modify: `README.md` (the Decisions table, newest first), `docs/adr/0015-*.md`
  and `docs/adr/0019-*.md` (their Status lines' amendment notes only)

**Brief:**

The spec's part 7, its first sentences. The record in the repository's
form: `# 34. The factory's workers hold only what the factory needs`,
`Date:`, `## Status` Proposed, amending ADR 0015 (where a worker runs with
its machine's keys) and ADR 0019 (where the factory works with the person's
keys, as ADR 0033 already amends it); `## Context` (the survey's five ways,
the operator's decisions 1 to 3 and 11, the release proven on this
machine); `## Decision` (the rule; the claim; the six statements, which
hold on WeForge's own machine and of which the fourth is struck once the
key is off the devices; the acts that are a person's: creating, destroying,
restoring, installing, resetting, rescuing, any free command, and the
device's signature on the few signed paths, which amends ADR 0015 where no
person stands between a merge and its effect;
everything else the loop needs asked through a door of fixed verbs where a
machine has one); `## Consequences` (the light install's account and the
box's definition apply the rule; the users' statement on the agents' login
in the pack's README and, owed, on the release's site and install; the
door's price, statement 1). The amendment notes on 0015 and 0019 follow
their existing form for 0033's. The number is the next on main: 0034 on
2026-11-18; the builder takes the next free number at its time and the
record's links follow it.

Verify: `cargo test`.

Commit: subject `Propose that the factory's workers hold only what the factory needs`.

- [ ] **Step 1: write; run `cargo test`, whose record and index checks hold it; commit.**

### Part 22: weforge-method, the restart deploy's route and the users' statement

Repository weforge-method (as part 5). Built by the dispatched path after
part 20's close. Done when merged.

**Requirements**

1. The delivery guide sends a deploy that restarts the city's machine
   through the door, and the README tells users what the factory's agent
   login reaches.

#### Task 22.1: the delivery guide and the README

**Covers:** 1

**Files:**
- Modify: `docs/delivery.md`, `README.md` (its `## Install`)

**Brief:**

The spec's part 7, the pack's two sentences, and decision 7. The delivery
guide's step 2: the deploy of `.#metal-1` runs from the city's machine, a
deploy that restarts it as `bin/deploy --restart .#metal-1` through the
door, at a seam the Mayor picks; no workstation. The README's Install gains
the statement for users: the factory's sessions run on the user's own Claude
login, and what that login reaches, its connectors among it, the sessions
reach; WeForge's own machine hides the connectors with a managed setting,
and a user can do the same. If factory-definition has moved the Mayor's
prompt into the pack, its line on a restart deploy through a workstation is
rewritten here too, with the test that reads it.

Verify: `nix flake check`.

Commit: subject `Send the city machine's restart deploy through its door, and tell users what the login reaches`.

- [ ] **Step 1: write; run; commit.**

### Part 23: weforge-infra, the guidance on the door's line, and the bump

Repository weforge-infra (as part 1). Built by the dispatched path after
part 20's merge. It rewrites weforge-infra's guidance to the door's line and
bumps the input to pentaxis93-nix-config's main, which carries part 20's
declaration. Its deploy is a restart deploy through the door. Done when
merged and deployed.

**Requirements**

1. AGENTS.md, the README and the operations, recovery, prerequisites and
   bootstrap guides say a session asks the door, which acts are a
   person's, and that the operator's devices are not reached; the input
   names pentaxis93-nix-config's main.

#### Task 23.1: the guidance and the bump

**Covers:** 1

**Files:**
- Modify: `AGENTS.md`, `README.md`, `docs/operations.md`, `docs/recovery.md`,
  `docs/prerequisites.md`, `docs/bootstrap.md`, `flake.nix`, `flake.lock`

**Brief:**

The spec's part 7, weforge-infra's sentence. Each passage that has a session
use the controller's key, log in as `admin` for a routine act, or run a
restart deploy from a workstation says the door instead: the verb, the
named act, or a person's act by escalation. The README's "Deploy changes
that restart" line says through the door. The prerequisites' tailnet section
says the guest is tagged and the temporary grant is gone. The input to
pentaxis93-nix-config's main at the time.

Verify: `tests/run --quick`.

Commit: subject `Write weforge-infra's guidance to the door's line`.

- [ ] **Step 1: write; bump; run; commit.**

### Delivery 23-1: the restart deploy (deploy)

Labelled `deploy`. **Restarts this machine: yes**, through the door, as
Delivery 17-2. Verify: the boot unit's record confirms part 23's merge, and
`ssh -G mani` on this machine resolves to no tailnet name. The part closes
with the merge.

### Part 24: the city, the Mayor's prompt on the door's line

Repository weforge, the city (as part 8), branch `factory-machine-24`. The
city's scope, `member:weforge`. A hand's, after part 20's close. Done when
merged.

**Requirements**

1. The Mayor's prompt and `city.toml` send a deploy that restarts the
   machine through the door and name no workstation as within reach.
2. An order opens the credentials' rotation's task when its interval falls.

#### Task 24.1: the prompt and the header

**Covers:** 1

**Files:**
- Modify: `agents/mayor/prompt.template.md`, `city.toml`

**Brief:**

The prompt's two passages on a deploy that restarts the machine, run from a
workstation, and on the workstations within the Mayor's reach, become: such
a deploy is asked of the door with `bin/deploy --restart`, at a seam the
Mayor picks, and its outcome read from the journal after the city is back;
the workstations are the operator's, reached by no session. When the door
refuses a main for a signed path, the Mayor carries the commit and the paths
the refusal names to the operator for a device's signature, as the plan's
signature tasks do, and the task waits. `city.toml`'s header follows. Where the prompt lives in the pack by then, Task 22.1 has
done it, and this task edits `city.toml` alone.

Verify: `gc lint .`.

Commit: subject `Send the Mayor's restart deploys through the door`.

- [ ] **Step 1: write; run; commit.**

#### Task 24.2: the rotation's order

**Covers:** 2

**Files:**
- Create: `orders/credentials-rotation.toml` and its script

**Brief:**

The spec's "The credentials' rotation" and decision 21, with Decision 19.
The city's orders are cooldown or cron triggers, and a cooldown with no
history fires on its first tick, so "90 days from a date" is an exec order,
in the city's form (`orders/*.toml`, as the pack's `pin` order is declared,
with its script beside it): it runs daily, reads the city's scope for the
newest closed task labelled `credentials-rotation` (or, with none, the date
of part 15's last delivery, which the order holds as its start), and when 90
days have passed and no such task is open, creates one, "Rotate the factory
machine's credentials", labelled `credentials-rotation` and assigned to the
Mayor, whose description points at weforge-infra's operations guide section
and lists the operator's acts in it. The 90 days are declared here alone.
`gc lint .` passes, and a dry run of the script with a start date 91 days
back reports that it would create the task.

Verify: `gc lint .`, and the script's dry run.

Commit: subject `Open the credentials' rotation every ninety days`.

- [ ] **Step 1: write; run; commit, push, open the patch with Task 24.1's.**

### Part 25: pentaxis93-nix-config, what the machine is now

Repository pentaxis93-nix-config (as part 2), branch `factory-machine-25`.
The city's scope, `member:pentaxis93-nix-config`. A hand's, after part 20's
close. Done when merged.

**Requirements**

1. The README and AGENTS.md say what the machine is now.

#### Task 25.1: the README and AGENTS.md

**Covers:** 1

**Files:**
- Modify: `README.md`, `AGENTS.md`

**Brief:**

The machine is `weforge`, WeForge's own, with one working account, the
factory's, which keeps the name `pentaxis93` in this change (decision 10)
and holds no root, no trust and no key into another machine; the accounts
beside it are weforge-infra's; the operator's tools are in the workstation
module; the consumer supplies the facts the README lists. Use the
documentation skill.

Verify: `tests/run --quick`.

Commit: subject `Say what the factory's machine is now`.

- [ ] **Step 1: write; run; commit, push, open the patch.**

---

## Spec part 8: the cleaning and the proof run

### Gate 26-1: the personal projects listed (a hand)

After part 25's close. The spec's "The operator's personal projects". The
repositories on this machine (`~/src`, the node's storage by `rad ls`) that
are not WeForge's or the city's, sorted in three lists: WeForge's or the
machine's (kept), the operator's personal projects, and those whose side is
unclear, with the node's delegation of each (`rad inspect --delegates`) and
whether Mani's and Oreb's nodes hold it (`rad sync --fetch` read from their
seeding where public, otherwise the operator's word). A name is not the
test, since some repositories without the `weforge` prefix are WeForge's.
The list is written to `/var/mnt/scratch/factory-machine/personal-projects.md`
and summarised on the part by count.

Verify: the file and the counts on the part.

### Gate 26-2: the list confirmed (the operator, carried by the Mayor)

The Mayor carries the list, the unclear ones first, to the operator, who
confirms which are personal. The Mayor records the confirmation on the part
by count, and the file holds the names.

Verify: the operator's confirmation on the part.

### Gate 26-3: the projects leave, with their delegation (a hand)

For each confirmed project: shown held on Mani's and Oreb's nodes; this
machine's node adds both nodes as delegates (`rad id update --delegate
<did>`, threshold unchanged), then removes itself as a delegate (a second
update, once the others are delegates); then the node stops seeding it
(`rad unseed`) and the checkout is removed by the factory's account. The
cleaning is complete when this machine's node is a delegate of none of
them; the hand records that by count.

Verify: for each, `rad inspect --delegates` lists Mani's and Oreb's nodes
and not this machine's.

### Gate 26-4: the proof run (a hand)

On the live machine, as the factory's account, each item of the spec's
"Completion", tried, with its refusal or success, into
`/var/mnt/scratch/factory-machine/proof-run.md` with times and no value:
sudo, groups and Nix trust; every key in the home against `admin` on this
machine, `metal-1`, `compute-1` and each guest; the check key and pool key
(no shell, no other command, another client's files unreachable); the door
key (no shell; a verb off the list, a person's verb and a commit not main
refused); the controller's key and token and the App's key unreadable; the
old controller key, from the copy kept in Delivery 13-4, logs in nowhere,
then the copy destroyed (`shred -u`), and the old token refused by the
secrets manager; a new session offered no connector; the tailnet client's
refusals and a file through the outbox; the GitHub login and the
fine-grained token gone (or the run waits on factory-identity, What the plan
waits on); the node a delegate of no personal project; the two root checks
passing; the dotfiles' forwarding off (the operator's `ssh -G` on a device,
carried by the Mayor); the door's journal holding the refusal of Delivery
12-2 before its signature and each request's label; `gc order list` in the
city showing the rotation's order with its next fall; a deploy and a restart
deploy through the door
(Deliveries 17-2 and 23-1 cited, or a fresh plain deploy); the key refused
on both devices (Tasks 20.3 and 20.5 cited); the machine answering as
`weforge` on the tailnet as a tagged guest, its node's alias under the
unchanged DID; weforge-infra's delegates three. Any item that fails stops
the part and goes to the Mayor.

Verify: every item recorded.

### Part 26: weforge-infra, the proof run's record

Repository weforge-infra (as part 1). Built by the dispatched path after
Gate 26-4. Done when the record is merged; the Mayor then checks the
change's completion against it.

**Requirements**

1. The proof run's record holds each completion item with its outcome and
   the statements beside the claim, word for word.

#### Task 26.1: the record

**Covers:** 1

**Files:**
- Create: `docs/evidence/2026-11-factory-machine.md`

**Brief:**

From Gate 26-4's file and the parts' readings: each item of the spec's
"Completion" with how it was tried, when, and its outcome; the route Gate
11-1 recorded; the restart deploys' records; the claim; the six statements
word for word from the spec, the fourth marked struck with the time of Task
20.5, and, where Gate 12-1 failed, the seed check's second step named as a
dependence. No address, value or private key's path.

Verify: `tests/run --quick`.

Commit: subject `Record the factory machine's proof run`.

- [ ] **Step 1: write; run; commit.**

---

## The beads

This planning session makes, at the epic's priority (P2):

- **Rig parts** with `gc weforge-method derive
  docs/superpowers/plans/2026-11-18-factory-machine.md --part <n> --city
  ~/cities/weforge`, in weforge-infra's scope for parts 1, 3, 10, 11, 12, 13,
  14, 15, 17, 19, 23 and 26, in weforge-method's for parts 5 and 22, and in
  weforge-commons' for parts 6 and 21; each an epic labelled
  `factory-machine` and `member:<repository>`. The Mayor re-runs derive at
  the sling, which reuses them.
- **Gates and deliveries** by hand beneath their rig part in its scope, titled
  as their headings, labelled `factory-machine` (deliveries that deploy also
  `deploy`), chained: each gate blocked by the one before, the part's first
  task blocked by its last gate, each delivery blocked by the part's last
  task or the delivery before.
- **The other parts** in the city's scope as children of the change's epic:
  parts 2, 9, 16, 20 and 25 `member:pentaxis93-nix-config`; parts 4 and 18
  `member:pentaxis93-dotfiles`; part 7 `member:weforge-command`; parts 8 and
  24 `member:weforge`; each task a child carrying `factory-machine`, chained
  in plan order.
- No parent or blocking edge across scopes. The build's phase bead names the
  parts; the deploy's phase bead names the deploy deliveries (1-1, 3-2, 11-1,
  11-2, 12-1, 13-1, 15-2, 15-3, 17-2, 23-1).

## The spec's completion, mapped

| The spec's completion item | Where it is shown |
| --- | --- |
| sudo, groups, Nix trust | Delivery 17-3; Gate 26-4 |
| No login as `admin` anywhere with the home's keys | Task 17.3's check; Gate 26-4 |
| The check and pool keys bounded | Delivery 11-3; Gate 26-4 |
| The door key bounded, refusals | Task 12.5's VM test; Gate 26-4 |
| A signed path's change refused unsigned and run once signed; the label journalled | Task 12.12's and 12.13's VM tests; Deliveries 12-2, 13-2; Gate 26-4 |
| The rotation stated with its interval, its task opened when due, its first run part 3's | Tasks 12.14, 24.2; Deliveries 12-3 to 15-4 |
| The controller's credentials unreadable, the old key and token dead | Deliveries 13-4, 13-5, 15-3; Gate 26-4 |
| No connector offered | Task 16.2; Delivery 17-3; Gate 26-4 |
| The tailnet client refuses the account; the outbox delivers | Task 17.1; Delivery 17-3 |
| The GitHub login and token gone | factory-identity's delivery; Gate 26-4 |
| No delegation of a personal project | Gate 26-3 |
| The journals hold no secret | Task 17.3; Gate 26-4 |
| The devices' forwarding off | Part 4; Gate 26-4 |
| A deploy and a restart deploy through the door | Deliveries 17-2, 23-1 |
| The key refused on both devices | Tasks 20.3, 20.5 |
| `weforge` on the tailnet, tagged; the node's alias | Deliveries 3-3, 3-4 |
| weforge-infra's delegates three | Delivery 19-1 |
| The record carries the statements word for word | Task 26.1 |

## Left to the builder

The spec's list: the names of the controller's account, the check account,
the door's program and its unit; the read's bounds; the settle period's
length; how the door waits on its lock; whether the health checks are
renamed in place or made anew (Decision 7 proposes anew); and the wording of
every refusal. Also the name of `formerName` and the mark, the file-sharing
program's name, and the tests' helper names.

## Left to the Mayor

- The sling of each part, in the order above, and the seams of every restart
  of this machine.
- The rename's window (decision 12), on the spec's two conditions.
- Carrying each of the operator's signatures: Deliveries 12-2, 13-2 and
  15-1, and Gate 15-1 (Decision 20), and any later main of weforge-infra that
  changes a signed path, on the door's refusal.
- Carrying each of the operator's acts: Gates 3-1 and 26-2; Deliveries 3-4,
  10-1, 12-4, 12-6, 13-5, 14-1, 15-4, 17-1, 17-4; Tasks 4.3, 18.3, 20.2,
  20.4; an act at Robot's console where the key rotation needs one (Task
  13.1); and
  the standing one, that the operator types no credential into a session on
  this machine's account and forwards no agent to it; and, on each run of
  the credentials' rotation, the new token, the App's new key where the App
  exists, and the signatures its steps need.
- The findings this change files (the spec's "Findings this change files"):
  the account's name, for the change that builds the box's definition
  (decision 10); and the users' statement on the agents' login, owed to the
  release's site and install, in the install's change. The Mayor files both
  in the city's scope when the plan merges.
- The follow-ups this plan leaves (Decisions 12, 16 and 17): a coordinated
  rotation of any passphrase, Borg key or Storage Box key the operator chose
  to re-issue; weforge-method's messages under `src/` that name the machine,
  for the pack's next change of programs; and the machine's name in
  weforge-explorer's, gazette-works', gazette-craft's and weforge-docket's
  current files, each for its repository.
- No deploy between part 14's merge and part 15's, since the held secrets lag
  the declaration until part 15 merges.
- **A question for the operator** (Decision 20): read as the four paths they
  named, the signature holds the declarations of who holds `admin`, who
  decrypts, and what the door is and may do, but not the programs the door
  runs with the controller's key, their build inputs, or this machine's own
  definition, which most of weforge-infra's changes touch. The spec's first
  statement now says so. The Mayor carries this to the operator, through the
  liaison, before part 12 is slung: they may keep the narrow set, widen it
  at the cost of a signature on most changes, or choose otherwise; a widening
  re-pours Task 12.12's list and Decision 20, and adds a signature task
  wherever the door first runs a change to the wider set.

## The review's round

One review on Opus, by a fresh reader given the spec, this plan, its
charge, CONTRIBUTING's planning sections, the derive program, a plan of the
same form and the code of every repository, read only. It found five
blocking problems and eleven improvements; each was checked against the code
before it was taken, and all were taken.

The blocking five: removing a recipient with `sops updatekeys` keeps each
file's data key, so the old key with history would still read later
values (Task 13.2 now rotates data keys, Decision 15); a reconcile that
removes the old recipient while decrypting with it fails at its next read,
and a `compute-1` deploy that removes the key it confirms with rolls back
(the old key now leaves the home after the door is proven with the new one,
Delivery 13-4, and parts 14 and 15 run through the door, the re-issue riding
on them by a declared generation, Task 13.3 and Decision 12); the door's
fetch key, its own key and the controller's key path were unbuildable as
written (Task 12.5 now mints both keys as secrets of this guest, gives the
controller's account a real shell reached only by its forced command, and
passes the key's path, and the door's first `version` is read in Delivery
13-3); part 5's edits under `src/` would have held the pack's pin (Decision
16); and the re-issue's two merges in one part (folded into parts 14 and 15).

The improvements taken: the machine's two root checks no longer gate the
restart deploy's confirmation, the journal check reads only units that
handle a secret by their trusted unit field, and the home's keys are read
as the account with no link followed (Task 17.3); the rename's reverse
branch acts only on a dataset whose own name is undeclared, and the mark is
cleared after part 10 (Task 1.2, Delivery 10-2); the door checks a
`public-key` name against the machine's declared secrets and takes the
seed's publish version only from the merged record (Task 12.1); Task 17.2
holds that the door's tools carry `bws` instead of adding it; Gate 11-1
edits a scratch copy of the store's builder, and the check account's policy
admits Task 11.6's second forced line; the refresh fetches
pentaxis93-nix-config and leaves the lock file clean (Task 18.2); part 1's
deploy route is the guard's to decide (Delivery 1-1); the repositories
outside the spec's table that name the machine are follow-ups (Decision 17);
part 13 no longer waits on the operator's re-issue decision or the token;
the form's text, the dotfiles' commit style and Decision 2's reason are
corrected; Gate 12-1 runs the real `check-seed`; the tailnet refusal is
tried with the current name; old copies are found by content; and the old
key's and token's paths are no longer named.

A second review on Opus, by a fresh reader, read the spec's amendments and
the plan level with them. It found the amendments taken in faithfully, and
six blocking problems and nine improvements in their working, each checked
against the code and taken. The blocking six: the first run's signers came
from the commit itself, so a change could name its own signer (the signers
are now a file the operator places in the controller's account, Delivery
12-2); the recipients are rendered from every machine's public key, so a
swapped host key changed who decrypts without a signed path (those keys are
signed paths, and the door refuses a reconcile whose rendered rules differ
from the committed ones, Task 12.12); the door's own code, read as its
program, leaves the programs it runs and this machine's definition
unsigned, which the first statement had claimed more than (the spec's
statement now says what the signature holds, Decision 20 keeps the
operator's four paths, and the question goes to the operator through the
Mayor before part 12); that a device's tag reaches the door was unproven
(Gate 12-2, and Task 12.3's refspec); the signature tasks were read with a
verb that does not fetch, on a commit that may not be main (they now provoke
the refusal with `verify` and sign the commit it names); and the controller
key's later rotations had no safe switch, with the pool account unable to
hold two keys (the door offers both keys while one is replaced, the
accounts admit two during a rotation, and Task 12.14 writes each
credential's sequence). Of the improvements: the lock-free verbs run from
the last accepted commit, apart from the reset clone; the label is exempt
from the plain-word rule, has no leading dash and reaches the journal by
journald's own protocol; the rotation's order is an exec order and the only
place its interval is declared; the named acts are read from their own file;
the operator reads each change on a device and pushes only its tag; the
Mayor's guidance and ADR 0034 name the signature; and the spec's parts 3 and
7 and decision 20 are re-poured.
