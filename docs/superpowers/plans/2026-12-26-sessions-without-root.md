# No session can become root on Babbie: implementation plan

Date: 2026-12-26. Status: written by a hand the Mayor charged on 2026-12-26.
Slug: `factory-machine`. Home: pentaxis93-nix-config, with parts in
weforge-infra, weforge-method, and the operator's two private repositories
sigil-workings and weforge-internal.

**Spec:** `docs/superpowers/specs/2026-11-18-factory-machine-design.md`
(pentaxis93-nix-config).

> **For agentic workers:** the parts in weforge-infra and weforge-method are
> rig parts, built by the dispatched path from what `gc weforge-method derive`
> makes of this plan. The others are a hand's, charged by the Mayor. "How the
> parts are built" in `2026-11-18-factory-machine.md` holds here too. Steps use
> checkbox (`- [ ]`) syntax.

**Goal:** no session of the account `pentaxis93` can become root by any way
that stays on Babbie, the city goes on starting, checking, deploying and
looking after itself with no person in the loop, and a check fails if a way
comes back.

**Architecture:** two acts that sessions use root for today become services of
root's, each doing that one thing when asked. Once their callers use them, the
account leaves the groups and the trust that make it root, and Babbie's
administrator account stops admitting the key that lies with the sessions. The
key register already works out which accounts can become root, and excuses only
the sessions' account; that excuse goes, and is the check.

**Tech stack:** NixOS modules, systemd socket units, the key register
(`os/register`) of weforge-infra, NixOS VM tests.

---

## What this answers

The first plan was re-cut on 2026-12-22, when Babbie was to end, and the tasks
that take root from its account were left out. Babbie stays: it is WeForge's
hosting (weforge-commons ADR 0057). On 2026-12-26 the claim was wanted for it
after all. This plan replaces Gate 3-2, Tasks 12.10, 16.1, 16.3, 16.4, 16.7,
17.1 and 17.4, and Delivery 17-3 of `2026-11-18-factory-machine.md`. Nothing
else of the first plan comes back. The spec's intent also speaks of a renamed
machine, a door and an account without keys; where it does, this plan's goal
governs.

## What this alone gives, and what it does not

**It gives:** no way from a session to root that stays on Babbie. A script gone
wrong, a loop, or a program run by a session can no longer change the running
system, read what root keeps from the account (the keys of the Gemini gate and
of the GitHub App among them), or write the operator's book archives.

**It does not give**, until `key-place` is done: safety from a session that
means harm. The key that administers the other machines lies with the sessions.
With it a session can log into metal-1 and reach Babbie's root from there, or
deploy a system of its own making, and it can decrypt the secrets that
weforge-infra deploys to Babbie. So what root keeps from the account is safe
from accident, and not yet from intent. The operator's condition for letting the
App reach a repository of theirs is met only by this plan and `key-place`
together.

**Left open, with its cost:** the operator sometimes runs, as administrator, a
script that a session wrote. Whoever runs it is the guard. Closing that would
mean that no session prepares an act for the operator, which costs them more
time than the gap is worth. The scripts are reviewed before they are asked for,
as today.

## What was found on the live machine

Read on 2026-12-26. The journal reached back to 2026-12-14.

### The ways to root

| Way | What uses it today | What becomes of it |
| --- | --- | --- |
| `sudo`, without a password, by the group `wheel` | The acts in the next table. No unit and no program of the city's | Goes (Task 32.1) |
| Trust by the Nix daemon | Nothing found. Checks build in metal-1's store, the daemon's builder and caches are set machine-wide, and the settings that commands pass, `max-jobs` and an empty `builders`, are ones Nix takes from any account | Goes (Task 32.1) |
| `admin` on Babbie admits the key that administers the machines, so a session can log in from Babbie to Babbie. The bead for this work did not name this way | `bin/ops verify`, which runs a network probe inside each guest: five logins in the fortnight | Goes (Part 33). `verify` probes from Babbie itself without logging in |
| The group `kvm` | Nothing | It gives no root, and nothing else: the device is open to every account. The group goes with the others, for a plain rule |
| By metal-1 | The city's deploys | `key-place`'s |

