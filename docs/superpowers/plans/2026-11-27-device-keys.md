# device-keys: implementation plan

Date: 2026-11-27. Status: planned by the hand the Mayor charged on
2026-11-27, from the approved spec, and revised from its review
([The review's round](#the-reviews-round)).
Slug: `device-keys`.
Home: pentaxis93-nix-config, with parts in escapewheel.org, the operator's
dotfiles, weforge-infra and weforge-method.

**Spec:** `docs/superpowers/specs/2026-11-27-device-keys-design.md` (pentaxis93-nix-config), cited as "the spec".

> **For agentic workers:** REQUIRED SUB-SKILL: use
> superpowers:subagent-driven-development (recommended) or
> superpowers:executing-plans to carry a part task by task. Each part is in
> the form `gc weforge-method derive` reads. derive carries a task's section
> as its bead's brief without its `- [ ]` lines, so each checkbox line is a
> one-line title and its instruction follows on lines of its own.

**Goal:** the sealing on Oreb and the second copy on Mani are each run by
the workstation, which calls Babbie with a key that opens one program in an
account that holds nothing; Babbie connects to no workstation.

**Architecture:** one NixOS module in pentaxis93-nix-config declares, for
each device task, an account, an authorized-keys line and an exchange
directory of two folders. The sealing's program lives there; the second
copy's lives in weforge-infra's ops crate beside the service that shares its
files. The operator's dotfiles carry one small crate of two device programs,
`seal` for Oreb and `second-copy` for Mani, and the one form of their call.
escapewheel.org's sitting script gains an unattended form that `seal` runs,
and its routine checks the face before keeping it.

**Tech Stack:** NixOS modules, `systemd-tmpfiles`, OpenSSH forced commands,
the NixOS VM test; Rust 1.95 (`buildRustPackage`) for the sealing's program
and weforge-infra's ops crate; Rust on the workstations' stable toolchain,
with no dependency, for the two device programs; chezmoi templates and a
systemd user timer; POSIX sh for the sitting script; Radicle for every
patch. Languages follow weforge-commons' ADR 0014: every program this change
writes is Rust. The sitting script is an existing POSIX sh program of
escapewheel.org's sitting kit, which this change extends in its own
language and does not choose; [Decision 9](#9-the-languages) says why, and
names it for the Mayor.

---

## The order

The spec's two parts are the two tasks, the sealing and the second copy.
This plan's five parts are one per repository, as derive reads them, and
each task says which of the two it serves. A part's tasks form one chain.
The order across parts is this, and the Mayor holds it:

1. **At once, with nothing built:** the operator's line on Oreb
   (Task 3.5), which makes the sealing's key and sends its public half.
2. **In parallel:** Part 1 to its open patch (Tasks 1.1 to 1.4), Part 2 to
   its open patch (2.1 to 2.5), Part 3 merged (3.1 to 3.4), Part 4 merged
   (4.1 to 4.5), Part 5 merged (5.1). The contracts between them are fixed
   by [the decisions](#decisions-this-plan-makes), so no part waits on
   another's code. Task 4.3 alone waits on Task 3.4's merge, for its pin.
3. **Oreb's key:** Task 3.6 (the public half committed), then Task 4.6
   (weforge-infra's pin moves to it).
4. **The first deploy:** Task 4.7, with Part 1's and Part 2's patches open
   and reviewed and not yet merged.
5. **After it:** Part 1's and Part 2's patches merge and the kit is packed
   (Tasks 1.5 and 2.6); then Task 2.7, the operator's visit at Oreb; then
   Task 4.8, the proof.
6. **At Mani's return:** Task 2.8 (the operator at Mani), Task 3.7 (Mani's
   public half), Task 4.9 (the pin), Task 4.10 (the deploy), Task 4.11 (the
   proof).

Two things fix this order. Every deploy of this change restarts Babbie
([Decision 8](#8-every-deploy-restarts-babbie)), so the work is gathered
into two deploys. And the new `seal` replaces the command the operator
seals with today, so it reaches Oreb only when Babbie's side answers it:
Part 1's and Part 2's patches stay open until the first deploy is done. An
apply of the dotfiles on Oreb before then would change nothing of the
sealing. Until Task 2.7 the daily sealing goes on by today's route, the one
pasted line of escapewheel.org's sitting steps, which the deploy does not
touch.

## Global Constraints

- **Nothing private in public text.** A plan, a patch, a bead and a mail
  name the operator's own record only so, and never its tool, its ids or
  its address. No face's name that is not yet published goes into a commit
  of this change; tests use made-up names.
- **No key leaves its device.** No task copies, prints or commits a private
  half. The fixture key of the checks is a test key made for the check.
- **Each repository's own rules govern its part**: its checks, its route
  and its language of prose. escapewheel.org's site is in American English.
- **weforge-infra's checks** run only through `tests/run`, one Nix command
  at a time, with `free -m` read first and nothing started below 1 GiB
  available. Until the Mayor says the windows of main-call-cost are done,
  no weforge-infra test runs, quick ones included, and nothing heavy runs
  on Babbie.
- **A part's deploy tasks carry the label `deploy`.** A deploy that
  restarts Babbie is the Mayor's to schedule and the operator's hand, as
  weforge-infra's `docs/operations.md` ("Deploy and roll back") has it.
- **The operator's acts** are carried by the Mayor through the liaison. A
  task that is the operator's gives the exact lines to paste, and a session
  never runs them on a workstation.
- **Commit often**, each commit one step that passes its own tests.

## Review Focus

- The exact forms shared across repositories: the words, the files, the
  name's rule, the two output lines of the unattended form, the report's
  line. Each is stated once in the decisions and must read the same in
  every part.
- derive's form: each part's heading, `**Requirements**`, each task's
  `**Covers:**` and `Verify:`.
- The order: that nothing in it leaves the operator without a way to seal,
  and that no key is admitted before its line's check exists.
- That no step has a session act on a workstation.

## What the plan established

Read on 2026-11-27, with no test or build run.

- **weforge-infra restarts a changed guest.** `docs/operations.md`: "Changes
  to the guest configuration restart it; an unchanged deployment leaves it
  running." A new account, a new line and a changed service each change
  Babbie's configuration. `bin/deploy` refuses such a deploy from inside the
  guest, so it runs on a workstation by the operator's hand.
- **Babbie's `/var` is its state share**: it persists across a restart, and
  only the operator's home is backed up. `/var/lib` so keeps the exchange
  directories and backs none of them up, which suits files that are in
  passage.
- **No check here connects to the VM's own sshd.** The module's check adds
  that pattern, with a test key of its own.
- **The dotfiles** have no contributor text. Their tests are zsh and Python
  files run by hand, some against stand-in programs first on `PATH`. A file
  is made to exist on one host by a template that renders nothing
  elsewhere. Their one timer is hourly; nothing pins a host key or makes a
  key. Their Radicle identity has three delegates, Mani, Oreb and Babbie,
  with a threshold of one, so applying them is the act that carries trust.
  The workstations hold the stable Rust toolchain
  (`run_install-rust-toolchain.sh.tmpl`).
- **The sitting script** (`tools/sitting.sh`, 434 lines) writes everything a
  person reads to a copy of stderr and nothing to stdout, reads its answers
  from a copy of stdin, and exits 0, 1, 2 or 130. Its 20 tests run it
  against a stand-in `adb`. Two of them test the one pasted line by reading
  it out of `docs/sitting-steps.md`, so the steps and those tests change
  together.
- **The routine for a new entry** (`docs/new-entry.md`) checks an entry's
  facts of form against the face's code by the session reading, with no
  tool, in its section 6, after the face is kept in section 4. `unpack`
  already refuses a face whose code is a kept face's.
- **The second-node service** (`ops/src/second_node.rs`) reaches Mani in one
  place, `World::second`, and reads Mani's answer with `parse_held`: one
  line for each repository, `rad:<rid> <kept|added|failed> <yes|no>
  <yes|no> <oid|->`. Its gaps are sentences, its tolerance is a file of
  first-seen times, and its checks are in-file tests, `ops/tests/`, a
  subtest of `tests/nixos/guest-babbie.nix` and a policy check in
  `os/checks.nix`.
- **The texts that read "or by a narrow key once one exists"** are in this
  repository (factory-machine's spec, three places, and its plan, three),
  weforge-infra (`AGENTS.md` twice, `docs/bootstrap.md`,
  `docs/operations.md` three times, `docs/recovery.md`), weforge-method
  (`docs/delivery.md`) and escapewheel.org (`docs/sitting-steps.md` and
  face-code's design).

## Decisions this plan makes

Each settles a point the spec left to the plan, or fixes a form that two
repositories share. A part's tasks cite them by number.

### 1. The sealing's limits

One archive is at most 64 MiB (67108864 bytes). The largest archive of one
face so far is 10 MB, and one of several faces was 22 MB. At most 8
archives wait in the inward folder, those being taken counted among them;
a ninth `send` is refused until a session has taken some. Two sends at the
same moment can pass the count together, so the folder may briefly hold
one or two more.

### 2. The face's name

A name is valid when all of these hold. It has 1 to 64 characters. Each is
a Unicode letter or digit, a space, or one of `& ' - . , ! ? ( ) : +`. At
least one is an ASCII letter or digit, since the kit makes a face's file
name from those. It does not start with `-` or a space, does not end with a
space, and does not contain `..`. So it holds no path separator and no
control character, and "Salt & Void" is valid. Both sides test the same
vectors:

| Name | Valid |
|---|---|
| `Salt & Void` | yes |
| `Cupel` | yes |
| `Tide Basin` | yes |
| `Étoile No. 5` | yes |
| the empty name | no |
| `!!!` | no |
| `Ω` | no |
| `-rf` | no |
| `a/b` | no |
| `a\b` | no |
| `..` | no |
| `up..down` | no |
| ` lead` | no |
| `trail ` | no |
| `two` + newline + `lines` | no |
| `tab` + tab + `bed` | no |
| `$(id)` | no |
| 65 letters | no |

### 3. The second copy's limits

One answer of `wants` holds at most 500 repositories. One report to `holds`
is at most 1 MiB.

### 4. The unattended form of the sitting script

`sh tools/sitting.sh <directory> --face -- <name>`. With one argument the
script is the interactive form it is today.

- It never reads its input and asks nothing.
- The watch's address is the remembered one
  (`~/.local/state/face-code/watch-address`). If that does not connect, it
  looks the port up by mDNS on the same host. If that fails too, or no
  address is remembered, it stops with status 4. Step 1c of the sitting
  steps writes the address there once, at the pairing.
- It copies only when exactly one Watch Face Push package is listed, and
  otherwise stops with status 3 and keeps no package.
- On success it writes exactly two lines to stdout and exits 0:
  `archive <absolute path of the tar>` and `sha256 <64 hex digits>`.
  Everything a person reads still goes to stderr.
- Its statuses: 0 copied; 1 as today; 2 usage, or a name that makes no
  slug; 3 not exactly one face listed; 4 the watch was not found; 130
  interrupted. An older kit answers the new arguments with status 2.

### 5. The interactive form stays in the script

The script keeps its interactive form and its tests, since the unattended
form shares its steps and they prove the route. Nothing reaches it after
this change: `seal` runs the unattended form, and the steps describe only
`seal`. Removing it is left for the Mayor ([What the Mayor acts
on](#what-the-mayor-acts-on)).

### 6. The words

escapewheel.org's file names, the kit's name and an archive's folder keep
"sitting" (`tools/sitting.sh`, `docs/sitting-steps.md`,
`face-code-sitting-kit.tar`, `sitting-<stamp>`): tests, the kit's install
and `send`'s check of an archive read those names. The rewritten texts call
the act the sealing and say once that the script and the kit keep the older
word. A renaming is left for the Mayor.

### 7. The exchange directories

`/var/lib/device-tasks/<task>` on Babbie, made by the module:

| Path | Owner, group, mode | Who writes | Who reads |
|---|---|---|---|
| `/var/lib/device-tasks` | `root`, `root`, 0755 | nobody | all |
| `<task>` | `pentaxis93`, `<task>`, 0750 | nobody | both |
| `<task>/out` | `pentaxis93`, `<task>`, 2750 | Babbie's side | the task's account |
| `<task>/in` | `<task>`, `<task>`, 2770 | the task's account | Babbie's side, which also clears it |

Babbie's side is the account `pentaxis93`: the sessions, and the
second-node service. It is a member of each task's group, which is how it
reads and clears `in`. The task's account is in no group but its own. Both
folders pass their group on to what is made in them, so a file Babbie's
side writes in `out` belongs to the task's group. Each side writes its
files with mode 0640, so that the other reads them whatever the writer's
umask is.

### 8. Every deploy restarts Babbie

Established above. The plan has two deploys, Tasks 4.7 and 4.10, each
labelled `deploy`. The Mayor may let either ride another restart deploy
that is already scheduled.

### 9. The languages

The sealing's program on Babbie and both device programs are Rust, by
ADR 0014: each decides something, and the name's rule and the archive's
check are where this design's safety sits, so they are tested code. The
device crate has no dependency and is built on the workstation when the
dotfiles are applied, with the stable toolchain the dotfiles already
install. The second copy's program joins weforge-infra's ops crate.

The sitting script is POSIX sh, written for face-code, and runs on a
computer where the kit installs nothing. The unattended form is added to it
in that language. ADR 0014 asks that another language be raised with the
operator before its code is written. This plan does not choose the script's
language, and names the point for the Mayor, who knows whether face-code
raised it.

### 10. The addresses

A line's `from=` holds the device's tailnet IPv4 and IPv6 addresses, both,
since the device's call may use either. A session on Babbie reads them with
`tailscale ip -4 <device>` and `tailscale ip -6 <device>`.

### 11. The files and the words

The sealing, account `sealing`:

- `out/due`: one line, the due face's name, written by a session as
  `out/due.next` with mode 0640 and renamed. Absent when no face is due.
- `in/sealing-<UTC stamp>-<first 12 hex of the SHA-256>.tar`: one archive,
  with the stamp as `YYYYMMDDTHHMMSSZ`.
- `due` prints the name and a newline, status 0. Status 3 and no output
  when no face is due. Status 4 when the file's name is out of form.
- `send` prints `sha256 <64 hex digits>` and a newline, status 0. Status 5
  when 8 archives wait, 6 over the size limit, 7 when the input is not one
  sealing's archive.
- Any other word: status 2, and a line on stderr naming the two words.

The second copy, account `second-copy`:

- `out/wants`: one line for each private repository, `rad:<rid> <oid|->`,
  written whole by the service as `out/wants.next` and renamed.
- `in/held`: Mani's last report, in `parse_held`'s form, replaced whole.
- `in/offered`: the list as `wants` last gave it, so that the service
  knows which heads Mani was told of.
- `wants` prints `out/wants` and keeps it as `in/offered`, status 0;
  status 3 when the file is absent.
- `holds` reads the report, status 0; status 4 when a line is out of form
  or the report is over the limit, and the old report stays.
- Any other word: status 2.

Every program takes the exchange directory as its one argument and the word
from `SSH_ORIGINAL_COMMAND`, which must equal the word exactly.

### 12. Fresh and offline

A report is fresh while `in/held` was last changed at most 600 seconds ago,
two of Mani's five-minute periods. The service prints, when it is not,
`offline: mani has not reported since <UTC time>`, or `offline: mani has
never reported` when there is no file, and counts no gap of Mani's.

### 13. The module's options

`pentaxis93.deviceTasks.<task>`, with `<task>` also the account's name:

- `key`: a public key file, or `null`, the default, which admits nobody.
- `from`: a list of addresses; empty by default, and required with a key.
- `program`: the absolute path of the one program, a string with no
  default.
- `exchange`: read-only, `/var/lib/device-tasks/<task>`.

The line is `restrict,from="<a>,<b>",command="<program> <exchange>" <type>
<key> <task>-device`.

### 14. The call

One form, with `<task>` the account and `<key>` the task's key file:

```
ssh -T -F /dev/null -i ~/.ssh/<key> -o IdentitiesOnly=yes
    -o IdentityAgent=none -o BatchMode=yes -o ClearAllForwardings=yes
    -o StrictHostKeyChecking=yes -o GlobalKnownHostsFile=/dev/null
    -o UserKnownHostsFile=~/.ssh/device-tasks/known_hosts
    -o ConnectTimeout=20 -o ServerAliveInterval=15 -o ServerAliveCountMax=3
    <task>@babbie.tailee4ebe.ts.net <word>
```

The keys are `~/.ssh/id_ed25519_sealing` on Oreb, with the comment
`oreb-sealing`, and `~/.ssh/id_ed25519_second_copy` on Mani, with the
comment `mani-second-copy`. Each is made by
`ssh-keygen -q -t ed25519 -N '' -C <comment> -f <file>`, only when the file
is absent.

### 15. The face is checked before it is kept

The routine for a new entry gains a step before `unpack` keeps anything:
the session reads the face's code where the gate unzipped it, outside the
tree git tracks, and checks it against the Site entry of the working the
sealing names, in the operator's own record: its colors, its counts and its
motion. It is done by reading, as the routine's check of facts is. A
mismatch keeps nothing.

## Parts, in order

### Part 1: escapewheel.org, the unattended form, the face's check and the steps

Repository escapewheel.org, `rad:z3qzBQqJpzAQnQ1NRfUXxUT7eXNb6`, public,
default branch `main`, at `99f7c5e` when this was planned. It is not a rig:
the Mayor makes this part's epic beneath the change's epic, labelled
`device-keys` and `member:escapewheel.org`, with its tasks as children
chained in plan order. One hand carries it, in a worktree of a branch
`device-keys`. The part's patch stays open until the Mayor's word
([The order](#the-order)), because its steps describe a `seal` that Oreb
has only after the first deploy. Its check is `bin/check`; the sitting's
tests alone are `sh tools/test/test-sitting.sh`. Prose for the site is
American English.

**Requirements**

1. The sitting script has the unattended form of Decision 4, and its
   interactive form behaves as before.
2. The unattended form copies under the given name when exactly one face is
   listed, and keeps no package when none or several are.
3. It never reads its input, and it stops with status 4 when the watch is
   not found.
4. On success it writes the two lines of Decision 4 to stdout and nothing
   else there.
5. The kit's tests cover each of these and pass under `sh` and under `dash`.
6. The routine for a new entry names the due face in the sealing's exchange
   and takes the archive from it.
7. The routine checks the face against its working's Site entry before
   `unpack` keeps anything, and keeps nothing on a mismatch.
8. The sitting steps describe one way to seal, `seal`, and no text promises
   a narrow key for a session or has a session reach Oreb.
9. The kit's install no longer makes a command named `seal`, and step 1c
   records the watch's address.
10. The kit packed from the merged `main` is the one the operator installs,
    and its SHA-256 is mailed.

#### Task 1.1: the unattended form, with its tests

**Covers:** 1, 2, 3, 4, 5

**Files:** modify `tools/sitting.sh`, `tools/test/lib.sh`,
`tools/test/test-sitting.sh`.

- [ ] **Step 1: Read the script and its tests whole.**
  `tools/sitting.sh`, `tools/test/lib.sh`, `tools/test/stand-in/adb` and
  `tools/test/test-sitting.sh`. Note `setup`, `remember_address`,
  `run_sitting`, `archive` and the `assert_*` helpers, and how a scenario
  file in `$STANDIN` shapes the stand-in.
- [ ] **Step 2: Add the test helper.**
  In `tools/test/lib.sh`, beside `run_sitting`:

  ```sh
  # run_unattended NAME: the unattended form, with its input closed. What a
  # person reads goes to output.txt, and the two lines to stdout.txt.
  run_unattended() {
  	PATH="$T/bin:$PATH" "$SHELL_UNDER_TEST" "$ROOT/tools/sitting.sh" "$OUTD" --face -- "$1" < /dev/null > "$T/stdout.txt" 2> "$T/output.txt"
  	STATUS=$?
  }
  ```
- [ ] **Step 3: Write the failing tests.**
  Add these to `tools/test/test-sitting.sh` and to `TESTS`, each in the
  shape of `test_pull_refused`. Use made-up names.

  | Test | Scenario | Asserts |
  |---|---|---|
  | `unattended_one_face` | address remembered, one package | status 0; `stdout.txt` is exactly `archive <path>` and `sha256 <64 hex>`; the path is absolute and the file exists; its SHA-256 is the one printed; the archive holds `packages/tide-basin.apk` for the name `Tide Basin`; the log has `first face: the Wheel working Tide Basin`; `assert_nothing_after_disconnect` |
  | `unattended_name_with_ampersand` | as above, name `Salt & Void` | status 0; the package is `salt-and-void.apk` |
  | `unattended_no_face` | no package listed | status 3; `stdout.txt` is empty; the archive holds no `packages/*.apk`; output says nothing is copied |
  | `unattended_two_faces` | two packages listed | status 3; `stdout.txt` empty; no package kept; no `pm path` and no `pull` in the calls |
  | `unattended_no_address` | no address remembered | status 4; `stdout.txt` empty; no `connect` call; output names step 1c; output holds no `Enter the address` |
  | `unattended_watch_not_found` | address remembered, `connect-fails`, no mDNS answer | status 4; `stdout.txt` empty; output holds no `Enter the address` |
  | `unattended_port_changed` | the scenario of `test_remembered_port_changed`: address remembered, `dropped`, `new-address` and `mdns` | status 0; the remembered address is the new one; output holds no `Enter the address` |
  | `unattended_drop_finds_the_new_port` | the scenario of `test_drop_in_a_command_substitution`, with `mdns` giving the new port | status 0; the two lines |
  | `unattended_drop_with_no_answer` | the same drop, with no mDNS answer | status is not 0; `stdout.txt` empty; output holds no `Enter the address`; nothing was read from the input |
  | `unattended_name_makes_no_slug` | name `!!!` | status 2; no sitting folder left; no adb call |
  | `unattended_usage` | arguments `"$OUTD" --face Tide` (no `--`) | status 2; the usage line |

  The twenty tests there today stay as they are and prove that the
  interactive form is unchanged.
- [ ] **Step 4: Run them and see them fail.**
  `sh tools/test/test-sitting.sh unattended_one_face unattended_two_faces`:
  each fails, since the script answers four arguments with its usage.
- [ ] **Step 5: Take the arguments.**
  Replace the script's argument check:

  ```sh
  USAGE="usage: sh tools/sitting.sh <directory> [--face -- <name>]"
  UNATTENDED=no
  FACE_NAME=
  SEALED=no
  case $# in
  1) ;;
  4)
  	[ "$2" = --face ] && [ "$3" = -- ] || { echo "$USAGE" >&2; exit 2; }
  	UNATTENDED=yes
  	FACE_NAME=$4
  	;;
  *) echo "$USAGE" >&2; exit 2 ;;
  esac
  OUT=$1
  ```

  The name is used only as `"$FACE_NAME"`, quoted, and never in an `eval`
  or a command's text. After the helpers are defined and before the watch
  is connected, stop a name that makes no slug, leaving no sitting folder:

  ```sh
  if [ "$UNATTENDED" = yes ]; then
  	FACE_SLUG=$(kebab "$FACE_NAME")
  	if [ -z "$FACE_SLUG" ]; then
  		echo "The name makes no file name: nothing is copied." >&2
  		rm -rf "$STATE" "$F"
  		exit 2
  	fi
  fi
  ```
- [ ] **Step 6: Never ask.**
  At the top of `ask`:

  ```sh
  	if [ "$UNATTENDED" = yes ]; then
  		log "the unattended form reached a question; it stops"
  		say "The unattended form asks nothing, and stops here."
  		finish 4
  	fi
  ```

  It is the backstop: the steps below keep the unattended form off every
  path that asks.
- [ ] **Step 7: Find the watch without asking.**
  Split the mDNS half out of `find_watch`:

  ```sh
  # lookup_watch: looks the watch's port up by mDNS on the host of ADDR.
  lookup_watch() {
  	host=${ADDR%:*}
  	found=$("$ADB" mdns services 2> /dev/null | tr '\t' ' ' |
  		grep '_adb-tls-connect' | grep -o "$host:[0-9]*" | head -n 1)
  	[ -n "$found" ] || return 1
  	ADDR=$found
  	connect
  }
  ```

  `find_watch` becomes `lookup_watch && return 0`, then
  `[ "$UNATTENDED" = yes ] && return 1`, then its loop, unchanged. That
  second line matters: `w` reconnects through `find_watch` from inside a
  command substitution, where a `finish` would end only the subshell. So
  the unattended form must fail there, and the caller's own failure path
  ends the sitting. Before the block that connects, add the unattended branch and
  turn the block's `if` into its `elif`:

  ```sh
  if [ "$UNATTENDED" = yes ]; then
  	if [ -z "$ADDR" ]; then
  		log "no address is remembered"
  		say "No address of the watch is remembered. Write it as step 1c says, then seal again."
  		finish 4
  	fi
  	if connect; then
  		log "connected at the remembered address"
  	elif lookup_watch; then
  		log "connected after the remembered address failed"
  	else
  		log "could not connect to the watch"
  		say "The watch was not found. Turn Wireless debugging on. If its address changed, write the new one as step 1c says."
  		finish 4
  	fi
  elif [ -n "$ADDR" ]; then
  ```
- [ ] **Step 8: Copy only when one face is listed.**
  Where step 2 calls `choose_active`:

  ```sh
  if [ "$UNATTENDED" = yes ]; then
  	list_faces "$HOLD/packages"
  	SLOTS=$(wc -l < "$HOLD/packages" | tr -d ' ')
  	if [ "$SLOTS" -ne 1 ]; then
  		log "unattended: $SLOTS Watch Face Push face(s) listed; nothing is copied"
  		say "The watch lists $SLOTS faces, not one: nothing is copied."
  		finish 3
  	fi
  	ACTIVE=$(cat "$HOLD/packages")
  	PREFIX=${ACTIVE%%.watchfacepush.*}
  else
  	choose_active || route_failed "no Pujie face is on the watch, or none was confirmed"
  fi
  ```
- [ ] **Step 9: Name the face from the argument, and stop after it.**
  In step 3, in place of the loop that asks for the name when unattended:
  `FIRST_NAME=$FACE_NAME` and `slug=$FACE_SLUG`. After the first face's
  package is moved into `packages/` and logged, set `SEALED=yes`. Wrap the
  whole of step 4's loop in `if [ "$UNATTENDED" = no ]; then … fi`.
- [ ] **Step 10: Write the two lines, on success alone.**
  In `pack`, leave out "Copy it to Babbie" when unattended. In `finish`,
  note whether `pack` succeeded, and write the lines only when the sitting
  ends with status 0, a face was copied and the archive was packed:

  ```sh
  finish() {
  	disconnect
  	delete_hold || RESULT=1
  	rm -rf "$STATE"
  	PACKED=yes
  	pack || PACKED=no
  	undo_reminder
  	[ "$1" -ne 0 ] && exit "$1"
  	if [ "$UNATTENDED" = yes ]; then
  		[ "$PACKED" = yes ] && [ "$SEALED" = yes ] || exit 1
  		[ "$RESULT" -eq 0 ] &&
  			printf 'archive %s\nsha256 %s\n' "$(cd "$OUT" && pwd)/$NAME.tar" "$(sha "$OUT/$NAME.tar")"
  	fi
  	exit "$RESULT"
  }
  ```

  The interactive form's statuses are as before. Nothing else in the script
  writes to stdout; confirm it by reading every `printf` and `echo`.
- [ ] **Step 11: Update the script's header comment.**
  Say what the unattended form is, its usage line and its statuses, in the
  place where the script's own comment gives its usage.
- [ ] **Step 12: Run every sitting test under both shells.**
  `sh tools/test/test-sitting.sh` and
  `SITTING_SHELL=dash sh tools/test/test-sitting.sh`: each ends with
  `All the sitting script's tests pass.` Add any new adb call to
  `assert_allowed_calls`' list only if the unattended form makes one the
  interactive form does not; it should make none.
- [ ] **Step 13: Commit.**
  `git add tools && git commit`, with the message saying what the form is
  for.

Verify: `sh tools/test/test-sitting.sh` and the same under `dash` end with
`All the sitting script's tests pass.`, with the eleven new tests among
them and the earlier twenty unchanged.

#### Task 1.2: the routine: the due name, the archive, and the face checked first

**Covers:** 6, 7

**Files:** modify `docs/new-entry.md`.

- [ ] **Step 1: Read the routine whole**, and Decisions 11 and 15.
- [ ] **Step 2: Rewrite section 3, "The face's code".**
  The kit's packing stays as it is. In place of the mail that carries the
  one pasted line, the session names the due face and the operator seals:

  ```sh
  d=/var/lib/device-tasks/sealing
  cat > "$d/out/due.next" <<'NAME'
  <the face's name, as the Wheel names it>
  NAME
  chmod 640 "$d/out/due.next" && mv "$d/out/due.next" "$d/out/due"
  ```

  The name goes in by a quoted here-document, since a name may hold an
  apostrophe. The mode is set because the sealing's account reads the file
  through its group.

  The mail to the liaison then says only that the face is due: the operator
  puts it on the watch, turns Wireless debugging on, and runs `seal`. Say
  that `seal` asks Babbie for this name, so the session's spelling is the
  name the face is kept under, and that the name must be valid by the rule
  the routine quotes from Decision 2.
- [ ] **Step 3: Rewrite the taking of the archive in section 4.**
  The archive arrives as `$d/in/sealing-<stamp>-<12 hex>.tar`. `seal` has
  already compared its SHA-256 on Oreb with Babbie's, so no sum is mailed.
  The session copies it out and unpacks the copy:

  ```sh
  s=$(mktemp -d)
  a=$(ls -t "$d"/in/sealing-*.tar | head -n 1)
  cp "$a" "$s/" && (cd "$s" && tar -xf "${a##*/}")
  ```

  With more than one archive waiting this takes the newest, and the
  session says so to the liaison. The folder inside is still
  `sitting-<stamp>`.
- [ ] **Step 4: Add the check that the face is the day's working.**
  A new step in section 4, after the gate has unzipped the package into
  `target/gate/<face>` and before `face-unpack unpack`. Write it in the
  routine's own voice, saying:
  - what is read: `target/gate/<face>`, the face's code outside the tree
    git tracks, and the working's Site entry from the copy of the subtree
    the session keeps in its scratch space (section 2);
  - what is compared: each color the Site entry names against the colors
    the XML declares and the images' pixels; each count it names (segments,
    marks, hands) against the code; and its motion (a cadence, a sweep)
    against the XML's expressions. It is read the way section 6 reads;
  - the outcome: if the code is plainly another face's, the session keeps
    nothing, commits nothing, deletes `target/gate/<face>` and its copy of
    the archive, leaves `out/due` as it is, and tells the liaison that the
    face on the watch is not the one named, by file and line and never by
    the face's text. The operator then puts the day's face on the watch and
    runs `seal` again;
  - why it comes first: a face that was never kept, such as a personal face
    that is no Wheel working, must not reach the history, which is public
    and cannot be revised. `unpack`'s refusal of a face already kept stays
    beside it, for yesterday's face still on the watch.
  Section 6 keeps its check of every fact of form, which is finer and comes
  when the entry is written.
- [ ] **Step 5: Say when the exchange is cleared.**
  Once the face is kept and its checks pass: `rm "$d/out/due"` and the
  archive taken from `$d/in`. Add both to the routine where the face is
  kept.
- [ ] **Step 6: Follow it through the rest of the file.**
  The file's opening, sections 3 and 4 and its last sections name the one
  line, `scp` or `~/face-code/incoming`: bring each true, by the `git grep`
  of this task's Verify. `~/face-code/outgoing`, where the kit waits,
  stays.
- [ ] **Step 7: Commit.**

Verify: reading `docs/new-entry.md` from its top, a session that has never
seen this plan can name a due face, take its archive, refuse a face that is
not the working named before anything is kept, and clear the exchange;
`git grep -n -E "scp|face-code/incoming|printf '1" -- docs/new-entry.md`
prints nothing. The check of the face is a session's reading and has no
automated proof; its proof is the routine's text and the day's record.

#### Task 1.3: the sitting steps, around `seal`

**Covers:** 8, 9

**Files:** modify `docs/sitting-steps.md`, `docs/face-code.md`,
`docs/superpowers/specs/2026-11-24-face-code-design.md`,
`tools/test/test-sitting.sh`.

- [ ] **Step 1: Rewrite `docs/sitting-steps.md`** for the operator, who
  reads it at Oreb. Keep its plain steps and its "what it does and how it
  is undone" for each. It becomes:
  - the opening: the act is the sealing; the script, these steps and the
    kit keep the older word, sitting. It copies a face's code only. A
    sealing takes a few minutes and needs a hand at the watch;
  - the layout on Oreb, as today, with `~/.local/bin/seal` now installed by
    the operator's dotfiles;
  - "Before the first sealing": B, the kit's install, without the two lines
    that wrote `~/.local/bin/seal`; step A, the test copy by `scp`, goes;
  - "1. Prepare": 1a and 1b as today; 1c gains, after the pairing:

    ```sh
    mkdir -p ~/.local/state/face-code && chmod 700 ~/.local/state/face-code
    printf '%s\n' '<the address Wireless debugging shows, not the pairing screen's>' > ~/.local/state/face-code/watch-address
    ```

    with the sentence that `seal` finds a changed port by itself and needs
    this line again only when the watch's address itself changes;
  - "The sealing", in place of "2 to 5", "6. Send" and "Copying one face":
    turn Wireless debugging on, put the face on the watch, run `seal`. Say
    what `seal` does in order (asks Babbie which face is due, or asks you
    when none is; prints the name; copies the face only if the watch lists
    exactly one; sends the archive; says whether it arrived whole), and
    that several faces are sealed by one run for each;
  - what each stop means and what to do: no kit with the unattended form
    (install the kit, B); the watch not found (1b, 1c); more or fewer than
    one face listed; Babbie not reached; the sums differ;
  - "7. Undo", as today, with `seal` removed by the dotfiles and not by
    hand;
  - "What a session does": the session names the due face, takes the
    archive, checks the face and keeps it. The closing sentence about a
    narrow key goes.
  No sentence has a session reach Oreb, and none describes the interactive
  script or a copy by `scp`.
- [ ] **Step 2: Remove the two tests of the pasted line.**
  `one_line` and `one_line_two_packages` and their helper `run_one_line`
  read the line out of the steps, which no longer hold it. Remove them and
  their names from `TESTS`.
- [ ] **Step 3: Bring the other two texts true.**
  `docs/face-code.md` line 37, "On Oreb the script runs as `seal`": `seal`
  is the operator's command, which runs the script's unattended form.
  face-code's design, the bullet at lines 83 to 88: keep its history, and
  replace its last sentence, that a narrow key could let a session run the
  sitting again and that a later change designs it, with one saying that
  change `device-keys` turned the direction around: Oreb runs the sealing
  and calls Babbie, and no session reaches Oreb.
- [ ] **Step 4: Check the words.**
  `git grep -n -i "narrow key"` prints nothing. `git grep -n "scp " -- docs`
  prints only the kit's fetch in step B.
- [ ] **Step 5: Commit.**

Verify: `sh tools/test/test-sitting.sh` ends with `All the sitting script's
tests pass.`; `git grep -n -i "narrow key"` prints nothing; the steps read
from their top give one way to seal and name `seal` for it.

#### Task 1.4: the patch, open and reviewed

**Covers:** 5

- [ ] **Step 1: Run the repository's check.**
  `bin/check` ends with `bin/check: everything passes`.
- [ ] **Step 2: Open the patch** by the radicle skill, from the branch
  `device-keys`, and have it reviewed by a session that wrote none of it.
- [ ] **Step 3: Leave it open.**
  Mail the Mayor that it is reviewed and waits for the word to merge, which
  comes after the first deploy.

Verify: the patch is open on the seed's canonical repository, its review is
recorded on it, and `bin/check` passed on its head.

#### Task 1.5: the merge at the Mayor's word, and the kit packed

**Covers:** 10

- [ ] **Step 1: Merge at the Mayor's word**, after the first deploy
  (Task 4.7) is done, by the ship skill. From this merge the routine names
  a `seal` that Oreb has only after Task 2.7, so the Mayor keeps the two
  close and lets no sealing fall between them.
- [ ] **Step 2: Pack the kit from the merged `main`**, by the routine's
  own section 3:

  ```sh
  mv ~/face-code/outgoing/face-code-sitting-kit.tar ~/face-code/outgoing/face-code-sitting-kit-previous.tar
  git archive --format=tar <main's commit> tools/sitting.sh tools/test docs/sitting-steps.md \
    > ~/face-code/outgoing/face-code-sitting-kit.tar
  sha256sum ~/face-code/outgoing/face-code-sitting-kit.tar
  t=$(mktemp -d); tar -xf ~/face-code/outgoing/face-code-sitting-kit.tar -C "$t"
  sh "$t/tools/test/test-sitting.sh"
  ```
- [ ] **Step 3: Mail the Mayor the kit's SHA-256**, for the operator's
  visit at Oreb (Task 2.7).

Verify: the patch is merged; the kit on Babbie is the one packed from that
merge, its tests pass from the unpacked copy, and its SHA-256 is in the
mail.

### Part 2: pentaxis93-dotfiles, the keys, the call, seal and Mani's timer

Repository pentaxis93-dotfiles, `rad:z22zEcMkDezFezCdr3wvNvA2KZZ92`,
default branch `main`, at `79e7c37` when this was planned. It is not a rig:
the Mayor makes this part's epic beneath the change's epic, labelled
`device-keys` and `member:pentaxis93-dotfiles`, with its tasks as children
chained in plan order. One hand carries Tasks 2.1 to 2.6; Tasks 2.7 and 2.8
are the operator's, carried by the Mayor through the liaison. The patch
stays open until the Mayor's word, since applying it replaces the `seal`
the operator uses today. The repository's tests are run by hand:
`zsh tests/test_surface.zsh`, `python3 -m unittest discover -s tests -p
'test_*.py'`, and for the new crate `cargo test --manifest-path
device-tasks/Cargo.toml`. Commits are `type: lowercase imperative`.

**Requirements**

1. A crate `device-tasks`, with no dependency, holds the name's rule of
   Decision 2 with its vectors and the call's one form of Decision 14.
2. `seal` takes no flags. It asks `due`, uses a due name, and asks the
   operator when none is due. It holds the name to the rule, prints it,
   runs the kit's unattended form with the name after `--`, sends the
   archive, compares the sums, and says whether the sealing arrived whole.
   It never fetches or replaces a kit.
3. `seal` stops with its reason, and a status that is not 0, for each
   failure the spec lists, and sends nothing when the kit did not succeed.
4. `second-copy` asks `wants`, holds each line to its form and their number
   to 500, and refuses the whole answer for one line out of form. For each
   repository it does what today's script does on Mani, fetching only from
   the pinned node. It reports with `holds`. On any failure it reports
   nothing and says why on stderr.
5. Each key is made when the dotfiles are applied, if absent, and never
   replaced, by Decision 14's command.
6. Babbie's SSH host key and Radicle node id are pinned in the dotfiles.
7. `seal` is installed on Oreb alone. `second-copy` and its timer, every
   five minutes, are installed on Mani alone. No other host gains a file.
8. Tests cover the above against stand-ins, and the README and the
   changelog say what was added.
9. The patch merges only at the Mayor's word.
10. At Oreb, after the first deploy: the dotfiles are applied, the new kit
    is installed, the sealing's key asked for a shell is refused, and a
    sealing by `seal` arrives whole.
11. At Mani's return: Babbie's general key is removed, the dotfiles are
    applied, the timer runs, and the public half reaches Babbie.

#### Task 2.1: the crate: the name's rule and the call

**Covers:** 1

**Files:** create `device-tasks/Cargo.toml`, `device-tasks/Cargo.lock`,
`device-tasks/src/lib.rs`, `device-tasks/tests/rule.rs`; modify
`.gitignore`.

- [ ] **Step 1: Make the crate.**
  `device-tasks/Cargo.toml`:

  ```toml
  [package]
  name = "device-tasks"
  version = "0.1.0"
  edition = "2021"
  publish = false

  [[bin]]
  name = "seal"
  path = "src/bin/seal.rs"

  [[bin]]
  name = "second-copy"
  path = "src/bin/second-copy.rs"
  ```

  It has no `[dependencies]`, so it builds with no network. Add
  `/device-tasks/target` to `.gitignore`. Make each binary a stub
  `fn main() {}` for now, and `cargo generate-lockfile --manifest-path
  device-tasks/Cargo.toml --offline`.
- [ ] **Step 2: Write the failing tests** in `device-tasks/tests/rule.rs`:
  one test that runs every row of Decision 2's table through
  `device_tasks::valid_name`, and one that checks the call:

  ```rust
  use device_tasks::{call, valid_name};

  #[test]
  fn the_names_rule_holds_its_vectors() {
      let long = "a".repeat(65);
      for (name, valid) in [
          ("Salt & Void", true),
          ("Cupel", true),
          ("Tide Basin", true),
          ("Étoile No. 5", true),
          ("", false),
          ("!!!", false),
          ("Ω", false),
          ("-rf", false),
          ("a/b", false),
          ("a\\b", false),
          ("..", false),
          ("up..down", false),
          (" lead", false),
          ("trail ", false),
          ("two\nlines", false),
          ("tab\tbed", false),
          ("$(id)", false),
          (long.as_str(), false),
      ] {
          assert_eq!(valid_name(name), valid, "{name:?}");
      }
  }

  #[test]
  fn the_call_has_exactly_its_one_form() {
      std::env::set_var("HOME", "/home/test");
      let command = call("sealing", "id_ed25519_sealing", "due");
      let args: Vec<_> = command.get_args().map(|a| a.to_str().unwrap()).collect();
      assert_eq!(command.get_program(), "ssh");
      assert_eq!(
          args,
          [
              "-T", "-F", "/dev/null", "-i", "/home/test/.ssh/id_ed25519_sealing",
              "-o", "IdentitiesOnly=yes", "-o", "IdentityAgent=none",
              "-o", "BatchMode=yes", "-o", "ClearAllForwardings=yes",
              "-o", "StrictHostKeyChecking=yes", "-o", "GlobalKnownHostsFile=/dev/null",
              "-o", "UserKnownHostsFile=/home/test/.ssh/device-tasks/known_hosts",
              "-o", "ConnectTimeout=20", "-o", "ServerAliveInterval=15",
              "-o", "ServerAliveCountMax=3",
              "sealing@babbie.tailee4ebe.ts.net", "due",
          ]
      );
  }
  ```
- [ ] **Step 3: Run them and see them fail.**
  `cargo test --manifest-path device-tasks/Cargo.toml --offline`: it does
  not compile, since the library has neither function.
- [ ] **Step 4: Write the library.**
  `device-tasks/src/lib.rs`:

  ```rust
  //! The device's side of a device task: the rule a face's name is held
  //! to, the one form of the call to Babbie, and the forms of Babbie's
  //! answers. Babbie can only answer a call, so holding each answer to
  //! its form here is the whole of what bounds Babbie on this machine.

  use std::path::PathBuf;
  use std::process::Command;

  pub const HOST: &str = "babbie.tailee4ebe.ts.net";

  const PUNCTUATION: &str = "&'-.,!?():+";

  /// Whether `name` is a face's name as the Wheel gives it. A name is
  /// data and never code: it holds no path separator and no control
  /// character, and it cannot be taken for an option.
  pub fn valid_name(name: &str) -> bool {
      (1..=64).contains(&name.chars().count())
          && name
              .chars()
              .all(|c| c.is_alphanumeric() || c == ' ' || PUNCTUATION.contains(c))
          && name.chars().any(|c| c.is_ascii_alphanumeric())
          && !name.starts_with(['-', ' '])
          && !name.ends_with(' ')
          && !name.contains("..")
  }

  pub fn home() -> PathBuf {
      PathBuf::from(std::env::var_os("HOME").expect("HOME is set"))
  }

  /// The one form of a device's call: the task's key alone, no agent, no
  /// forwarding, no SSH configuration read, Babbie's host key pinned.
  pub fn call(task: &str, key: &str, word: &str) -> Command {
      let ssh = home().join(".ssh");
      let mut command = Command::new("ssh");
      command.args(["-T", "-F", "/dev/null", "-i"]).arg(ssh.join(key));
      for option in [
          "IdentitiesOnly=yes",
          "IdentityAgent=none",
          "BatchMode=yes",
          "ClearAllForwardings=yes",
          "StrictHostKeyChecking=yes",
          "GlobalKnownHostsFile=/dev/null",
      ] {
          command.args(["-o", option]);
      }
      command.arg("-o").arg(format!(
          "UserKnownHostsFile={}",
          ssh.join("device-tasks/known_hosts").display()
      ));
      for option in ["ConnectTimeout=20", "ServerAliveInterval=15", "ServerAliveCountMax=3"] {
          command.args(["-o", option]);
      }
      command.arg(format!("{task}@{HOST}")).arg(word);
      command
  }

  /// The digest of a line `sha256 <64 hex digits>`, and nothing else.
  pub fn sha256_of(line: &str) -> Option<&str> {
      let digest = line.strip_prefix("sha256 ")?;
      (digest.len() == 64 && digest.bytes().all(|b| b.is_ascii_hexdigit())).then_some(digest)
  }
  ```
- [ ] **Step 5: Run the tests and see them pass**, then
  `cargo fmt --manifest-path device-tasks/Cargo.toml` and
  `cargo clippy --manifest-path device-tasks/Cargo.toml --all-targets --
  -D warnings`.
- [ ] **Step 6: Commit.** `feat: add the device tasks' name rule and call`.

Verify: `cargo test --manifest-path device-tasks/Cargo.toml --offline`
passes with both tests, and `cargo tree --manifest-path
device-tasks/Cargo.toml` lists the crate alone.

#### Task 2.2: `seal`

**Covers:** 2, 3

**Files:** create `device-tasks/src/bin/seal.rs`, `device-tasks/tests/seal.rs`.

- [ ] **Step 1: Write the failing tests** in `device-tasks/tests/seal.rs`.
  Each test makes a temporary `HOME`, writes stand-in `ssh` and `sh`
  scripts into a directory put first on `PATH`, and runs the built `seal`
  (`env!("CARGO_BIN_EXE_seal")`) with its input from a file. The stand-in
  `ssh` appends its arguments to a log, one line for each call, and
  answers by its last argument: for `due` it prints a file's content and
  exits with a status the test set; for `send` it copies its input to a
  file and prints a line the test set. The stand-in `sh` logs its
  arguments, prints two lines the test set and exits with a status the
  test set.

  | Test | Stand-ins | Asserts |
  |---|---|---|
  | `a_due_name_is_sealed_with_nothing_typed` | `due` gives `Tide Basin`; the kit prints `archive <a file>` and a matching `sha256`; `send` prints the same `sha256` | status 0; the kit was run as `sh <HOME>/.local/share/face-code/tools/sitting.sh <HOME>/.local/state/face-code/sittings --face -- Tide Basin`, the name as one argument; `send` received the archive's bytes; stderr names the face and says it arrived whole; nothing was read from the input |
  | `a_name_with_a_space_and_an_ampersand_is_one_argument` | `due` gives `Salt & Void` | the kit's last argument is exactly `Salt & Void` |
  | `with_none_due_the_operator_is_asked` | `due` exits 3; input holds `Cupel` and a newline | status 0; the kit's last argument is `Cupel` |
  | `a_typed_name_out_of_form_is_refused` | `due` exits 3; input holds `a/b` | status 1; the kit was not run |
  | `a_due_name_out_of_form_is_refused` | `due` prints `-rf` with status 0 | status 1; the kit was not run |
  | `a_due_answer_of_two_lines_is_refused` | `due` prints two lines | status 1; the kit was not run |
  | `babbie_not_answering_stops_it` | `due` exits 255 | status 1; the kit was not run; stderr says Babbie did not answer |
  | `a_due_name_babbie_refuses_is_named` | `due` exits 4 | status 1; the kit was not run; stderr says the due name is out of form |
  | `an_old_kit_is_named` | the kit exits 2 | status 1; nothing sent; stderr names the kit's install |
  | `not_one_face_is_named` | the kit exits 3 | status 1; nothing sent |
  | `the_watch_not_found_is_named` | the kit exits 4 | status 1; nothing sent; stderr names Wireless debugging |
  | `the_kits_lines_out_of_form_send_nothing` | the kit exits 0 with one line only | status 1; nothing sent |
  | `a_refused_send_is_said` | `send` exits 5 | status 1; stderr says it did not arrive |
  | `differing_sums_are_said` | `send` prints another digest | status 1; stderr says the sums differ |
  | `a_flag_is_refused` | run as `seal --help` | status 2; no call made |
- [ ] **Step 2: Run them and see them fail.**
- [ ] **Step 3: Write `seal`.**
  `device-tasks/src/bin/seal.rs`:

  ```rust
  //! `seal`: one sealing, by the operator's hand. It asks Babbie which
  //! face is due, runs the sitting kit's unattended form under that name,
  //! sends the archive, and says whether it arrived whole. It takes no
  //! flags, and it never fetches or replaces a kit.

  use device_tasks::{call, home, sha256_of, valid_name};
  use std::fs::File;
  use std::io::{self, BufRead, Write};
  use std::process::{exit, Command, Stdio};

  const TASK: &str = "sealing";
  const KEY: &str = "id_ed25519_sealing";

  fn stop(reason: &str) -> ! {
      eprintln!("seal: {reason}");
      exit(1)
  }

  fn due() -> String {
      let answer = call(TASK, KEY, "due")
          .stdin(Stdio::null())
          .stderr(Stdio::inherit())
          .output()
          .unwrap_or_else(|_| stop("ssh could not be run"));
      match answer.status.code() {
          Some(0) => {
              let text = String::from_utf8(answer.stdout)
                  .unwrap_or_else(|_| stop("Babbie's answer is not text"));
              let name = text.strip_suffix('\n').unwrap_or(&text);
              if name.contains('\n') {
                  stop("Babbie's answer is not one name");
              }
              name.to_owned()
          }
          Some(3) => {
              eprint!("No face is due. The face's name, as the Wheel names it: ");
              io::stderr().flush().ok();
              let mut line = String::new();
              io::stdin().lock().read_line(&mut line).ok();
              line.trim_end_matches(['\n', '\r']).to_owned()
          }
          Some(4) => stop("the due name on Babbie is out of form or cannot be read; tell the liaison"),
          _ => stop("Babbie did not answer; nothing was copied"),
      }
  }

  fn main() {
      if std::env::args().count() != 1 {
          eprintln!("usage: seal");
          exit(2);
      }
      let name = due();
      if !valid_name(&name) {
          stop("the name is not a face's name as the Wheel gives one; nothing was copied");
      }
      eprintln!("Sealing the face on the watch as: {name}");

      let kit = home().join(".local/share/face-code/tools/sitting.sh");
      let sealings = home().join(".local/state/face-code/sittings");
      let copied = Command::new("sh")
          .arg(&kit)
          .arg(&sealings)
          .args(["--face", "--"])
          .arg(&name)
          .stdin(Stdio::null())
          .stderr(Stdio::inherit())
          .output()
          .unwrap_or_else(|_| stop("the sitting kit could not be run"));
      match copied.status.code() {
          Some(0) => {}
          Some(2) => stop("the kit refused its arguments: it has no unattended form, so install the new kit as step B of the sitting steps says"),
          Some(3) => stop("the watch does not list exactly one face; nothing was copied"),
          Some(4) => stop("the watch was not found: turn Wireless debugging on, and see steps 1b and 1c"),
          _ => stop("the sitting kit stopped; nothing was sent"),
      }
      let text = String::from_utf8_lossy(&copied.stdout);
      let mut lines = text.lines();
      let (Some(archive), Some(digest), None) = (
          lines.next().and_then(|line| line.strip_prefix("archive ")),
          lines.next().and_then(sha256_of),
          lines.next(),
      ) else {
          stop("the sitting kit's answer is not its two lines; nothing was sent");
      };

      let file = File::open(archive).unwrap_or_else(|_| stop("the archive could not be opened"));
      let sent = call(TASK, KEY, "send")
          .stdin(file)
          .stderr(Stdio::inherit())
          .output()
          .unwrap_or_else(|_| stop("ssh could not be run"));
      if !sent.status.success() {
          stop("Babbie did not take the archive; it is kept here, and the sealing did not arrive");
      }
      let answer = String::from_utf8_lossy(&sent.stdout);
      match answer.strip_suffix('\n').and_then(sha256_of) {
          Some(arrived) if arrived.eq_ignore_ascii_case(digest) => {
              eprintln!("The sealing of {name} arrived whole on Babbie.");
          }
          _ => stop("the sums differ: the sealing did not arrive whole; it is kept here"),
      }
  }
  ```
- [ ] **Step 4: Run the tests and see them pass**, then `cargo fmt` and
  `cargo clippy` as in Task 2.1.
- [ ] **Step 5: Commit.** `feat: add seal, one sealing by one command`.

Verify: `cargo test --manifest-path device-tasks/Cargo.toml --offline`
passes with the fifteen tests of `tests/seal.rs`.

#### Task 2.3: `second-copy`

**Covers:** 4

**Files:** create `device-tasks/src/bin/second-copy.rs`,
`device-tasks/tests/second_copy.rs`; modify `device-tasks/src/lib.rs`.

- [ ] **Step 1: Read what it replaces.**
  weforge-infra's `ops/src/second_node.rs`: `SECOND_SCRIPT`, the script
  Babbie sends Mani today, and `parse_held`, which reads its answer. The
  program does the script's work in Rust and prints the same lines.
- [ ] **Step 2: Write the failing tests** in
  `device-tasks/tests/second_copy.rs`, with stand-in `ssh`, `rad` and `git`
  first on `PATH`, a temporary `HOME` holding
  `.config/device-tasks/babbie-node`, and `RAD_HOME` set inside it. The
  stand-in `rad` and `git` log their arguments and answer from files the
  test wrote.

  | Test | Stand-ins | Asserts |
  |---|---|---|
  | `a_repository_mani_lacks_is_seeded_fetched_and_reported` | `wants` gives one line with a head; `rad inspect --policy` does not say it is seeded; `rad seed` succeeds; `git rev-parse` gives nothing, then the head after the fetch | `rad seed <rid> --scope followed --no-fetch` ran; `rad sync --fetch --seed <the pinned node> --timeout 60s <rid>` ran; `holds` received exactly `<rid> added yes yes <head>` |
  | `a_repository_at_babbies_head_is_only_reported` | policy says seeded; `git` gives the wanted head | no `rad seed`, no `rad sync`; the line is `<rid> kept no yes <head>` |
  | `a_failed_policy_is_reported_and_not_fetched` | `rad seed` fails | no `rad sync`; the line is `<rid> failed no no -` |
  | `the_node_fetched_from_is_the_pinned_one` | `wants` holds no node id | `--seed` is followed by the file's id |
  | `one_line_out_of_form_refuses_the_whole_answer` | two good lines and `rad:zOne ; id` | status 1; no `rad`, no `git`, no `holds` call |
  | `an_option_as_a_repository_is_refused` | a line `--help -` | status 1; nothing ran |
  | `over_five_hundred_lines_are_refused` | 501 good lines | status 1; nothing ran |
  | `babbie_not_answering_reports_nothing` | `wants` exits 255 | status 1; no `holds` call |
  | `an_absent_list_reports_nothing` | `wants` exits 3 | status 0; no `holds` call; stderr says Babbie has no list yet |
  | `a_refused_report_is_a_failure` | `holds` exits 4 | status 1 |
  | `a_pinned_node_out_of_form_stops_it` | the file holds `--seed` | status 1; no call made |
- [ ] **Step 3: Add the forms to the library**, with a unit test of each
  beside it in `src/lib.rs`:

  ```rust
  const BASE58: &str = "123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz";

  fn base58(text: &str, min: usize, max: usize) -> bool {
      (min..=max).contains(&text.len()) && text.chars().all(|c| BASE58.contains(c))
  }

  /// A repository id, `rad:z…`.
  pub fn valid_rid(text: &str) -> bool {
      text.strip_prefix("rad:z").is_some_and(|rest| base58(rest, 20, 40))
  }

  /// A node id, `z6Mk…`.
  pub fn valid_nid(text: &str) -> bool {
      text.strip_prefix("z6Mk").is_some_and(|rest| base58(rest, 40, 50))
  }

  /// A commit id, or `-` for none.
  pub fn valid_head(text: &str) -> bool {
      text == "-" || (text.len() == 40 && text.bytes().all(|b| b.is_ascii_hexdigit()))
  }

  /// One line of Babbie's `wants`: a repository and Babbie's head of it.
  pub fn want(line: &str) -> Option<(&str, &str)> {
      let (rid, head) = line.split_once(' ')?;
      (valid_rid(rid) && valid_head(head)).then_some((rid, head))
  }
  ```
- [ ] **Step 4: Write `second-copy`.**
  `device-tasks/src/bin/second-copy.rs` does, in this order, and stops with
  a line on stderr and status 1 at the first thing that fails:
  1. Reads `~/.config/device-tasks/babbie-node`, trims it, and requires
     `valid_nid`. This is the only node it ever fetches from.
  2. Runs `call("second-copy", "id_ed25519_second_copy", "wants")` with no
     input. Status 3 means Babbie has no list yet: it says so and exits 0
     with nothing reported. Any other status but 0 stops it.
  3. Splits the answer into lines, requires at most 500, and requires
     `want` of every line before anything else runs.
  4. For each repository, with `storage` as `$RAD_HOME/storage` or
     `~/.radicle/storage`, `dir` as `storage` joined with the id after
     `rad:`, and every child given no input:
     - `policy`: `kept` if the output of `rad inspect --policy <rid>` holds
       `is being seeded`; else `added` if `rad seed <rid> --scope followed
       --no-fetch` succeeds; else `failed`.
     - `have`: the output of `git --git-dir <dir> rev-parse -q --verify
       refs/namespaces/<nid>/refs/rad/sigrefs^{commit}`, or `-` when it
       fails. It must be `valid_head`, else `-`.
     - `present`: whether `git --git-dir <dir> rev-parse -q --verify
       refs/rad/id^{commit}` succeeds.
     - when `policy` is not `failed`, and `have` differs from the wanted
       head or the repository is not present: runs `rad sync --fetch --seed
       <nid> --timeout 60s <rid>`, ignores its status, sets `fetched` to
       `yes`, and reads `have` and `present` again.
     - the line: `<rid> <policy> <fetched> <present> <have>`, with
       `yes`/`no` for the two flags.
     Each child is a `Command` with its arguments given one by one; no
     argument is ever joined into a shell's text.
  5. Runs `call(…, "holds")` with the lines as its input, each ended by a
     newline, and requires status 0.
- [ ] **Step 5: Run the tests and see them pass**, then `cargo fmt` and
  `cargo clippy`.
- [ ] **Step 6: Commit.** `feat: add second-copy, mani's pull of the
  private repositories`.

Verify: `cargo test --manifest-path device-tasks/Cargo.toml --offline`
passes with the eleven tests of `tests/second_copy.rs` and the library's
unit tests.

#### Task 2.4: chezmoi's part: the keys, the pins, the build and the timer, by host

**Covers:** 5, 6, 7, 8

**Files:** create `home/run_after_10-make-device-keys.sh.tmpl`,
`home/run_after_20-install-device-tasks.sh.tmpl`,
`home/run_after_30-enable-second-copy.sh.tmpl`,
`home/private_dot_ssh/private_device-tasks/known_hosts.tmpl`,
`home/dot_config/device-tasks/babbie-node.tmpl`,
`home/dot_config/systemd/user/second-copy.service.tmpl`,
`home/dot_config/systemd/user/second-copy.timer.tmpl`,
`tests/test_device_tasks.py`; modify `README.md`, `CHANGELOG.md`,
`tests/test_surface.zsh`.

- [ ] **Step 1: Write the failing test** `tests/test_device_tasks.py`, in
  the way `tests/test_direct_launchers.py` renders the source with
  `chezmoi -S home -D <tmp>` and `--override-data` for a profile and a
  host name. It renders for `oreb`, `mani` and a third workstation name,
  and for the server profile, and asserts:
  - on `mani` only: `.config/systemd/user/second-copy.service` and
    `.timer` exist; the timer holds `OnCalendar=*:0/5`; the service's
    `ExecStart` is `%h/.local/bin/second-copy`;
  - on `oreb` and `mani` only: `.ssh/device-tasks/known_hosts` holds one
    line that starts `babbie.tailee4ebe.ts.net ssh-ed25519 `, and
    `.config/device-tasks/babbie-node` holds the node id;
  - on the third name and on the server profile: none of these files;
  - the key script's text for `oreb` holds `id_ed25519_sealing` and
    `-C oreb-sealing`, and for `mani` holds `id_ed25519_second_copy` and
    `-C mani-second-copy`;
  - run in a temporary `HOME` with a stand-in `ssh-keygen` first on `PATH`,
    the rendered key script calls it once when the key is absent, with
    Decision 14's arguments, and not at all when a key file is there, whose
    bytes are unchanged afterwards;
  - the install script's text for `oreb` ends its `cargo install` with
    `--bin seal`, and for `mani` with `--bin second-copy`.
- [ ] **Step 2: Run it and see it fail.**
  `python3 -m unittest tests.test_device_tasks`.
- [ ] **Step 3: The pins.**
  Each file is a template that renders nothing unless the profile is
  `workstation` and the host is `oreb` or `mani`, in the way
  `home/run_after_enable-bd-sync.sh.tmpl` guards on the profile.
  `known_hosts.tmpl` renders `babbie.tailee4ebe.ts.net ` followed by
  Babbie's host key, read on Babbie itself with
  `ssh-keyscan -t ed25519 127.0.0.1 2>/dev/null | cut -d' ' -f2,3`; the
  key's file is under `/var/lib/ssh`, which the operator's account cannot
  read. Its folder is `private_`, so that `~/.ssh/device-tasks` is the
  owner's alone. `babbie-node.tmpl`
  renders `z6Mkj8Xj5E73628Jhxv2JgTkhWqPod7LNqZsiw9JP5kC6JBD`, the id
  `home/private_dot_radicle/config.json.tmpl` already connects to. Both
  are public values.
- [ ] **Step 4: The keys.**
  `home/run_after_10-make-device-keys.sh.tmpl`:

  ```
  {{- $host := .chezmoi.hostname -}}
  {{- if and (eq (toString (get . "profile")) "workstation") (or (eq $host "oreb") (eq $host "mani")) -}}
  #!/usr/bin/env bash
  set -euo pipefail

  # A device task's key is made here once and never replaced: its private
  # half stays on this machine, and Babbie admits its public half to one
  # program.
  {{ if eq $host "oreb" -}}
  key="$HOME/.ssh/id_ed25519_sealing"; comment=oreb-sealing; name=oreb-sealing.pub
  {{- else -}}
  key="$HOME/.ssh/id_ed25519_second_copy"; comment=mani-second-copy; name=mani-second-copy.pub
  {{- end }}
  if [ ! -e "$key" ]; then
      ssh-keygen -q -t ed25519 -N '' -C "$comment" -f "$key"
      printf 'Made %s. Send its public half to Babbie:\n' "$key"
      printf "  ssh babbie 'mkdir -p ~/device-keys' && scp %s.pub babbie:device-keys/%s\n" "$key" "$name"
  fi
  {{- end }}
  ```
- [ ] **Step 5: The build.**
  `home/run_after_20-install-device-tasks.sh.tmpl`:

  ```
  {{- $host := .chezmoi.hostname -}}
  {{- if and (eq (toString (get . "profile")) "workstation") (or (eq $host "oreb") (eq $host "mani")) -}}
  #!/usr/bin/env bash
  set -euo pipefail

  # The device's program is built here from the dotfiles' own crate, which
  # has no dependency, so the build needs no network. --force lets it take
  # the place of a command of the same name that cargo did not install.
  export PATH="$HOME/.cargo/bin:$PATH"
  cargo install --locked --offline --force \
      --path {{ joinPath .chezmoi.workingTree "device-tasks" | quote }} \
      --target-dir "${XDG_CACHE_HOME:-$HOME/.cache}/device-tasks" \
      --root "$HOME/.local" \
      --bin {{ if eq $host "oreb" }}seal{{ else }}second-copy{{ end }}
  {{- end }}
  ```

  It runs at every apply, as the dotfiles' `run_install-` scripts do: cargo
  rebuilds only what changed, so an apply with nothing new costs a second,
  and no hash of the crate has to be kept in step with it.
- [ ] **Step 6: Mani's timer.**
  Both units render nothing unless the profile is `workstation` and the
  host is `mani`. `second-copy.timer.tmpl`:

  ```
  [Unit]
  Description=Hold Babbie's private repositories on this machine too

  [Timer]
  OnCalendar=*:0/5
  AccuracySec=1s

  [Install]
  WantedBy=timers.target
  ```

  `second-copy.service.tmpl`:

  ```
  [Unit]
  Description=Fetch Babbie's private repositories and report what is held
  After=network-online.target radicle-node.service
  ConditionPathExists=%h/.ssh/id_ed25519_second_copy

  [Service]
  Type=oneshot
  Environment=PATH=%h/.radicle/bin:%h/.local/bin:/usr/local/bin:/usr/bin
  ExecStart=%h/.local/bin/second-copy
  TimeoutStartSec=30min
  ```

  The `PATH` is set because the program runs `rad`, `git` and `ssh` by
  name, and a user unit's own path may not hold where `rad` is installed.

  The unit needs no agent: the call offers its key file alone.
  `home/run_after_30-enable-second-copy.sh.tmpl`, guarded to `mani`, is
  `home/run_after_enable-bd-sync.sh.tmpl` with `second-copy.timer` in place
  of `bd-sync.timer`. chezmoi runs the `run_after_` scripts in the order of
  their names, which is why the three carry `10`, `20` and `30`: the key is
  made, the program is built, and only then is the timer enabled.
- [ ] **Step 7: The surface test and the docs.**
  `tests/test_surface.zsh`: assert the seven new source files exist.
  `README.md`: a section "Device tasks" saying what `seal` and
  `second-copy` are, that each calls Babbie with a key of its own that
  opens one program, where the key, the pins and the crate live, that the
  kit `seal` runs is installed by hand and never by the dotfiles, and how
  the crate's tests run; add the crate's test command to "Verify".
  `CHANGELOG.md`: an entry under the day's date.
- [ ] **Step 8: Run every test.**
  `python3 -m unittest discover -s tests -p 'test_*.py'`,
  `zsh tests/test_surface.zsh`, and the crate's tests. Then render once by
  hand for `oreb` and read the three scripts as chezmoi would run them.
- [ ] **Step 9: Commit.** `feat: make the device tasks' keys and install
  their programs by host`.

Verify: the three test commands pass; a render for `oreb` holds the key
script for `id_ed25519_sealing` and an install of `seal` and no unit; a
render for `mani` holds the timer, the service and an install of
`second-copy`; a render for any other host holds none of them.

#### Task 2.5: the patch, open and reviewed

**Covers:** 8, 9

- [ ] **Step 1: Open the patch** by the radicle skill and have it reviewed
  by a session that wrote none of it. The review reads `valid_name`,
  `call`, `want` and every place a name or an id reaches a command.
- [ ] **Step 2: Leave it open**, and mail the Mayor that it is reviewed
  and waits for the word.

Verify: the patch is open with its review recorded, and all three test
commands passed on its head.

#### Task 2.6: the merge, at the Mayor's word

**Covers:** 9

- [ ] **Step 1: Merge when the Mayor says**, after the first deploy is
  done, by the ship skill. Merging changes no machine: the dotfiles reach a
  workstation when the operator applies them.

Verify: the patch is merged to `main`, and the Mayor has the merge's
commit for the operator's visits.

#### Task 2.7: the operator at Oreb (the operator; carried by the Mayor)

**Covers:** 10

After the first deploy (Task 4.7) and the merges of Tasks 1.5 and 2.6.
The Mayor sends these through the liaison as lines to paste on Oreb, with
the kit's SHA-256 from Task 1.5 beside the second.

- [ ] **Step 1: Apply the dotfiles.**
  First the checkout is brought to the merged `main`, the way the operator
  brings any dotfiles change to a workstation; where the checkout follows
  the Radicle remote that is `chezmoi git -- pull --ff-only`. The Mayor
  confirms that line with the liaison before sending it. Then:

  ```sh
  chezmoi apply --dry-run
  chezmoi apply
  ```

  The key exists from Task 3.5 and is not replaced. `seal` is now the new
  command.
- [ ] **Step 2: Install the new kit**, as step B of the sitting steps
  has it:

  ```sh
  kit=$(mktemp)
  scp babbie:face-code/outgoing/face-code-sitting-kit.tar "$kit"
  sha256sum "$kit"
  ```

  The sum is the one mailed. If it is:

  ```sh
  tar -xf "$kit" -C ~/.local/share/face-code && rm "$kit"
  sh ~/.local/share/face-code/tools/test/test-sitting.sh
  ```

  The last line reads `All the sitting script's tests pass.`
- [ ] **Step 3: Ask the key for a shell.**

  ```sh
  ssh -T -F /dev/null -i ~/.ssh/id_ed25519_sealing -o IdentitiesOnly=yes -o IdentityAgent=none -o BatchMode=yes -o StrictHostKeyChecking=yes -o GlobalKnownHostsFile=/dev/null -o UserKnownHostsFile=~/.ssh/device-tasks/known_hosts sealing@babbie.tailee4ebe.ts.net sh; echo "status $?"
  ```

  It prints `sealing: the words are due and send` and `status 2`, and
  gives no prompt.
- [ ] **Step 4: Seal.**
  With a face due on Babbie (the session of Task 4.8 names it), the face on
  the watch and Wireless debugging on: `seal`. It prints the name and ends
  with `The sealing of <name> arrived whole on Babbie.`

Verify: the operator's word, through the liaison, of the four results; and
Task 4.8 finds the archive in the sealing's inward folder.

#### Task 2.8: the operator at Mani's return (the operator; carried by the Mayor)

**Covers:** 11

When Mani is on again. The first step is change `key-off`'s own remaining
act there, done at the same visit.

- [ ] **Step 1: Remove Babbie's general key**, the line whose comment is
  `pentaxis93@babbie`, as it was removed on Oreb:

  ```sh
  cp ~/.ssh/authorized_keys ~/.ssh/authorized_keys.before-device-keys
  grep -v ' pentaxis93@babbie$' ~/.ssh/authorized_keys.before-device-keys > ~/.ssh/authorized_keys
  diff ~/.ssh/authorized_keys.before-device-keys ~/.ssh/authorized_keys
  ```

  The `diff` shows one line removed. The copy may be deleted afterwards;
  sshd does not read it.
- [ ] **Step 2: Apply the dotfiles**, with the checkout brought to the
  merged `main` as in Task 2.7:

  ```sh
  chezmoi apply --dry-run
  chezmoi apply
  ```

  It makes the second copy's key, builds `second-copy`, and enables the
  timer. The apply prints the line of the next step.
- [ ] **Step 3: Send the public half.**

  ```sh
  ssh babbie 'mkdir -p ~/device-keys' && scp ~/.ssh/id_ed25519_second_copy.pub babbie:device-keys/mani-second-copy.pub
  ```
- [ ] **Step 4: See the timer.**
  `systemctl --user list-timers second-copy.timer` lists it. Its runs fail
  until the second deploy (Task 4.10) admits the key, and that is expected:
  Babbie shows Mani as offline meanwhile.

Verify: the operator's word of the four results; `key-off`'s bead for Mani
is closed by the Mayor with the first; and Task 3.7 finds the public half
on Babbie.

### Part 3: pentaxis93-nix-config, the module, the sealing's program and the public halves

Repository pentaxis93-nix-config, `rad:z4CJuBukmtGdmNLCdVSGj5dRAWn5s`,
public, default branch `main`. It is not a rig: the Mayor makes this part's
epic beneath the change's epic, labelled `device-keys` and
`member:pentaxis93-nix-config`, with its tasks as children chained in plan
order. One hand carries Tasks 3.1 to 3.4, 3.6 and 3.7, in a worktree of a
branch of its own; the spec and this plan are on `main` before it starts.
Task 3.5 is the operator's, carried by the Mayor, and may be done at once:
its bead is made with no blocker, and Task 3.6 waits on it and on Task
3.4. The checks are `tests/run`, on whatever
Nix the machine has, one Nix command at a time, with `free -m` read first.
A change is done once its patch is merged to `main`; weforge-infra deploys
it by moving its pin (Part 4).

**Requirements**

1. One module declares, for each device task, the account, the line and the
   exchange directory of Decisions 7 and 13.
2. A task's account holds nothing: a system account with a group of its own
   and no other, no home, outside `wheel` and outside Nix's trusted users.
3. A task with no key admits nobody, and a key with no address fails the
   evaluation.
4. The sealing's program accepts exactly the words `due` and `send`, takes
   the exchange directory as its one argument, and refuses anything else by
   naming the two words.
5. `due` prints only a name valid by Decision 2, with Decision 11's
   statuses.
6. `send` holds its input to Decision 1's limits; refuses an archive that
   holds anything but regular files and directories under one relative
   `sitting-<stamp>` folder; never replaces a file; names files so that two
   sends cannot collide; leaves nothing behind when it refuses; and prints
   the archive's SHA-256.
7. The VM check proves over SSH to the VM's own sshd: the key gets no
   shell; a command that is not a word is refused and does not run; no
   terminal and no forwarding is given; a call from another address is
   refused; and the folders have Decision 7's owners and modes.
8. Babbie declares both tasks. The sealing's program is this repository's.
   The second copy's program and both tasks' addresses come from the
   consumer.
9. The README and `AGENTS.md` say what the module is, which options the
   consumer supplies, how a session names a due face and takes an archive,
   and that the checks are now ten.
10. factory-machine's spec and plan no longer promise a narrow key by which
    a session acts on a device. Their records of decisions are untouched.
11. Oreb's public half is committed and admits the sealing's key.
12. Mani's public half is committed and admits the second copy's key.
13. One line pasted on Oreb makes the sealing's key and sends its public
    half to Babbie.

#### Task 3.1: the sealing's program

**Covers:** 4, 5, 6

**Files:** create `modules/device-tasks/sealing/Cargo.toml`, `Cargo.lock`,
`rust-toolchain.toml`, `package.nix`, `src/lib.rs`, `src/main.rs`,
`tests/sealing.rs`; modify `flake.nix`, `tests/run` if it lists checks by
name.

- [ ] **Step 1: Make the crate**, in the shape of
  `modules/home/agent-shortcuts`. `Cargo.toml`:

  ```toml
  [package]
  name = "sealing"
  version = "0.1.0"
  edition = "2024"
  rust-version = "1.95"
  publish = false

  [dependencies]
  sha2 = "0.10"
  tar = { version = "0.4", default-features = false }

  [dev-dependencies]
  tempfile = "3"
  ```

  `rust-toolchain.toml` is agent-shortcuts' own. `package.nix`:

  ```nix
  { rustPlatform }:
  rustPlatform.buildRustPackage {
    pname = "sealing";
    version = "0.1.0";
    src = ./.;
    cargoLock.lockFile = ./Cargo.lock;
    meta.mainProgram = "sealing";
  }
  ```

  Make `Cargo.lock` with `cargo generate-lockfile` in the crate.
- [ ] **Step 2: Write the failing tests** in `tests/sealing.rs`. Each makes
  a temporary exchange directory with `out` and `in`, and calls the
  library's `due` and `send`. A helper builds a tar in memory with the
  `tar` crate's `Builder`. The crate's `Builder` refuses an absolute path
  and a `..`, so for those rows the helper writes the 512-byte header
  itself: the name in its first 100 bytes, the type flag, the size and the
  checksum.

  | Test | Given | Asserts |
  |---|---|---|
  | `the_names_rule_holds_its_vectors` | Decision 2's table | `valid_name` agrees with every row |
  | `no_due_file_is_status_three_and_silent` | no `out/due` | status 3, nothing printed |
  | `a_due_name_is_printed_with_a_newline` | `out/due` holds `Salt & Void` and a newline | status 0, prints `Salt & Void` and a newline |
  | `a_due_name_out_of_form_is_refused` | `out/due` holds `a/b`; again with `-rf`; again with two lines; again with 600 bytes | status 4 each, nothing printed |
  | `an_archive_is_taken_and_its_sum_printed` | a tar of `sitting-20261127T150800Z/log.txt` and `…/packages/tide-basin.apk` | status 0; prints `sha256 ` and the digest of the bytes; `in` holds exactly one file, named `sealing-<stamp>-<first 12 hex>.tar`, with the same bytes; no `.taking-` file remains |
  | `the_stamp_is_utc_from_the_clock` | `stamp(1795792080)` | `20261127T150800Z`; and `stamp(0)` is `19700101T000000Z` |
  | `two_sends_do_not_collide_and_replace_nothing` | two different archives in the same second | two files in `in`, each with its own bytes |
  | `the_same_archive_twice_is_one_file` | the same archive twice in the same second | status 0 both times, one file |
  | `a_ninth_archive_is_refused` | eight `sealing-*.tar` files already in `in` | status 5; `in` still holds eight files and no `.taking-` file |
  | `an_archive_over_the_limit_is_refused` | a reader that yields `MAX_BYTES + 1` bytes | status 6; nothing left |
  | `an_archive_with_a_symbolic_link_is_refused` | a tar with one symlink entry | status 7; nothing left |
  | `an_archive_with_a_hard_link_is_refused` | a hard-link entry | status 7 |
  | `an_archive_with_a_device_file_is_refused` | a character-device entry | status 7 |
  | `an_archive_with_an_absolute_path_is_refused` | an entry `/etc/x` | status 7 |
  | `an_archive_that_climbs_is_refused` | an entry `sitting-20261127T150800Z/../x` | status 7 |
  | `an_archive_of_two_folders_is_refused` | entries under two top folders | status 7 |
  | `a_folder_not_a_sittings_is_refused` | entries under `other/` | status 7 |
  | `input_that_is_no_archive_is_refused` | the bytes `hello`; again with no bytes | status 7 each; nothing left |
  | `an_archive_with_a_pax_header_is_refused` | a tar whose first entry is a pax extended header giving another `path` | status 7 |
  | `an_archive_with_a_gnu_long_name_is_refused` | a tar with a GNU long-name entry | status 7 |
  | `an_archive_cut_short_is_refused` | a good tar whose last file holds 4096 bytes, cut off in the middle of that file's bytes | status 7; nothing left |
  | `a_file_being_taken_counts_toward_the_eight` | seven archives and one fresh `.taking-x` in `in` | status 5 |
  | `a_taking_file_left_over_an_hour_is_removed` | a `.taking-x` changed two hours before the clock | the file is gone after a `send`, which is taken |
- [ ] **Step 3: Run them and see them fail.** `cargo test` in the crate.
- [ ] **Step 4: Write the library.** `src/lib.rs`:

  ```rust
  //! The sealing's program on Babbie: the one program Oreb's sealing key
  //! runs. It knows two words. `due` gives the name of the face that is
  //! due; `send` takes one sealing's archive. It takes nothing else from
  //! the device, and what it takes is held to an exact form.

  use sha2::{Digest, Sha256};
  use std::ffi::OsStr;
  use std::fs::{self, File, OpenOptions};
  use std::io::{self, Read, Write};
  use std::os::unix::ffi::OsStrExt;
  use std::os::unix::fs::{OpenOptionsExt, PermissionsExt};
  use std::path::{Component, Path};
  use std::time::UNIX_EPOCH;

  /// One archive's limit, and how many may wait to be taken.
  pub const MAX_BYTES: u64 = 64 * 1024 * 1024;
  pub const MAX_WAITING: usize = 8;

  const PUNCTUATION: &str = "&'-.,!?():+";

  /// Whether `name` is a face's name as the Wheel gives it. The device
  /// holds the name to the same rule before it uses it.
  pub fn valid_name(name: &str) -> bool {
      (1..=64).contains(&name.chars().count())
          && name
              .chars()
              .all(|c| c.is_alphanumeric() || c == ' ' || PUNCTUATION.contains(c))
          && name.chars().any(|c| c.is_ascii_alphanumeric())
          && !name.starts_with(['-', ' '])
          && !name.ends_with(' ')
          && !name.contains("..")
  }

  /// What a word answers: its exit status, what it prints, and what it
  /// says on stderr when it refuses.
  #[derive(Debug, PartialEq)]
  pub struct Answer {
      pub status: u8,
      pub out: String,
      pub err: &'static str,
  }

  fn printed(out: String) -> Answer {
      Answer { status: 0, out, err: "" }
  }

  pub fn refused(status: u8, err: &'static str) -> Answer {
      Answer { status, out: String::new(), err }
  }

  /// `due`: the due face's name, if a session has named one.
  pub fn due(exchange: &Path) -> Answer {
      let mut text = String::new();
      match File::open(exchange.join("out/due")) {
          Err(error) if error.kind() == io::ErrorKind::NotFound => {
              return refused(3, "");
          }
          Err(_) => return refused(4, "the due name could not be read"),
          Ok(file) => {
              if file.take(513).read_to_string(&mut text).is_err() || text.len() > 512 {
                  return refused(4, "the due name is out of form");
              }
          }
      }
      let name = text.strip_suffix('\n').unwrap_or(&text);
      if valid_name(name) {
          printed(format!("{name}\n"))
      } else {
          refused(4, "the due name is out of form")
      }
  }

  /// `YYYYMMDDTHHMMSSZ` for seconds since the epoch, in UTC.
  pub fn stamp(seconds: u64) -> String {
      let (days, rest) = (seconds / 86_400, seconds % 86_400);
      // Days to a civil date, by Howard Hinnant's algorithm.
      let z = days as i64 + 719_468;
      let era = z.div_euclid(146_097);
      let doe = z.rem_euclid(146_097);
      let yoe = (doe - doe / 1_460 + doe / 36_524 - doe / 146_096) / 365;
      let doy = doe - (365 * yoe + yoe / 4 - yoe / 100);
      let mp = (5 * doy + 2) / 153;
      let day = doy - (153 * mp + 2) / 5 + 1;
      let month = if mp < 10 { mp + 3 } else { mp - 9 };
      let year = yoe + era * 400 + i64::from(month <= 2);
      format!(
          "{year:04}{month:02}{day:02}T{:02}{:02}{:02}Z",
          rest / 3600,
          rest % 3600 / 60,
          rest % 60
      )
  }

  /// Whether `name` is a sitting's folder, `sitting-YYYYMMDDTHHMMSSZ`.
  fn sitting_folder(name: &OsStr) -> bool {
      let Some(stamp) = name.as_bytes().strip_prefix(b"sitting-") else {
          return false;
      };
      stamp.len() == 16
          && stamp[8] == b'T'
          && stamp[15] == b'Z'
          && stamp[..8].iter().chain(&stamp[9..15]).all(u8::is_ascii_digit)
  }

  /// Whether the file is one sealing's archive: regular files and
  /// directories, all under one relative sitting folder, each whole. No
  /// link, no device file, no absolute path and no `..`: a session
  /// unpacks it.
  fn one_sealing(path: &Path) -> bool {
      let Ok(file) = File::open(path) else {
          return false;
      };
      let mut archive = tar::Archive::new(file);
      // Raw entries: an extension header (pax, a GNU long name) shows as
      // an entry of its own kind and is refused. A name is then only what
      // its own header says, which every tar reads the same way.
      let Ok(entries) = archive.entries().map(|entries| entries.raw(true)) else {
          return false;
      };
      let mut folder = None;
      for entry in entries {
          let Ok(mut entry) = entry else { return false };
          let kind = entry.header().entry_type();
          if !(kind.is_file() || kind.is_dir()) {
              return false;
          }
          {
              let Ok(path) = entry.path() else { return false };
              let mut parts = path.components();
              let Some(Component::Normal(first)) = parts.next() else {
                  return false;
              };
              if !parts.all(|part| matches!(part, Component::Normal(_))) {
                  return false;
              }
              match &folder {
                  None if sitting_folder(first) => folder = Some(first.to_owned()),
                  Some(folder) if folder == first => {}
                  _ => return false,
              }
          }
          // An entry cut short is no sealing's archive.
          let size = entry.size();
          if !matches!(io::copy(&mut entry, &mut io::sink()), Ok(read) if read == size) {
              return false;
          }
      }
      folder.is_some()
  }

  /// Removes the file it names when it goes, so that a refusal leaves
  /// nothing behind.
  struct Taking<'a>(&'a Path);

  impl Drop for Taking<'_> {
      fn drop(&mut self) {
          let _ = fs::remove_file(self.0);
      }
  }

  /// `send`: one sealing's archive, from `input`, into the inward folder.
  /// `seconds` is the clock, and `unique` tells this call's own file from
  /// another's while it is being taken.
  pub fn send(exchange: &Path, input: &mut dyn Read, seconds: u64, unique: &str) -> Answer {
      let inward = exchange.join("in");
      let Ok(entries) = fs::read_dir(&inward) else {
          return refused(1, "the inward folder could not be read");
      };
      let mut waiting = 0;
      for entry in entries.filter_map(Result::ok) {
          let name = entry.file_name();
          let name = name.as_bytes();
          if name.starts_with(b".taking-") {
              // A send that was cut off leaves its file. After an hour it
              // is nobody's, and it goes; until then it counts.
              let stale = entry
                  .metadata()
                  .and_then(|data| data.modified())
                  .ok()
                  .and_then(|at| at.duration_since(UNIX_EPOCH).ok())
                  .is_some_and(|at| at.as_secs() + 3600 < seconds);
              if stale {
                  let _ = fs::remove_file(entry.path());
              } else {
                  waiting += 1;
              }
          } else if name.starts_with(b"sealing-") && name.ends_with(b".tar") {
              waiting += 1;
          }
      }
      if waiting >= MAX_WAITING {
          return refused(5, "eight archives already wait; nothing is taken");
      }

      let taking = inward.join(format!(".taking-{unique}"));
      let Ok(mut file) = OpenOptions::new()
          .write(true)
          .create_new(true)
          .mode(0o640)
          .open(&taking)
      else {
          return refused(1, "the archive could not be taken");
      };
      let _guard = Taking(&taking);
      let mut hasher = Sha256::new();
      let mut taken = 0u64;
      let mut buffer = [0u8; 64 * 1024];
      loop {
          let count = match input.read(&mut buffer) {
              Ok(0) => break,
              Ok(count) => count,
              Err(error) if error.kind() == io::ErrorKind::Interrupted => continue,
              Err(_) => return refused(1, "the archive could not be read"),
          };
          taken += count as u64;
          if taken > MAX_BYTES {
              return refused(6, "the archive is over the limit; nothing is taken");
          }
          hasher.update(&buffer[..count]);
          if file.write_all(&buffer[..count]).is_err() {
              return refused(1, "the archive could not be taken");
          }
      }
      if file.sync_all().is_err() {
          return refused(1, "the archive could not be taken");
      }
      drop(file);
      if !one_sealing(&taking) {
          return refused(7, "the input is not one sealing's archive; nothing is taken");
      }
      // Babbie's side reads the archive through the task's group.
      let _ = fs::set_permissions(&taking, fs::Permissions::from_mode(0o640));

      let digest: String = hasher.finalize().iter().map(|b| format!("{b:02x}")).collect();
      let name = format!("sealing-{}-{}.tar", stamp(seconds), &digest[..12]);
      // A hard link never replaces a file. The same name means the same
      // second and the same bytes, which is the same archive.
      match fs::hard_link(&taking, inward.join(name)) {
          Ok(()) => {}
          Err(error) if error.kind() == io::ErrorKind::AlreadyExists => {}
          Err(_) => return refused(1, "the archive could not be kept"),
      }
      printed(format!("sha256 {digest}\n"))
  }
  ```

  `src/main.rs`:

  ```rust
  use sealing::{Answer, due, refused, send};
  use std::io;
  use std::path::Path;
  use std::process::exit;
  use std::time::{SystemTime, UNIX_EPOCH};

  fn main() {
      let mut args = std::env::args_os().skip(1);
      let (Some(exchange), None) = (args.next(), args.next()) else {
          eprintln!("usage: sealing <exchange directory>");
          exit(2);
      };
      let exchange = Path::new(&exchange);
      // sshd puts what the device asked for here; the forced command is
      // this program whatever it asked.
      let word = std::env::var("SSH_ORIGINAL_COMMAND").unwrap_or_default();
      let now = SystemTime::now().duration_since(UNIX_EPOCH).unwrap_or_default();
      let Answer { status, out, err } = match word.as_str() {
          "due" => due(exchange),
          "send" => send(
              exchange,
              &mut io::stdin().lock(),
              now.as_secs(),
              &format!("{}-{}", std::process::id(), now.subsec_nanos()),
          ),
          _ => refused(2, "the words are due and send"),
      };
      print!("{out}");
      if !err.is_empty() {
          eprintln!("sealing: {err}");
      }
      exit(status.into());
  }
  ```
- [ ] **Step 5: Run the tests and see them pass**, then `cargo fmt` and
  `cargo clippy --all-targets -- -D warnings`.
- [ ] **Step 6: Wire the check.**
  In `flake.nix`'s `checks`, beside `agent-shortcuts`:
  `sealing-program = pkgs.callPackage ./modules/device-tasks/sealing/package.nix { };`.
  The package's build runs its tests, as the other crates' do.
- [ ] **Step 7: Run it.** `tests/run --check sealing-program` passes.
- [ ] **Step 8: Commit.**

Verify: `tests/run --check sealing-program` passes, and its log shows the
twenty-three tests of `tests/sealing.rs` run.

#### Task 3.2: the module, Babbie's two tasks and the VM check

**Covers:** 1, 2, 3, 7, 8

**Files:** create `modules/device-tasks.nix`,
`checks/fixtures/device-tasks/device`, `checks/fixtures/device-tasks/device.pub`;
modify `hosts/babbie/default.nix`, `checks/fixture.nix`, `checks/babbie.nix`.

- [ ] **Step 1: Make the check's test key.**
  `ssh-keygen -q -t ed25519 -N '' -C device-tasks-check -f
  checks/fixtures/device-tasks/device`. It is a test key, committed with
  its private half as `checks/fixtures/radicle/radicle` is, and admitted
  nowhere but in the check's VM.
- [ ] **Step 2: Write the failing check.**
  In `checks/fixture.nix`, give the tasks their consumer facts and the test
  key in place of the devices' own, whose private halves no check holds:

  ```nix
  pentaxis93.deviceTasks = {
    sealing = {
      key = lib.mkForce ./fixtures/device-tasks/device.pub;
      from = [ "127.0.0.1" "::1" ];
    };
    second-copy = {
      key = lib.mkForce ./fixtures/device-tasks/device.pub;
      from = [ "127.0.0.1" "::1" ];
      program = "${pkgs.writeShellScript "second-copy-stand-in" ''
        printf 'stand-in %s %s\n' "$1" "''${SSH_ORIGINAL_COMMAND-}"
      ''}";
    };
  };
  ```

  Give `fixture.nix` the `lib` and `pkgs` arguments if it lacks them. In
  `checks/babbie.nix`'s `testScript`, after the checks of the operator's
  own keys:

  ```python
  # A device task's key opens its one program in an account that holds
  # nothing (change device-keys).
  babbie.copy_from_host("${./fixtures/device-tasks/device}", "/root/device-key")
  babbie.succeed("chmod 600 /root/device-key")
  call = (
      "ssh -T -F /dev/null -i /root/device-key -o IdentitiesOnly=yes"
      " -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null"
  )
  box = "/var/lib/device-tasks/sealing"
  babbie.succeed("test \"$(id -nG sealing)\" = sealing")
  babbie.succeed("test \"$(getent passwd sealing | cut -d: -f6)\" = /var/empty")
  babbie.fail("nix config show trusted-users | grep -qw sealing")
  babbie.succeed("id -nG pentaxis93 | tr ' ' '\\n' | grep -qx sealing")
  babbie.succeed(f"test \"$(stat -c '%U %G %a' {box})\" = 'pentaxis93 sealing 750'")
  babbie.succeed(f"test \"$(stat -c '%U %G %a' {box}/out)\" = 'pentaxis93 sealing 2750'")
  babbie.succeed(f"test \"$(stat -c '%U %G %a' {box}/in)\" = 'sealing sealing 2770'")
  babbie.succeed("test \"$(grep -cv '^[[:space:]]*$' /etc/ssh/authorized_keys.d/sealing)\" -eq 1")
  babbie.succeed("grep -q '^restrict,from=\"127.0.0.1,::1\",command=\"/nix/store/[^ ]*/bin/sealing /var/lib/device-tasks/sealing\" ssh-ed25519 ' /etc/ssh/authorized_keys.d/sealing")

  # The two words, and nothing else. The due name is written under a
  # umask that gives others nothing, as a session's may be.
  babbie.succeed(f"{call} sealing@127.0.0.1 due; test $? -eq 3")
  babbie.succeed(f"su - pentaxis93 -c \"umask 077; printf 'Salt & Void\\n' > {box}/out/due.next; chmod 640 {box}/out/due.next; mv {box}/out/due.next {box}/out/due\"")
  babbie.succeed(f"test \"$(stat -c '%G %a' {box}/out/due)\" = 'sealing 640'")
  assert babbie.succeed(f"{call} sealing@127.0.0.1 due") == "Salt & Void\n"

  # The task's account writes nowhere but in its inward folder.
  babbie.fail(f"runuser -u sealing -- touch {box}/out/x")
  babbie.fail(f"runuser -u sealing -- touch {box}/x")
  babbie.fail("runuser -u sealing -- touch /var/lib/device-tasks/second-copy/in/x")
  babbie.succeed(f"{call} sealing@127.0.0.1 'touch /tmp/escaped; echo asked'; test $? -eq 2")
  babbie.fail("test -e /tmp/escaped")
  babbie.succeed(f"{call} sealing@127.0.0.1 sh; test $? -eq 2")
  babbie.succeed(f"{call} sealing@127.0.0.1; test $? -eq 2")
  babbie.succeed(f"{call} sealing@127.0.0.1 'due extra'; test $? -eq 2")

  # No terminal and no forwarding are given.
  babbie.succeed(f"{call} -tt sealing@127.0.0.1 due 2>&1 | grep -q 'PTY allocation request failed'")
  babbie.succeed(f"{call} -W 127.0.0.1:22 sealing@127.0.0.1 </dev/null 2>&1 | grep -q 'administratively prohibited'")

  # From another address the key is refused.
  other = babbie.succeed("ip -4 -o addr show scope global | awk '{print $4}' | cut -d/ -f1 | head -n 1").strip()
  babbie.fail(f"{call} sealing@{other} due")
  babbie.succeed("journalctl -u sshd --no-pager | grep -q 'not from a permitted host'")

  # One sealing's archive is taken whole, and one with a link is not.
  babbie.succeed("mkdir -p /root/a/sitting-20261127T150800Z/packages && echo log > /root/a/sitting-20261127T150800Z/log.txt")
  babbie.succeed("tar -C /root/a -cf /root/a.tar sitting-20261127T150800Z")
  want = babbie.succeed("sha256sum /root/a.tar | cut -d' ' -f1").strip()
  assert babbie.succeed(f"{call} sealing@127.0.0.1 send < /root/a.tar") == f"sha256 {want}\n"
  babbie.succeed(f"su - pentaxis93 -c 'sha256sum {box}/in/sealing-*-{want[:12]}.tar' | grep -q {want}")
  babbie.succeed("ln -s /etc/passwd /root/a/sitting-20261127T150800Z/link && tar -C /root/a -cf /root/b.tar sitting-20261127T150800Z")
  babbie.succeed(f"{call} sealing@127.0.0.1 send < /root/b.tar; test $? -eq 7")
  babbie.succeed(f"test \"$(ls -A {box}/in | wc -l)\" -eq 1")
  babbie.succeed(f"su - pentaxis93 -c 'rm {box}/in/sealing-*.tar {box}/out/due'")

  # The second copy's account runs the program the consumer gives it.
  assert babbie.succeed(f"{call} second-copy@127.0.0.1 wants") == "stand-in /var/lib/device-tasks/second-copy wants\n"
  babbie.succeed("test \"$(id -nG second-copy)\" = second-copy")
  ```

  If the VM has no second address that is global, the hand gives the node
  one in the test's node configuration and says so in a comment.
- [ ] **Step 3: Run it and see it fail.**
  `tests/run --check babbie`, after `free -m`: the evaluation fails, since
  the option does not exist.
- [ ] **Step 4: Write the module.** `modules/device-tasks.nix`:

  ```nix
  # Device tasks: a recurring task that one of the operator's devices runs
  # and for which it calls this machine. Each task's key is made on its
  # device and admitted here for an account of the task's own, which holds
  # nothing, with `restrict`, `from=` the device's addresses and the task's
  # one program as its forced command. The key so opens no shell, no
  # terminal and no forwarding, and the command a device asks for is only
  # ever read by that program, as its one word.
  #
  # A task's account and this machine's side trade files through one
  # directory with two folders. `out` is written by this machine's side,
  # the operator's account, and only read by the task's account. `in` is
  # written by the task's account, and read and cleared by this machine's
  # side, which is in the task's group for that.
  { config, lib, pkgs, ... }:
  let
    cfg = config.pentaxis93.deviceTasks;
    root = "/var/lib/device-tasks";
    line =
      name: task:
      let
        key = lib.concatStringsSep " " (
          lib.take 2 (lib.splitString " " (lib.trim (builtins.readFile task.key)))
        );
      in
      ''restrict,from="${lib.concatStringsSep "," task.from}",command="${task.program} ${task.exchange}" ${key} ${name}-device'';
  in
  {
    options.pentaxis93.deviceTasks = lib.mkOption {
      default = { };
      description = "The devices' recurring tasks, each with an account of its own that its key opens for one program.";
      type = lib.types.attrsOf (
        lib.types.submodule (
          { name, ... }:
          {
            options = {
              key = lib.mkOption {
                type = lib.types.nullOr lib.types.path;
                default = null;
                description = "The device's public key file for this task. None admits nobody.";
              };
              from = lib.mkOption {
                type = lib.types.listOf lib.types.str;
                default = [ ];
                description = "The device's tailnet addresses, the only ones the key is admitted from.";
              };
              program = lib.mkOption {
                type = lib.types.str;
                description = "Absolute path of the one program the key runs. It is given the exchange directory as its argument.";
              };
              exchange = lib.mkOption {
                type = lib.types.str;
                readOnly = true;
                default = "${root}/${name}";
                description = "The directory through which the task's account and this machine's side trade files.";
              };
            };
          }
        )
      );
    };

    config = lib.mkIf (cfg != { }) {
      assertions = lib.mapAttrsToList (name: task: {
        assertion = task.key == null || task.from != [ ];
        message = "pentaxis93.deviceTasks.${name}: a key is admitted only from the device's addresses; set from.";
      }) cfg;

      users.groups = lib.mapAttrs (_: _: { members = [ "pentaxis93" ]; }) cfg;
      # sshd runs a forced command through the account's shell, so it has
      # one; the forced command is all the shell runs.
      users.users = lib.mapAttrs (name: task: {
        isSystemUser = true;
        group = name;
        home = "/var/empty";
        shell = pkgs.bashInteractive;
        openssh.authorizedKeys.keys = lib.optional (task.key != null) (line name task);
      }) cfg;

      systemd.tmpfiles.rules = [
        "d ${root} 0755 root root -"
      ]
      ++ lib.concatLists (
        lib.mapAttrsToList (name: task: [
          "d ${task.exchange} 0750 pentaxis93 ${name} -"
          "d ${task.exchange}/out 2750 pentaxis93 ${name} -"
          "d ${task.exchange}/in 2770 ${name} ${name} -"
        ]) cfg
      );
    };
  }
  ```
- [ ] **Step 5: Declare Babbie's tasks.**
  In `hosts/babbie/default.nix`, import `../../modules/device-tasks.nix`,
  take `pkgs` among the module's arguments, and add:

  ```nix
  # The devices' recurring tasks (change device-keys). The consumer gives
  # each task its device's addresses, and the second copy its program.
  # Each key is the device's public half, committed here when the device
  # has made it; until then the task admits nobody.
  pentaxis93.deviceTasks = {
    sealing.program = "${pkgs.callPackage ../../modules/device-tasks/sealing/package.nix { }}/bin/sealing";
    second-copy = { };
  };
  ```
- [ ] **Step 6: Run the checks and see them pass.**
  `tests/run --check toplevel`, then `tests/run --check babbie`, one at a
  time, each after `free -m`.
- [ ] **Step 7: Prove the assertion.**
  With `from` removed from the fixture's sealing task, `tests/run --check
  toplevel` fails with the assertion's message. Put it back.
- [ ] **Step 8: Commit.**

Verify: `tests/run --check toplevel` and `tests/run --check babbie` pass,
and the VM check's log shows the device tasks' lines run.

#### Task 3.3: the guidance, and factory-machine's texts

**Covers:** 9, 10

**Files:** modify `README.md`, `AGENTS.md`,
`docs/superpowers/specs/2026-11-18-factory-machine-design.md`,
`docs/superpowers/plans/2026-11-18-factory-machine.md`.

- [ ] **Step 1: The README.**
  "Repository layout": the module and the sealing's crate, and
  `device-tasks` among what Babbie imports. "Consumption by weforge-infra":
  the consumer supplies `pentaxis93.deviceTasks.<task>.from` for each task
  and `pentaxis93.deviceTasks.second-copy.program`. "Checking a change":
  ten checks, with `sealing-program` in the table. A new section "Device
  tasks", for a session on Babbie and for a maintainer: what a device task
  is and why the device calls Babbie; the line and the account; the two
  folders with Decision 7's table; the sealing's two files and their form
  from Decision 11, with the exact lines by which a session names a due
  face, takes an archive and clears both; the name's rule; and how a new
  device's key is admitted, by committing its public half under
  `hosts/babbie/device-keys/`.
- [ ] **Step 2: `AGENTS.md`.**
  Add `device-tasks` to the modules Babbie imports, `sealing-program` to
  the checks, and the two consumer-supplied options to the paragraph that
  lists them.
- [ ] **Step 3: factory-machine's six texts.**
  Each is a text that rests on a key no longer planned, and none is a
  record of a decision. Decision 4's opening paragraph says what holds now
  and is brought true; the dated list beneath it, "The decision's record,
  in order", is the record and stays untouched.
  - Spec, decision 4's opening paragraph: "Until narrow keys exist (change
    device-keys), what a step needs on the devices is done by the
    operator's hand" becomes: what a step needs on the devices is done by
    the operator's hand, from a command a session hands them; change
    `device-keys` gave the two recurring tasks to the devices themselves,
    which call this machine, and no key lets a session act on a device.
  - Spec, "Until both are moved, … by the operator's hand, or by a narrow
    key once one exists": by the operator's hand.
  - Spec, the operator's acts, "Run by hand, until narrow keys exist, what
    a step needs on their devices": run by hand what a step needs on their
    devices.
  - Plan, three places, "by the operator's hand, or by a narrow key once
    one exists": by the operator's hand.
- [ ] **Step 4: Check.**
  `git grep -n -i "narrow key" -- docs/superpowers/specs/2026-11-18-factory-machine-design.md docs/superpowers/plans/2026-11-18-factory-machine.md`
  prints nothing.
- [ ] **Step 5: Commit.**

Verify: the `git grep` of step 4 prints nothing; the README's "Device
tasks" section, read alone, lets a session name a due face and take an
archive.

#### Task 3.4: the patch, its checks, the review and the merge

**Covers:** 7

- [ ] **Step 1: Run the whole suite.** `tests/run`, after `free -m`.
- [ ] **Step 2: Open the patch** by the radicle skill, have it reviewed by
  a session that wrote none of it, and merge it by the ship skill.
- [ ] **Step 3: Mail the Mayor the merge's commit**, which Task 4.3 pins.

Verify: the patch is merged to `main`, and `tests/run` passed on its head.

#### Task 3.5: the operator's line on Oreb (the operator; carried by the Mayor)

**Covers:** 13

It needs nothing built and may be done at once. The Mayor sends this one
line through the liaison, to paste on Oreb:

- [ ] **Step 1: Make the key and send its public half.**

  ```sh
  [ -e ~/.ssh/id_ed25519_sealing ] || ssh-keygen -q -t ed25519 -N '' -C oreb-sealing -f ~/.ssh/id_ed25519_sealing; ssh babbie 'mkdir -p ~/device-keys' && scp ~/.ssh/id_ed25519_sealing.pub babbie:device-keys/oreb-sealing.pub
  ```

  It is the command the dotfiles run when they are applied, so their later
  apply finds the key and leaves it. The private half stays on Oreb.

Verify: on Babbie, `~/device-keys/oreb-sealing.pub` is one line that starts
`ssh-ed25519 ` and ends ` oreb-sealing`.

#### Task 3.6: Oreb's public half

**Covers:** 11

**Files:** create `hosts/babbie/device-keys/oreb-sealing.pub`; modify
`hosts/babbie/default.nix`.

- [ ] **Step 1: Read what arrived.**
  `~/device-keys/oreb-sealing.pub` is one line of three fields: the type
  `ssh-ed25519`, the key, and the comment `oreb-sealing`. Anything else is
  refused and told to the Mayor.
- [ ] **Step 2: Commit it** as `hosts/babbie/device-keys/oreb-sealing.pub`,
  and set `sealing.key = ./device-keys/oreb-sealing.pub;` in Babbie's
  declaration.
- [ ] **Step 3: Check.** `tests/run --check toplevel`, then `tests/run
  --check babbie`. The fixture's test key still stands in the check, by
  its `mkForce`.
- [ ] **Step 4: Patch, review and merge**, and mail the Mayor the merge's
  commit for Task 4.6.

Verify: the merge is on `main`, with the public half and Babbie's
declaration naming it.

#### Task 3.7: Mani's public half

**Covers:** 12

After Task 2.8. It is Task 3.6 for `~/device-keys/mani-second-copy.pub`,
whose comment is `mani-second-copy`:

- [ ] **Step 1: Read what arrived**, by Task 3.6's rule.
- [ ] **Step 2: Commit it** as
  `hosts/babbie/device-keys/mani-second-copy.pub`, and set
  `second-copy.key = ./device-keys/mani-second-copy.pub;`.
- [ ] **Step 3: Check, patch, review and merge**, and mail the Mayor the
  merge's commit for Task 4.9.

Verify: the merge is on `main`, with the public half and Babbie's
declaration naming it.

### Part 4: weforge-infra, the second copy's words, the service, the addresses and the deploys

Repository weforge-infra, rig `weforge-infra`, default branch `main`, at
`a95d77a` when this was planned. derive makes this part's beads. One hand
carries Tasks 4.1 to 4.6 and 4.9; the deploys are the Mayor's to schedule
and the operator's hand; the proofs are a hand's. Every check runs through
`tests/run`, never a bare `nix` or `cargo`, one Nix command at a time, with
`free -m` read first. No test of this repository runs until the Mayor says
main-call-cost's windows are done. Rust starts a process only through
`weforge_ops::run::Cmd`; this part's new code starts none.

**Requirements**

1. The ops crate has a program `second-copy` that accepts exactly the words
   `wants` and `holds`, with the exchange directory as its one argument and
   Decision 11's statuses.
2. `wants` prints the list the service wrote and keeps what it gave as
   `in/offered`. `holds` holds every line to `parse_held`'s form and the
   report to 1 MiB, replaces `in/held` whole by writing and renaming, and
   leaves the old report when it refuses.
3. The service writes `out/wants` whole and reads `in/held`. Nothing on
   Babbie connects to Mani: the configuration has no SSH destination, the
   unit needs no SSH client, and `SECOND_SCRIPT` is gone.
4. With a fresh report (Decision 12), each gap the report shows is named by
   its kind, tolerated for 30 minutes from the first fresh report that
   showed it, and fails the unit after that, as today. A head Mani holds is
   no gap when it is this node's head now or the head Mani was last given.
5. With no fresh report, the service prints Decision 12's offline line,
   counts no gap of Mani's, and does not fail. A fault on Babbie's own side
   fails the unit as today.
6. Babbie's configuration gives the module the second copy's program and
   each task's addresses, and a policy check holds each task's account to
   its one line and to no privilege.
7. The ops tests, the VM subtest and the policy checks cover the above.
8. The operations text and `AGENTS.md` describe the second copy as it is,
   and no text in the repository promises a narrow key by which a session
   acts on a workstation.
9. The pin of pentaxis93-nix-config moves to the module, then to Oreb's
   key, then to Mani's key.
10. The first deploy puts the sealing's side and the second copy's side on
    Babbie.
11. After it: a sealing arrives whole, the sealing's key is refused a
    shell, Babbie's own key is still refused on Oreb, and the second-node
    unit is not failed while Mani is off.
12. The second deploy admits Mani's key.
13. After it: Mani's first report shows it present, and the unit is active.

#### Task 4.1: the program's two words

**Covers:** 1, 2, 7

**Files:** create `ops/src/second_copy.rs`, `ops/src/bin/second-copy.rs`;
modify `ops/src/lib.rs`, `ops/Cargo.toml`, `ops/tests/` as the crate's
tests are laid out.

- [ ] **Step 1: Read** `ops/src/second_node.rs` (`parse_held`, `rid`,
  `valid_oid`), `ops/src/bin/second-node.rs` and how `ops/Cargo.toml`
  declares a binary.
- [ ] **Step 2: Write the failing tests**, as in-file tests of
  `ops/src/second_copy.rs`, each on a temporary exchange directory:

  | Test | Given | Asserts |
  |---|---|---|
  | `wants_prints_the_list_and_keeps_what_it_gave` | `out/wants` holds two lines | status 0; prints the file's bytes; `in/offered` holds the same bytes |
  | `wants_with_no_list_is_status_three` | no `out/wants` | status 3; nothing printed; no `in/offered` |
  | `holds_keeps_a_report_whole` | two lines in `parse_held`'s form | status 0; `in/held` holds exactly the input; no `in/held.next` remains |
  | `holds_replaces_the_last_report` | a report, then another | `in/held` holds the second |
  | `a_line_out_of_form_keeps_the_old_report` | a report, then one with a line `rad:zOne yes` | status 4; `in/held` still holds the first |
  | `an_option_as_a_repository_is_refused` | a line `--help kept no no -` | status 4 |
  | `a_report_over_the_limit_is_refused` | 1 MiB and one byte | status 4; the old report stays |
  | `an_empty_report_is_kept` | no bytes | status 0; `in/held` is empty: Mani holds a list of none |
  | `any_other_word_is_refused` | the word `sh`; the empty word; `wants extra` | status 2 each; stderr names the two words |
- [ ] **Step 3: Run them and see them fail**: `tests/run --check ops`.
- [ ] **Step 4: Write the module and the binary.**
  `ops/src/second_copy.rs` has `pub fn wants(exchange: &Path) -> Answer`
  and `pub fn holds(exchange: &Path, input: &mut dyn Read) -> Answer`, with
  `Answer` holding a status, what is printed and what is said on stderr.
  `wants` reads `out/wants` (at most 1 MiB), writes it as `in/offered.next`
  and renames it to `in/offered`, then prints it. `holds` reads at most
  1 MiB and one byte, refuses more, requires the text to pass
  `second_node::parse_held`, writes it as `in/held.next`, syncs it, and
  renames it to `in/held`. Each file it writes has mode 0640, set
  explicitly, so that Babbie's side reads it through the task's group. The binary takes the exchange directory as its
  one argument and the word from `SSH_ORIGINAL_COMMAND`, which must equal
  `wants` or `holds` exactly; anything else is status 2 and the line
  `second-copy: the words are wants and holds` on stderr. It starts no
  process. Declare the binary in `ops/Cargo.toml` as `second-node` is.
- [ ] **Step 5: Run the tests and see them pass**: `tests/run --check ops`.
- [ ] **Step 6: Commit.**

Verify: `tests/run --check ops` passes with the nine tests of
`second_copy.rs` among it.

#### Task 4.2: the service reads the exchange

**Covers:** 3, 4, 5, 7

**Files:** modify `ops/src/second_node.rs`, `ops/src/bin/second-node.rs`,
`ops/tests/second_node.rs`.

- [ ] **Step 1: Write the failing tests.**
  In the in-file tests, with the `Fake` world, and in
  `ops/tests/second_node.rs`, with the fixture on disk and no fake `ssh`:

  | Test | Given | Asserts |
  |---|---|---|
  | `the_list_is_written_whole_for_the_second_node` | two private repositories | `out/wants` holds one line for each, `rad:<rid> <head>`; no `out/wants.next` remains |
  | `a_fresh_report_that_holds_every_head_prints_nothing` | `in/held` changed now, each head held | nothing printed; `Ok` |
  | `a_fresh_report_names_each_gap_by_its_kind` | a fresh report with one line `failed`, one not present, one behind | the three sentences of today: no seeding policy, does not hold it, lacks this node's head; each `(for 0 of the 30 minutes tolerated)`; `Ok` |
  | `a_repository_the_report_omits_is_a_gap` | a fresh report without one repository | `did not answer for it` |
  | `a_gap_past_the_tolerance_fails` | the same gap first seen 31 minutes ago | `lacking:` without the tolerance; `Err` with today's text |
  | `a_head_the_second_node_was_last_given_is_no_gap` | this node's head has moved; `in/offered` holds the earlier head, which the report holds | nothing printed |
  | `a_head_neither_given_nor_current_is_a_gap` | the report holds a third head | `lacks this node's head` |
  | `no_report_is_offline_and_fails_nothing` | no `in/held` | prints `offline: mani has never reported`; `Ok`; no gap of Mani's remembered |
  | `a_stale_report_is_offline_with_its_time` | `in/held` changed 601 seconds ago, showing gaps | prints `offline: mani has not reported since <UTC time>`; `Ok`; none of its gaps counted |
  | `a_report_600_seconds_old_is_fresh` | by the world's clock, changed exactly 600 seconds ago | its gaps are named |
  | `a_returning_second_node_starts_with_the_tolerance_whole` | a gap remembered from an hour ago; then a run with the report stale; then a fresh report with the same gap | the fresh run prints `(for 0 of the 30 minutes tolerated)` |
  | `a_fault_of_this_nodes_own_fails_while_the_second_is_offline` | a repository Babbie cannot open to the second node, first seen 31 minutes ago, and no report | the gap's sentence of today; `Err` |
  | `a_report_out_of_form_is_an_error_of_the_run` | `in/held` holds a bad line | `Err`, naming the unexpected answer |
  | `the_configuration_has_no_ssh_destination` | a TOML with `ssh` under `[second]` | refused, naming the key; and one with `exchange` and `fresh_minutes` parses |
- [ ] **Step 2: Run them and see them fail.**
- [ ] **Step 3: Change the configuration.**
  `Second` loses `ssh`. `Config` gains `exchange: PathBuf` and `fresh:
  Duration`, from the TOML keys `exchange` and `fresh_minutes` (1 to 1440).
  A key `ssh` is refused, so that an old file is not read as a new one.
- [ ] **Step 4: Change the world.**
  In `trait World`, `second(wants)` gives way to two methods:

  ```rust
  /// Writes the list the second node is to hold, whole.
  fn offer(&self, wants: &[(String, Option<String>)]) -> Result<()>;
  /// What the second node last said it holds.
  fn report(&self) -> Result<Report>;
  ```

  ```rust
  pub enum Report {
      /// A report no older than the configured freshness, and the heads
      /// the second node was last given.
      Fresh { held: Vec<Held>, offered: BTreeMap<String, Option<String>> },
      /// No report, or one too old to speak for the second node now; the
      /// time of the last one, if there was one.
      Offline(Option<i64>),
  }
  ```

  `System::offer` writes `<exchange>/out/wants.next`, one line `rad:<rid>
  <head or ->` for each, with mode 0640 set explicitly, and renames it to
  `out/wants`. `System::report`
  reads `<exchange>/in/held`: absent is `Offline(None)`; changed more than
  `fresh` ago is `Offline(Some(its time))`; else `Fresh`, with `held` from
  `parse_held` and `offered` from `in/offered`, an absent `offered` being
  empty. It starts no process. A report's age is counted from the world's
  own clock, `now()`, so that a test sets the clock and the file's time
  and does not wait on the real one.
- [ ] **Step 5: Change the run.**
  In `run`, where it called `world.second(&wants)`: call
  `world.offer(&wants)?`, then `world.report()?`. For `Fresh`, go through
  each repository as today, with one change: a held head is no gap when it
  equals this node's head now or the head `offered` has for that
  repository. For `Offline`, write the offline line of Decision 12 and add
  no gap of the second node's. Gaps of this node's own (an identity it
  cannot read, a repository it cannot open to the second node, a head it
  cannot read) are gathered before, as today, and are counted either way.
  The tolerance's file is unchanged: a repository with no gap in a run is
  forgotten, which is what gives a returning second node the tolerance
  whole.
- [ ] **Step 6: Remove what reached Mani.**
  `SECOND_SCRIPT`, `System`'s `ssh` program and `with_programs`' third
  argument, and the fake `ssh` of `ops/tests/second_node.rs`. The test
  "an unreachable second node is an error" gives way to the offline tests.
- [ ] **Step 7: Run the tests and see them pass**: `tests/run --check ops`.
- [ ] **Step 8: Commit.**

Verify: `tests/run --check ops` passes; `git grep -n -E "SECOND_SCRIPT|sh
-s" -- ops` prints nothing.

#### Task 4.3: Babbie's configuration, the pin and the policy check

**Covers:** 6, 7, 9

**Files:** modify `flake.nix`, `flake.lock`, `os/guest/babbie/default.nix`,
`os/checks.nix`, `tests/nixos/guest-babbie.nix`.

- [ ] **Step 1: Move the pin** of `pentaxis93-nix-config`: set the `rev=`
  in the input's URL in `flake.nix` to the merge of Task 3.4, and bring
  `flake.lock` to it with `bin/nix flake lock`.
- [ ] **Step 2: Read the devices' addresses**, on Babbie:
  `tailscale ip -4 oreb`, `tailscale ip -6 oreb`, `tailscale ip -4 mani`,
  `tailscale ip -6 mani`. They are tailnet addresses, not secrets; the
  dotfiles already publish the IPv4 ones.
- [ ] **Step 3: Give the module its consumer facts**, in
  `os/guest/babbie/default.nix`, inside `pentaxis93 = { … }`:

  ```nix
  # The devices' tasks (change device-keys): each key is admitted only
  # from its device's tailnet addresses, and the second copy's key runs
  # the ops crate's program.
  deviceTasks = {
    sealing.from = [ "<Oreb's IPv4>" "<Oreb's IPv6>" ];
    second-copy = {
      from = [ "<Mani's IPv4>" "<Mani's IPv6>" ];
      program = "${ops}/bin/second-copy";
    };
  };
  ```
- [ ] **Step 4: Change the service's declaration.**
  The `second` attribute set loses `ssh`. `second-node.toml` gains
  `exchange = "${config.pentaxis93.deviceTasks.second-copy.exchange}"` and
  `fresh_minutes = 10`, and loses the `ssh` line. The unit's `path` loses
  `pkgs.openssh`; its `ReadWritePaths` gains the exchange's `out` folder.
  Rewrite the comment above the service: the run lets the second node read
  each private repository and writes the list; the second node fetches and
  reports by its own call; a second node that is off shows as offline and
  fails nothing.
- [ ] **Step 5: The policy checks**, in `os/checks.nix`:
  - the check that parses `second-node.toml`: it asserts the DID, the
    exchange directory and `fresh_minutes`, and that the file has no `ssh`
    key and the unit's path no SSH client;
  - a new check in the shape of the host reading's: every account under
    `pentaxis93.deviceTasks` on Babbie is a system account whose group is
    its own name, with no extra group, outside `wheel` and outside Nix's
    trusted users; its authorized keys are exactly the one line of
    Decision 13 when it has a key, and none when it has none; no key file
    is set; and the tasks are exactly `sealing` and `second-copy`.
- [ ] **Step 6: The VM subtest**, `second node` in
  `tests/nixos/guest-babbie.nix`. It runs the unit after `rad init
  --private` and asserts, in order:
  - the journal has `allowed mani to read it` and `offline: mani has never
    reported`, the unit is not failed, and `out/wants` holds the
    repository's id;
  - a report given through the program as the task's account,
    `runuser -u second-copy -- env SSH_ORIGINAL_COMMAND=holds <program>
    <exchange>`, with the line `rad:<rid> kept no no -`, makes the next run
    print `mani does not hold it (for 0 of the 30 minutes tolerated)`;
  - with the gap made old in the state file, the unit fails;
  - with `in/held` aged past ten minutes (`touch -d '11 minutes ago'`), the
    next run prints `offline: mani has not reported since` and the unit
    succeeds.
- [ ] **Step 7: Run the checks**, one at a time, each after `free -m`:
  `tests/run --check ops`, then the policy checks' name, then
  `tests/run --check guest-babbie`.
- [ ] **Step 8: Commit.**

Verify: the three checks pass; the rendered `second-node.toml` holds the
exchange directory and no SSH destination.

#### Task 4.4: the texts

**Covers:** 8

**Files:** modify `docs/operations.md`, `AGENTS.md`, `docs/bootstrap.md`,
`docs/recovery.md`.

- [ ] **Step 1: Rewrite "Private repositories' second node"** in
  `docs/operations.md` for the reader who operates Babbie. It says, in
  this order: why every private repository is held twice, and that the
  second copy uses Mani when Mani is there; what Babbie's service does
  each run (lets Mani read, writes the list); what Mani does by its own
  timer, declared in the operator's dotfiles (asks, fetches from Babbie's
  node, reports); that nothing on Babbie connects to Mani, and that Mani's
  key opens one program with two words; what a run prints, with the
  offline line and each gap's sentence; the tolerance; what a failed unit
  means, a gap that Babbie can see for itself or that a present Mani
  reported; how to read the unit; the planned health check, which takes
  that meaning; and how a repository is removed from both. The paragraph on
  `key-off` and a narrow key to come goes.
- [ ] **Step 2: `AGENTS.md`'s passage on the second node** (about lines 413
  to 425): the same facts in its own length.
- [ ] **Step 3: The other five texts.**
  `AGENTS.md` near line 9, `docs/bootstrap.md` near 213,
  `docs/operations.md` near 314 and 2069, `docs/recovery.md` near 8: each
  "by their own hand, or by a narrow key once one exists" becomes "by
  their own hand". No session logs into Oreb or Mani, and no key is
  planned by which one would.
- [ ] **Step 4: Check.** `git grep -n -i "narrow key"` prints nothing.
- [ ] **Step 5: Commit.**

Verify: `git grep -n -i "narrow key"` prints nothing; the operations
section read alone says what a failed unit means and what an offline line
means.

#### Task 4.5: the patch, its checks, the review and the merge

**Covers:** 7

- [ ] **Step 1: Run the whole suite**: `tests/run`, after `free -m`, once
  the Mayor has said the windows are done.
- [ ] **Step 2: Open the patch**, have it reviewed by a session that wrote
  none of it, and merge it by the ship skill. A merge changes no machine.
- [ ] **Step 3: Mail the Mayor** the merge's commit.

Verify: the patch is merged to `main`, and `tests/run` passed on its head.

#### Task 4.6: the pin moves to Oreb's key

**Covers:** 9

After Task 3.6.

- [ ] **Step 1: Move the pin** to Task 3.6's merge, with the lock.
- [ ] **Step 2: Check, patch, review and merge**: `tests/run`, then the
  patch. The policy check now finds the sealing's one line.
- [ ] **Step 3: Mail the Mayor** that the first deploy can be scheduled.

Verify: the merge is on `main`, and Babbie's evaluated configuration gives
the account `sealing` one authorized line from Oreb's addresses.

#### Task 4.7: the first deploy (the Mayor; the operator's hand; the deploy)

**Covers:** 10

Labelled `deploy`. It changes Babbie's configuration and so restarts
Babbie. The Mayor schedules it at a seam, by weforge-infra's own route
(`docs/operations.md`, "Deploy and roll back"), and may let it ride
another restart deploy.

- [ ] **Step 1: Before it.**
  Task 4.6 is merged and `tests/run` passed on the merged commit. Part 1's
  and Part 2's patches are open and reviewed, and stay unmerged until the
  deploy is done: the deploy itself changes nothing of the daily sealing.
- [ ] **Step 2: The deploy.**
  The Mayor sends the operator the proposal that waits, with the commands
  of weforge-infra's route to copy on Oreb.
- [ ] **Step 3: After it, on Babbie.**
  `id sealing` and `id second-copy` answer;
  `stat -c '%U %G %a' /var/lib/device-tasks/sealing/in` prints
  `sealing sealing 2770`; `id -nG pentaxis93` holds both groups;
  after the service's next run, `systemctl is-failed
  weforge-second-node.service` does not print `failed`, and its journal
  ends with `offline: mani has never reported`.

Verify: the four results of step 3, noted on the part's bead.

#### Task 4.8: the proof of the sealing, and of a Mani that is off

**Covers:** 11

After Task 4.7, the merges of Tasks 1.5 and 2.6, and with Task 2.7. The
first sealing by the new `seal` is a day's real sealing, run by the
entry's own routine. The Mayor tells the liaison the day, since the daily
sealing changes with it.

- [ ] **Step 1: The sealing arrived whole.**
  The session of the day's entry names the due face and, after the
  operator's `seal`, finds one archive in
  `/var/lib/device-tasks/sealing/in`. Its `sha256sum` begins with the 12
  hex digits in its name, and `tar -tf` lists one `sitting-<stamp>` folder.
- [ ] **Step 2: The key was refused a shell.**
  The operator's word from Task 2.7, step 3: the line naming the two words
  and `status 2`.
- [ ] **Step 3: Babbie's own key is still refused on Oreb.**
  This is `key-off`'s own proof, made again, by a session on Babbie:
  `ssh -o BatchMode=yes -o ConnectTimeout=10 pentaxis93@oreb.tailee4ebe.ts.net true`.
  It ends with `Permission denied (publickey)` while the tailnet still
  lets Babbie reach Oreb's port, and with a timeout once factory-machine's
  tag has ended that reach; either is the refusal. A login that succeeds is
  the proof failing: the session does nothing further on Oreb and tells the
  Mayor at once.
- [ ] **Step 4: The unit is not failed while Mani is off.**
  `systemctl is-failed weforge-second-node.service`, and the journal's
  offline line.
- [ ] **Step 5: Note the four** on the part's bead, with the times, for the
  build's final report.

Verify: the four results are noted, each with the command and what it
printed.

#### Task 4.9: the pin moves to Mani's key

**Covers:** 9

After Task 3.7. It is Task 4.6 for Task 3.7's merge.

- [ ] **Step 1: Move the pin**, with the lock.
- [ ] **Step 2: Check, patch, review and merge.**
- [ ] **Step 3: Mail the Mayor** that the second deploy can be scheduled.

Verify: the merge is on `main`, and the account `second-copy` has one
authorized line from Mani's addresses.

#### Task 4.10: the second deploy (the Mayor; the operator's hand; the deploy)

**Covers:** 12

Labelled `deploy`. It restarts Babbie, as the first does, and is scheduled
the same way. It runs on Oreb or on Mani.

- [ ] **Step 1: Before it.** Task 4.9 is merged and `tests/run` passed on
  the merged commit.
- [ ] **Step 2: The deploy**, by the proposal that waits.
- [ ] **Step 3: After it.**
  `grep -c . /etc/ssh/authorized_keys.d/second-copy` prints 1.

Verify: step 3's result, noted on the part's bead.

#### Task 4.11: the proof of the second copy

**Covers:** 13

After Task 4.10, within ten minutes of it, with Mani on.

- [ ] **Step 1: Mani reports.**
  `/var/lib/device-tasks/second-copy/in/held` exists and is younger than
  ten minutes; `in/offered` holds the list.
- [ ] **Step 2: The unit is active.**
  After the service's next run its journal has no `offline:` line, and
  `systemctl is-failed weforge-second-node.service` does not print
  `failed`. Any gap it names is under the tolerance while Mani fetches,
  and is gone within the half hour.
- [ ] **Step 3: Mani's key is refused a shell.**
  The operator pastes on Mani, at their convenience:
  `ssh -T -F /dev/null -i ~/.ssh/id_ed25519_second_copy -o IdentitiesOnly=yes -o IdentityAgent=none -o BatchMode=yes -o StrictHostKeyChecking=yes -o GlobalKnownHostsFile=/dev/null -o UserKnownHostsFile=~/.ssh/device-tasks/known_hosts second-copy@babbie.tailee4ebe.ts.net sh; echo "status $?"`
  It prints `second-copy: the words are wants and holds` and `status 2`.
- [ ] **Step 4: Babbie's own key is refused on Mani.**
  `key-off`'s proof for Mani, by a session on Babbie, after the operator
  has removed the key (Task 2.8):
  `ssh -o BatchMode=yes -o ConnectTimeout=10 pentaxis93@mani.tailee4ebe.ts.net true`
  ends with `Permission denied (publickey)`, or with a timeout once the
  tailnet no longer lets Babbie reach Mani's port. A login that succeeds is
  the proof failing: the session does nothing further on Mani and tells the
  Mayor at once.
- [ ] **Step 5: Note the four** on the part's bead.

Verify: the four results are noted, each with the command and what it
printed.

### Part 5: weforge-method, the delivery text

Repository weforge-method, rig `weforge-method`, default branch `main`.
derive makes this part's beads. It is one sentence of text, delivered by
ship like any text change. No deploy: its merge moves the pin and nothing
is deployed.

**Requirements**

1. `docs/delivery.md` no longer says that a deploy which restarts Babbie
   may run by a narrow key; it runs by the operator's hand.

#### Task 5.1: the delivery text

**Covers:** 1

**Files:** modify `docs/delivery.md`.

- [ ] **Step 1: Change the sentence** near line 105: "It therefore runs on
  Oreb or Mani by the operator's hand, or by a narrow key once one exists;
  no session logs into those machines" becomes "It therefore runs on Oreb
  or Mani by the operator's hand; no session logs into those machines".
- [ ] **Step 2: Check.** `git grep -n -i "narrow key"` prints nothing in
  the repository's current texts; a hit in a record of decisions is left.
- [ ] **Step 3: Patch and merge** by the ship skill.

Verify: the patch is merged, and `git grep -n -i "narrow key" --
docs/delivery.md` prints nothing.

## The beads

Parts 4 and 5 are rigs' parts, and derive makes their beads once this plan
is merged:

```sh
gc weforge-method derive docs/superpowers/plans/2026-11-27-device-keys.md --part 4
gc weforge-method derive docs/superpowers/plans/2026-11-27-device-keys.md --part 5
```

Parts 1, 2 and 3 are in repositories that are not rigs. Their beads are
made by CONTRIBUTING's planning moment: each part an epic beneath the
change's epic in the city's scope, labelled `device-keys` and
`member:<repository>`, and each task a child of its part, carrying the
slug, at the epic's priority, chained in plan order. Tasks 4.7 and 4.10
also carry the label `deploy`, and with them the change gains a deploy
phase bead.

The chain within a part is not the whole order. [The order](#the-order)
names what waits across parts, and the Mayor holds it: Task 4.3 on Task
3.4; Task 4.6 on Task 3.6; Tasks 1.5 and 2.6 on the first deploy, Task
4.7; Task 2.7 on Tasks 1.5 and 2.6; and the tasks of Mani's return on
Mani. One task leaves its part's chain: Task 3.5, the operator's line, is
made with no blocker, so that it can be carried at once, and Task 3.6
waits on it and on Task 3.4.

## What the Mayor acts on

- **The deploys restart Babbie.** The spec expected none to. Both are the
  operator's hand on the Mayor's schedule, and the spec now says so. The
  operator has not been told; it is the Mayor's to carry through the
  liaison.
- **The order differs from the spec's first list.** The sealing's key is
  made by one pasted line before anything is built, and the dotfiles are
  applied on Oreb only after the first deploy, at the visit of Task 2.7, so
  that the daily sealing by today's route never breaks. The spec's list now
  reads this way.
- **The spec gained a `Non-goals` section**, which derive reads. It states
  only what the spec already put outside the change.
- **The window after the first deploy.** Parts 1 and 2 merge only after
  the deploy, so the deploy changes nothing of the daily sealing. Between
  the merge of Part 1 (Task 1.5) and the operator's visit (Task 2.7),
  escapewheel.org's routine names a `seal` that Oreb does not yet have. The
  Mayor keeps the two close and lets no sealing fall between them.
- **The line that brings the dotfiles to a workstation** (Tasks 2.7 and
  2.8) is the operator's own habit, which no text of the dotfiles states.
  The plan gives `chezmoi git -- pull --ff-only` and asks the Mayor to
  confirm it with the liaison before it is sent.
- **The name's rule asks for at least one ASCII letter or digit**, because
  the kit makes a face's file name from those alone. A working named
  wholly in another script would be refused by `seal`, and would need the
  kit's naming changed first.
- **The sitting script's language** (Decision 9). The unattended form is
  added in POSIX sh, the script's own language. If face-code did not raise
  that language with the operator, ADR 0014 asks that it be raised.
- **Left for a later word**: removing the sitting script's interactive
  form, which nothing reaches after this change; and renaming
  escapewheel.org's script, steps and kit to follow the word sealing.
- **The tailnet addresses** of the two devices go into weforge-infra's
  configuration (Task 4.3). They are no secrets, and the dotfiles publish
  the IPv4 ones; the Mayor may still want them supplied another way.
- **`key-off`'s bead for Mani** closes with Task 2.8's first step.

## The review's round

A session that wrote none of the plan read it and the spec against the
five repositories on 2026-11-27, on Sonnet, read-only, with no test or
build run. It found no blocker. It found sound: the name's rule in both
crates against every vector, the stamp's arithmetic, `send`'s taking and
keeping, the module's line and modes, `seal`'s handling of the name and of
each status, the forms across the parts, derive's form, and the
repositories' facts as cited. Its findings were each checked against the
sources and taken as follows.

Taken:

- The merges of Parts 1 and 2 come after the first deploy, not before, so
  that no apply of the dotfiles can break the sealing in between; and Task
  3.5 is made with no blocker.
- `out` passes its group on (mode 2750), and each side writes its files
  with mode 0640: under a umask that gives others nothing, the task's
  account could not have read a due name. The VM check writes the name
  under such a umask, and `seal` names the status for it.
- The unattended form could still reach a question from inside a command
  substitution, when the watch drops mid-copy. `find_watch` now fails
  there, with two tests of a drop.
- The two lines are written only when the sitting ends with status 0 and
  the archive was packed.
- The tests' scenarios for a changed port follow the script's own existing
  test, and the row that could not see stdout is gone.
- Babbie's host key is read with `ssh-keyscan` on Babbie; its file is not
  where the plan first said.
- `send` counts files being taken toward the eight and removes one left
  over an hour; `one_sealing` reads raw entries, so an archive with a pax
  header or a GNU long name is refused, and reads each entry to its end,
  so one cut short is refused; the tests that need a path the crate's
  builder refuses write the header themselves.
- Mani's unit sets its `PATH`; the build script shows its guard; the key
  script is tested by running it; the pins' folder is private.
- The VM check proves each refusal by its own message, and that the task's
  account writes nowhere but its inward folder.
- The reviewer then read the fixes, and found one test's archive cut too
  late to cut a file short; it now cuts within a file's bytes.
- The routine's lines take a name with an apostrophe and the newest of
  several archives.
- Smaller points: the limit's reasoning, the files' modes in the ops
  crate, the freshness test's clock, which paragraph of factory-machine's
  decision 4 is the record, and how this plan's parts relate to the
  spec's.

Taken another way, with the reason:

- *A session's `ssh` to a workstation in the two proofs.* The review asked
  that no session connect to a workstation at all. The step is `key-off`'s
  own proof, which the spec asks to be made again, and its point is the
  refusal. It stays, with both outcomes that count as a refusal named, and
  with what a session does if it is not refused.
- *The build at every apply.* The review asked for a script that runs only
  when the crate changes. It stays at every apply, as the dotfiles' other
  installers do: cargo rebuilds only what changed, and no hash has to be
  kept in step.
- *The line that brings the dotfiles to a workstation.* The review found
  that no text of the dotfiles states it. The plan cannot settle the
  operator's own habit, so it gives the line and has the Mayor confirm it.

Not checked by the review, and so by nobody yet: that the Rust compiles
and passes clippy, how chezmoi's `workingTree` reads in the operator's
setup, and the tailnet's policy. Each task's own tests and steps meet the
first two.