Looked at and found to give nothing: the setuid programs (NixOS's usual ones),
the container socket of root's (its group is empty), root's password (locked),
polkit (not running), the forwarding of SSH agents (off), and the sockets of
the Gemini gate and the GitHub sender (each runs as an account of its own).

### What sessions do as root

| Act | How often | What becomes of it |
| --- | --- | --- |
| Send a file to the operator's phone | About 70 | A service of root's that sends what it is given to that one device (Task 27.1) |
| Take the files the operator sent from their phone | 4 | The same (Task 27.1) |
| Import an arrival into the gold reference | 1 | A service of root's that runs the same program, which takes no arguments (Task 27.2) |
| Ask Tailscale for its status | 22 | Needs no root |
| Hold or release a GitHub mirror, as the operations guide says | 0 | By `ssh admin@babbie` from a workstation (Task 33.3) |
| Tries and readings of other sessions | About 10 | Go. What a session needs to try as root, it tries in a VM |

The operator's own procedure for adding a book logs in as `admin` from a
workstation. It was most of the journal's `sudo` lines, and it does not change.

Two easier ways were turned down. Making the account Tailscale's operator would
let it switch on Tailscale's own SSH server, which is root again. A `sudo` rule
for one command keeps `sudo` in the account's hands, and the rule must then
match every argument safely; a socket has no arguments.

### Root's units that touch the account's files

| Unit | Why the account cannot steer it to root |
| --- | --- |
| The backup's copies and the backup | They read, and write only where the account cannot |
| The GitHub mirrors' first step | It runs as the storage's owner, who can gain nothing by it |
| The health check | It asks the account's service manager as the account, and may gain no privilege |
| The local paths and their mounts | They run before any process of the account's, and refuse a path that is not where it should be |
| The home's activation and the second node | They run as the account |
| The import | It reads the repository and the arrivals as the account |
| systemd's directory rules under the home | See "What the trial showed" |

So none needs a change.

### What the trial showed

On 2026-12-26 this repository's own VM check ran on NixOS 26.11, before that
release reached main, with the account out of `wheel` and `kvm` and out of the
daemon's trust.

- `sudo` refuses the account, and says of it, asked by root, "is not allowed to
  run sudo". Its tries to restart a unit of root's, to start one, to mount, and
  to start a process as root through systemd are all denied.
- Nix says the account is not trusted. A build still works, and the store
  answers. A setting that only a trusted user may pass is dropped with a warning
  and no error, so a command that needs one would show it only by its result.
- With a link to `/etc` planted where a rule of systemd's expects a directory
  under the home, systemd refuses the path as unsafe and makes nothing there.

With the lines that assert those rights turned round, the rest of the check
passes.

## The order

| Step | What changes on Babbie | If it goes wrong |
| --- | --- | --- |
| Part 27, then 28 and its deploy | The two services arrive. Root stays as it is | Nothing depended on them yet |
| Parts 29 to 31 | The callers use the services | Revert the caller: `sudo` still works |
| Part 32, then 33 and its deploy | Root goes | As below |

Each deploy restarts Babbie, by the city's own `bin/deploy --restart`. The
first can ride any restart that is coming anyway. The second should be alone in
its deploy, so that a rollback says what caused it.

**How the second is put back.**

1. If the city does not come back, nobody acts. Babbie must report within 756
   seconds that it runs the new system, that its health check has passed in
   this boot, and that the city and SSH are up. Otherwise metal-1 starts the
   earlier system by itself.
2. If something fails later, the city reverts the bump on main and deploys
   again. That needs no root on Babbie: the deploy goes to metal-1. The test
   `restart-deploy` already runs it from an account with no root.
3. If the city itself cannot, the operator deploys the earlier commit from Oreb
   or Mani, or repairs Babbie with `ssh admin@babbie`. Their keys are untouched
   throughout.

**What the operator does by hand: nothing.** No file here is one that the
restart's policy check protects. What changes for them is one habit: `sudo` no
longer works in a session or a shell on Babbie's working account, from any
device. Root is `ssh admin@babbie` from Oreb or Mani. The liaison tells them
before the second deploy.

## The check

weforge-infra's `register-policy` check holds that no account which can become
root admits any key, "the seat apart". The seat is the sessions' account. Part
33 takes the excuse out, so the check fails when the account is given `wheel`,
`sudo` for any command or the daemon's trust again, or when Babbie's `admin`
admits a key that lies on Babbie. It is in `tests/run --quick`, which every
change to weforge-infra passes before its merge, a bump of this repository among
them.

The register does not see `sudo` for one named command, nor a free line of text
in `sudo`'s or Nix's configuration. The VM test `guest-babbie` does, since it
asks the running system: may this account use `sudo` at all, and does the daemon
trust it. It is in the full `tests/run`, which passes before every deploy.

The check guards against a mistake, not against a session that means harm,
which could change the check too. That is for the place that approves deploys,
in `key-place`.

## What must agree

- **NixOS 26.11** is on main. It left the account's rights in
  `modules/common.nix` as they were, and gave the VM check a login over SSH that
  ends in `sudo -n true`, with a comment that the login reaches root. Task 32.1
  turns both round.
- **`key-place`** moves the key off Babbie. Then no key that lies with the
  sessions is left for `admin` to refuse, and Part 33's exception can go. Until
  then `keys/operators.json` calls that key administrator on every machine,
  Babbie included. The file is protected, so the words wait for `key-place`,
  which changes them anyway.

## Global constraints

- These repositories' stores, mail and patches are public, and this one's files
  are. Nothing public names the operator's phone by its device name.
- A heavy check runs under the lock that the city's documents name.
- Nothing is tried as root on Babbie. What must be tried is tried in a VM.
- No attribution lines in commits. No em-dashes.

## The parts

### Part 27: pentaxis93-nix-config, root's two services

A hand's. It adds the two services and takes nothing away. Done when merged.

**Waits on:** nothing

**Requirements**

1. The account can send bytes under a name to the operator's phone, and take the
   files waiting from it, without root. It cannot choose the device, change
   anything else of Tailscale's, or have root open a path it names.
2. The account can start the gold reference's import without root, and gives it
   nothing.

#### Task 27.1: files to and from the operator's phone

**Covers:** 1

**Brief:**

A command on the system's path, `phone-file`, with two forms:

- `phone-file send <name>` sends its standard input to the phone under that
  name. It exits 0 only if Taildrop's send did, and otherwise prints
  Taildrop's own message. A send that takes more than two minutes is stopped.
- `phone-file take <directory>` puts the files waiting from the operator's
  devices into that directory, and prints their names. With none waiting it
  prints nothing and exits 0.

It talks to a service of root's over a socket that only the account may open.
The service calls Tailscale with a name and a stream, or with a private
directory of its own; it opens no path that the caller gives, and refuses a
name that is empty, holds a slash or a control character, or would be read as
an option. weforge-infra supplies the device as `pentaxis93.phone`, which has no
default, as the node's addresses have none; the fixture and the README gain it.
If the connection breaks during a take, the file is sent again from the phone,
which still has it.

Verify: `tests/run --check weforge`, where a stand-in for Tailscale records its
calls: a send arrives whole under its name, a failed send exits with an error,
each refused name reaches no call, a take delivers two files, and another
account cannot open the socket.

- [ ] **Step 1: write the VM check's lines; see them fail.**
- [ ] **Step 2: write the service, the command and the README's lines; see them
  pass; commit.**

#### Task 27.2: the import, asked for

**Covers:** 2

**Brief:**

A service of root's runs `gold-reference-import` when the account opens its
socket. It reads nothing from the caller and writes back what the program prints
and whether it succeeded. A command on the system's path,
`gold-reference-import-ask`, takes no arguments, opens the socket, prints what
comes and exits as the program did. It carries its own socket client, since the
module puts none on the path. The program does not change. The README's "The
import" gives a session this command, and keeps the operator's `ssh
admin@weforge sudo -n gold-reference-import`.

Verify: `tests/run --check weforge gold-reference-import`: the account runs the
command in the VM and gets the import's outcome, once a success and once a
failure, and another account cannot open the socket.

- [ ] **Step 1: write the VM check's lines; see them fail.**
- [ ] **Step 2: write the service and the README's lines; see them pass;
  commit.**

### Part 28: weforge-infra, the services on Babbie

It takes Part 27's commit and names the phone. Done when Babbie runs it and
Delivery 28-1's three commands have succeeded.

**Waits on:** Part 27 merged

**Requirements**

1. Babbie runs the two services, with the operator's phone as the device.

#### Task 28.1: the bump and the device

**Covers:** 1

**Brief:**

Bump `pentaxis93-nix-config` to Part 27's merge. Declare `pentaxis93.phone` for
Babbie; weforge-internal's `operations/packet-target.md` names the device.
Neither the commit's message nor the patch's text says it, since the forge's
records of a patch are read more widely than this repository.

Verify: `tests/run --quick`, and `tests/run --check guest-babbie`.

### Delivery 28-1: Babbie restarted (a hand)

`bin/deploy --restart`, alone or with a restart that is due anyway. Then, as the
account: `phone-file send` a small file, `phone-file take`, and an import. The
last two succeed with nothing waiting, so nobody is asked to send anything. The
import runs while `incoming` is empty, since one that finds every kept file in
the archive empties it.

### Part 29: weforge-method, the design desk's send

One line of a skill. Done when merged. Until then the line it replaces still
works.

**Waits on:** nothing

**Requirements**

1. The skill sends a packet as the city's own documents say, and names no
   program and no device.

#### Task 29.1: the line

**Covers:** 1

**Brief:**

`skills/design-desk/SKILL.md`, where the packet goes to the operator's phone,
gives Tailscale's command and points to the city's `AGENTS.md` for the device.
It points there for the whole command instead, since another city has another
way, and keeps the ban on writing the device's name in public text.

Verify: `tests/run --quick`.

### Part 30: sigil-workings, the keeper's send

A hand's. Done when merged.

**Waits on:** Part 28 closed

**Requirements**

1. The keeper sends a song and its lyrics with `phone-file send`, and neither
   runs `sudo` nor names the device.

#### Task 30.1: the keeper

**Covers:** 1

**Brief:**

`.agents/plugins/keeper/send.mjs` runs `sudo`, a timeout and Tailscale around
each file. It runs `phone-file send <name>` with the bytes on standard input,
and the timeout goes, since the service holds one. What it does before the send,
and its rule that the exit status alone says whether a file went, stay. The
README and the settings that name the device or `sudo` follow.

Verify: the plugin's tests, with a stand-in for `phone-file`; then one song sent
to the phone.

### Part 31: weforge-internal, the packet's send

A hand's, with Part 30. Done when merged.

**Waits on:** Part 28 closed

**Requirements**

1. The document that says how a file goes to the operator's phone gives
   `phone-file send` and `phone-file take`.

#### Task 31.1: the document

**Covers:** 1

**Brief:**

`operations/packet-target.md` gives the two commands in place of Tailscale's. The
city's `AGENTS.md`, which points to it, and the liaison's notes on taking a file
are read, and follow where they name `sudo`.

Verify: the two commands as the document gives them, run on Babbie, whether or
not a file is waiting.

### Part 32: pentaxis93-nix-config, the account without root

A hand's. Done when merged.

**Waits on:** Part 29 closed, Part 30 closed, Part 31 closed

**Requirements**

1. The account is in neither `wheel` nor `kvm`, Nix does not trust it, and the
   module sets no `sudo` policy.

#### Task 32.1: the groups, the trust and the check

**Covers:** 1

**Files:**
- Modify: `modules/common.nix`, `checks/weforge.nix`, `README.md`

**Brief:**

In `modules/common.nix`, take `wheel` and `kvm` from the account's groups, the
account from `trusted-users`, and the line `security.sudo.wheelNeedsPassword`.
weforge-infra sets that line for `admin` itself. In `checks/weforge.nix`, turn
round each line that asserts these, among them the SSH login that ends in
`sudo -n true`, and its comment. Ask `sudo` as root, `sudo -l -U pentaxis93`,
and ask the daemon as the account, `nix store info --json`. The README says
that no session can change the archives, without "until factory-machine's
lockdown".

Verify: `tests/run`.

- [ ] **Step 1: turn the check's lines round; see them fail.**
- [ ] **Step 2: change the module and the texts; see them pass; commit.**

### Part 33: weforge-infra, root closed on Babbie

It closes the last way, makes the register hold it, and takes Part 32's commit.
Done when Babbie runs it and the proof is recorded.

**Waits on:** Part 32 merged

**Requirements**

1. Babbie's `admin` admits the authority file's keys except those of its
   controllers, which lie on Babbie. Every other machine's `admin` is unchanged.
2. `bin/ops verify`, run on Babbie, still probes from every guest.
3. `register-policy` fails if the sessions' account can become root on Babbie, or
   if Babbie's `admin` admits a controller's key.
4. `guest-babbie` shows, on a running Babbie, that the account may not use
   `sudo` and is not trusted by Nix.
5. The guides say how root is reached on Babbie now.

#### Task 33.1: Babbie's administrators, and verify

**Covers:** 1, 2

**Files:**
- Modify: `os/guest/babbie/default.nix`, `os/checks.nix` ("admin holds every
  operator key"), `os/register/checks.nix` (`adminOnlyAuthority`),
  `os/register/checks-test.nix`, `tests/city-ssh-admissions.nix`,
  `ops/src/cmd/verify.rs`, `docs/keys.md`

**Brief:**

`os/lib/authority.nix` already lists the controllers. Babbie's `admin` admits
the authority's lines without theirs. The three checks that hold every machine's
`admin` to the authority's lines learn the one difference: on the register's
seat, no controller. `os/mixin/admin.nix`, `os/lib/authority.nix` and
`keys/operators.json` are protected and need no change.

`verify` enters each guest as `admin` to run `nc`. For the guest it is running
on, it runs `nc` directly.

Verify: `tests/run --quick`. `checks-test.nix` holds a register whose seat's
`admin` admits a controller, and one whose seat's `admin` lacks a token's key,
and each is a violation.

#### Task 33.2: the register's excuse goes

**Covers:** 3, 4

**Files:**
- Modify: the lock (Part 32's merge), `os/register/checks.nix`,
  `os/register/default.nix`, their tests, `tests/nixos/guest-babbie.nix`,
  `docs/keys.md`

**Brief:**

`noOtherPrivilegedAdmission` looks at every account but `admin`, the seat
included; `jobsAreHeld` goes on excusing the seat. `privileged` also counts an
account in `podman`, whose socket is root's. The bump and the rule are one
commit, since the rule fails before the bump. The page's sentence that the
account can become root goes by itself.

`guest-babbie` asks requirement 4's two questions: of `sudo`, as root, with
`sudo -l -U pentaxis93`, whose answer must be "is not allowed to run sudo"; of
the daemon, as the account, whose answer must be `"trusted":false`. The test's
own `sudo weforge-restore begin` as the account can no longer reach the guard it
is there for, so root runs that line inside `user-1000.slice`, and the refusal it
expects stays.

Verify: `tests/run --quick`, and `tests/run --check guest-babbie restart-deploy`.
The register's tests hold a seat in `wheel`, one that Nix trusts and one in
`podman`, and each is a violation.

#### Task 33.3: the guides

**Covers:** 5

**Files:**
- Modify: `docs/operations.md`, `keys/outside.json`, `docs/keys.md`

**Brief:**

The guide's commands with `sudo` on Babbie, such as the mirrors' hold and
release, are run by `ssh admin@babbie` from a workstation. The Gemini gate's
section says that no session on Babbie can read the key by way of Babbie's root.
`operator prove`, a restore of Babbie, and whatever else logs into Babbie with
the controller's key say that they run from a workstation. The entries of
`keys/outside.json` that say the seat reaches root on Babbie say by which way it
still does: metal-1.

Verify: `tests/run --quick`.

### Delivery 33-1: Babbie restarted without root (a hand)

The liaison has told the operator about `sudo`. Then `bin/deploy --restart`, with
nothing else in it. Metal-1 confirms or rolls back.

### Delivery 33-2: the proof on the live machine (a hand)

As the account on Babbie: `/run/wrappers/bin/sudo -n true` fails; `nix store
info --json` does not say trusted; `ssh admin@localhost` with the controller's
key is refused. Then the city's own round: a file to the phone, `tests/run
--quick` in weforge-infra, `bin/ops verify`, a session started by the city, and
the next restart deploy or its `--prepare`, which shows that step 2 of putting
back works. The outputs go on the bead, and the change is closed with them.
