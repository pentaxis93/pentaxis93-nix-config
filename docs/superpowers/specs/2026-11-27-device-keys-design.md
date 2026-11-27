# Device keys: a device's recurring task calls Babbie with a key that opens one program

Date: 2026-11-27. Status: the design was approved section by section by the
liaison as the operator's envoy on 2026-11-27; the finished spec waits for
its outside review and for the operator's reading of "Answered from
silence", under their standing decision on an envoy spec. Slug:
`device-keys`. Home: pentaxis93-nix-config, with parts in the operator's
dotfiles, escapewheel.org and weforge-infra.

The design was made in an envoy brainstorm on 2026-11-27, by the operator's
decision of that day (about 15:18 UTC): the liaison sat in the operator's
chair, answered where the operator's record answered, and carried to the
operator what only they hold. "The operator decided" below marks a decision
of the operator's own. "The envoy answered" marks an answer the liaison gave
from the record, with the record it rests on. Answers the record does not
cover are gathered, complete, under "Answered from silence" at the end; the
operator reads that section.

## Intent

Until 2026-11-27 sessions on Babbie logged into the operator's computers,
Oreb and Mani, with Babbie's own key, and did there whatever a step needed.
That key came off the devices on that day (change `key-off`): a session that
reaches a device reaches, through the operator key the device holds, root on
every WeForge machine, and Babbie is the machine most exposed to a session
that goes wrong. Since then every step on a device is the operator's hand,
from a command a session gives them.

Two of those steps recur. Each day a watch face's code is copied off the
watch at a *sitting*, which needs the computer beside the watch, Oreb. And
every private Radicle repository on Babbie is to be held on Mani as well,
which Babbie's `weforge-second-node` service did every five minutes by
logging into Mani. The first now costs the operator several commands a day;
the second stops for good when the key comes off Mani at its return.

This change gives each of the two tasks back to a machine without giving
Babbie any way into a device. The device runs the task and calls Babbie.
Its call uses a key made for that task alone, and Babbie admits the key to
one program in an account that holds nothing. Babbie never connects to a
device, holds no key that a device admits, and can do to a device only what
the content of its answers can do, which the device holds to an exact form.

## The principles the design rests on

Each is the operator's. They agreed to the first five as stated on
2026-11-27 (about 15:18 UTC), when they decided that this design could be
derived from them.

1. **Babbie's general key stays off the operator's devices, for responsible
   security.** Source: factory-machine's decision 4 of 2026-11-18, restored
   on 2026-11-27 (change `key-off`).
2. **Each recurring task gets a key of its own, admitted as
   `restrict,command=…` with one program and no shell.** The model is
   Babbie's host-reading key on `metal-1` (weforge-infra,
   `docs/operations.md`, "The host reading"). Source: the operator's
   decision of 2026-11-27 that founded this change.
3. **One side holds the private half, and the other admits only that
   line.** Source: the same decision. As first stated, Babbie held the
   private halves and the devices admitted the lines. The operator's
   decision 1 below turns principles 2 and 3 around: the device holds the
   private half, and Babbie admits the line.
4. **Deploys that restart Babbie, and one-off setups, stay the operator's
   hand.** Applying the dotfiles on a device is such a setup. Source: the
   same decision.
5. **The operator's hand is used only for what only it can do.** Source:
   the operator agreed to it as stated on 2026-11-27 (about 15:18 UTC). It
   is the part of their low-friction principle of 2026-11-26 that `key-off`
   left standing; `key-off` replaced that decision only in its keeping of
   Babbie's general key on the devices.

The design also rests on these, each decided apart from that agreement:

6. **The keys and the device-side scripts live in the operator's own setup,
   pentaxis93-nix-config and their dotfiles, and never in the product.**
   Source: the operator's decision of 2026-11-27 (about 15:18 UTC); by
   factory-machine's decision 4 the product inherits no key into an owner's
   machines.
7. **A working's identity is its code.** A face copied under another face's
   name breaks it. Source: the operator's principle for escapewheel.org of
   2026-11-25.
8. **No private repository lives on Babbie alone, and a gap is seen and
   named**, tolerated for 30 minutes. Source: the operator's decision of
   2026-11-23 on the second copy.
9. **A tagged Babbie starts no connection to the operator's devices.** The
   tailnet's temporary grant from Babbie to the two workstations' SSH is
   removed with the key. Source: factory-machine's decision 18 of
   2026-11-18, and weforge-infra's rule for tagged guests.
10. **A text that rests on a login is brought true; a record of decisions
    is never rewritten.** Source: `key-off`'s own rule.
11. **The operator's sitting is their word to publish.** escapewheel.org's
    entries go up with no preview: once a sitting's face is kept and the
    working's Site entry is finished, the city publishes the entry. Source:
    the operator's decision of 2026-11-27 (about 15:40 UTC), on change
    `entry-routine`.

Principle 2 is read throughout as the envoy read it: a key is narrow when
its one program bounds what its holder can do. A line that is narrow in form
but opens an installer of programs bounds nothing.

## The decisions taken

### The operator decided

1. **The device connects to Babbie, and Babbie never connects to the
   device** (2026-11-27, about 15:28 UTC). The design first had Babbie hold
   each task's key and log into the device, as principles 2 and 3 were
   stated. That needs Babbie to reach the devices' SSH port for as long as a
   key exists, and factory-machine's decision 18 removes that reach. The
   operator's reason, accepting the liaison's recommendation as the correct
   design: principles 2 and 3 were the means, and responsible security is
   the end. With the direction turned, decision 18 and weforge-infra's rule
   both stand, Babbie holds no key to any device, and the network refuses as
   well as the key. The daily cost to the operator is the same either way,
   because a sitting needs their hand at the watch. Not chosen: a standing
   grant from Babbie to the devices' SSH, which amends decision 18; and keys
   that stop working when the grant is removed.

### The envoy answered, from the record

2. **One spec covers both tasks, in two parts.** Part 1 is the sitting on
   Oreb, delivered first. Part 2 is the second copy on Mani, designed here
   and needed from Mani's return; Mani is away for about two weeks. The
   workstations' refresh after each weforge-infra merge is outside: by
   principle 1 no reach is built that the design does not need, and
   factory-machine's part 5 already gives each workstation a timer of its
   own for it. Until that lands the refresh stays the operator's hand.
3. **No date bends the design.** Until part 1 is delivered each sitting goes
   by the operator's hand, the friction they accepted with `key-off`. No key
   reaches a machine before its design is reviewed (principle 1), and an
   envoy spec is held 24 hours for its outside review.
4. **A new sitting kit reaches Oreb by the operator's hand, with no key.**
   The kit holds the sitting script, which runs on Oreb as the operator's
   account. Whatever can put a kit there can run any program there, so a
   task that installs kits is as strong as the key that came off
   (principles 1 and 2). The protection the hand gives is this: no program
   reaches Oreb without the operator's own visible act, at a time they
   choose, and that act is asked for only when the kit changes. A
   compromised Babbie cannot put a program on Oreb silently; it has to ask.
   The kit's checksum is not that protection. Babbie makes both the kit and
   its sum, so the sum shows only that the transfer was whole.
5. **On Babbie each task's key is admitted to an account of its own that
   holds nothing; on the device the task runs as the operator's account.**
   Babbie's side is the model the operator named (principle 2). On Mani the
   task must speak to the operator's own Radicle node. On Oreb the sitting
   already runs as the operator's account, by their hand; that half is also
   listed under "Answered from silence".
6. **The sitting script gains an unattended form, in escapewheel.org.** It
   takes the face's name as an argument, asks nothing, and stops without
   copying unless exactly one face is listed. The absence of questions is a
   contract between two repositories, and it sits where it can be tested, in
   the script that owns the questions. Feeding the present script its
   answers on its input was set aside: when the kit's questions change,
   nothing fails, and a face is copied under a wrong name (principle 7).
7. **Mani says what it holds, on its own call.** Babbie's program for the
   second copy has two words, one that gives the list and one that takes
   Mani's report. Reading Babbie's own node for what Mani announced was set
   aside: it takes nothing from Mani, but it loses the reason a repository
   is lacking, which principle 8 asks for.
8. **An absence is declared, with its end, on the operator's word.** While
   a declaration stands, a missing report does not fail the second copy's
   unit. Only the operator knows that an absence is intended (principle 5),
   and the tolerance of principle 8 is left as decided. A second tolerance
   in days was set aside for touching it.
9. **The face is guarded as well as the name.** Pujie keeps every face in
   one package, so one listed package says nothing of which face it holds.
   The session that takes a sitting's archive on Babbie refuses it when its
   face matches a face already kept (principle 7).
10. **The texts that promise a narrow key for a session are brought true.**
    Under decision 1 no key lets a session act on a device (principle 10).

## The mechanism

Both tasks are built from the same six pieces.

**The key.** Each task has one Ed25519 pair, made on the device that runs
the task. It has no passphrase, since the second copy's timer runs
unattended. The private half never leaves the device. The dotfiles make the
pair when they are applied, if it is absent, and never replace one; applying
the dotfiles is the operator's hand (principle 4). The public half comes to
Babbie by the operator's own login and is committed in this repository.

**The line.** Babbie admits the public half as the model does: `restrict`,
`from=` the device's tailnet addresses, and `command=` the task's program.
The key opens no shell, no terminal and no forwarding. weforge-infra
supplies the addresses, as it supplies this repository's other addresses.

**The account.** Each task has a system account of its own on Babbie that
holds nothing: no home, no group but its own, outside `wheel` and outside
Nix's trusted users. One module in this repository declares, for each task,
the account, the line and the exchange directory.

**The exchange directory.** A task's account and Babbie's side trade files
through one directory with two folders, one for each direction. The outward
folder is written by Babbie's side, a session or the second-node service,
and only read by the task's account. The inward folder is written by the
task's account and read and cleared by Babbie's side. The task's account can
touch nothing else on Babbie.

**The program.** A task's program reads the one word the device asked for
and accepts only its own exact words. It refuses anything else and names the
words it knows. It takes no other argument. What it accepts on its input is
held to an exact form and a size limit, is written whole or not at all, and
never replaces an existing file.

**The call.** The dotfiles hold one fixed form of the call: the task's key
alone, no agent, no forwarding, no SSH configuration read, Babbie's host key
pinned from the dotfiles, the task's account, one word. The device's program
holds every answer to an exact pattern before anything uses it.

A task's Babbie-side program lives with what it serves. The sitting's is in
this repository. The second copy's is in weforge-infra's ops crate, beside
the service that reads and writes the same files, so that their form has one
owner and one set of tests; weforge-infra hands it to this repository's
module, as it hands the addresses. No key and no device-side script enters
weforge-infra.

What each side can then do to the other is small. A device's key, stolen or
misused, opens its task's words, from that device's address, in an account
that holds nothing. Babbie can only answer a call a device makes, and each
answer is one of a few exact forms.

## Part 1: the sitting on Oreb

The daily act is this. A session names the due face on Babbie. The operator
puts that face on the watch in Pujie, turns Wireless debugging on, and runs
one command on Oreb, `sit`, typing nothing. Wireless debugging cannot be
turned on from afar, so a hand at the watch is part of every sitting.

`sit` is more than a copy. By principle 11 it is the operator's word to
publish the entry. So nothing in this design runs `sit` but the operator's
own hand: no timer and no session starts it, and the design never adds one.

**On Babbie.** The account is `sitting`. Its program has two words:

- `due` prints the due face's name, one line, from a file a session wrote in
  the outward folder, and only if the name is of the exact form. With no
  file it prints nothing and says by its exit status that no face is due.
- `send` takes one sitting's archive on its input into the inward folder,
  under a name made from Babbie's own time, and prints the archive's
  SHA-256. It refuses an input over the size limit and one that is not an
  archive of a single sitting folder, and leaves nothing behind when it
  refuses.

A session writes and clears the due name and takes the archive from the
inward folder. This repository documents the two files and their form; there
is no helper program.

**On Oreb.** The dotfiles install `sit` on Oreb alone. It:

1. asks `due`. If no face is due, it says so and stops.
2. holds the name to the exact form and prints it plainly, as the name under
   which the face on the watch is about to be copied. This is the operator's
   check by eye, and `sit` goes on without waiting for a keypress.
3. runs the kit's unattended form with that name. The kit is the one the
   operator installed: `sit` never fetches or replaces a kit. If the kit has
   no unattended form, or the watch is not found, `sit` stops and names the
   step to do by hand.
4. sends the archive with `send`, compares the SHA-256 Babbie prints with
   the kit's own, and says whether the sitting arrived whole.
5. leaves the sitting on Oreb, as the sitting steps do today. Clearing old
   sittings stays the steps' undo, by hand.

**The guard on the face.** `sit` checks the name; it cannot check the face.
The likeliest daily slip is yesterday's face still on the watch, copied
under today's name. escapewheel.org's intake, which the taking session runs
and which knows the faces already kept, refuses an archive whose face
matches one of them and says which. The due name then stays, so the operator
switches the face in Pujie and runs `sit` again.

**In escapewheel.org.** The sitting script gains its unattended form, with a
test in the kit beside the others. The intake gains the guard. The sitting
steps' section "When a session runs the sitting", which still describes a
session reaching Oreb, is rewritten to the daily act above. Another hand,
`entry-routine`, is changing the same script now, to make one prompt
plainer; the plan orders the two changes.

**What stays by hand**, as the sitting steps have it: the first pairing with
the watch, a sitting of several faces with `seal`, the copy of such a
sitting to Babbie by the operator's own login, and the kit's install
(decision 4). The install of the kit that carries the unattended form is the
install the sitting has been waiting for since the kit's prompts changed.

## Part 2: the second copy on Mani

Today Babbie's service does three things for each private repository: it
lets Mani read the repository, it has Mani take a seeding policy and fetch
from Babbie's node, and it compares Mani's copy of Babbie's head with its
own. The first stays on Babbie. The second moves to Mani. The third becomes
Mani's own report.

**On Babbie.** The account is `second-copy`. Its program is weforge-infra's
and has two words:

- `wants` prints each private repository's id and Babbie's head of it.
- `holds` takes Mani's report on its input, one line for each repository in
  the form the service reads today, holds each line to that form, and keeps
  the last report whole in the inward folder.

The `weforge-second-node` service still runs every five minutes and still
lets Mani read each private repository. It writes the list to the outward
folder, reads Mani's last report, and names each gap by its kind under the
30 minutes tolerated, as it does today. A report older than two of Mani's
periods counts as no report, which is a gap of every repository, as an
unreachable Mani is today. The service's SSH destination leaves its
configuration: nothing on Babbie connects to Mani, and Babbie's general key
has no use left there.

**A declared absence.** Only the operator knows that a device is away on
purpose. One small file in the service's own place on Babbie says that the
second node is away until a date. A session writes it from the operator's
word, recorded as theirs. Turning an estimate into a date is that session's
work, and it errs early, so that an estimate that slips shows as a gap.
While the file stands and its date has not passed, a missing report is
printed at each run as away until that date and does not fail the unit.
Everything else fails the unit as now: a repository Babbie cannot open to
the second node, an identity it cannot read, a report that came and lacks.
When the date passes, the missing report is a gap again under the tolerance.
The first report that arrives removes the file, so a returned Mani is held
to the tolerance at once. A failed unit then means one thing: a gap past the
tolerance that nobody declared. The second copy's own health check, which is
planned and will watch this unit, takes that meaning.

**On Mani.** The dotfiles install, on Mani alone, a timer of the operator's
account that runs every five minutes. Its program:

1. asks `wants`, and holds each line to its exact form and the number of
   lines to a limit. One line out of form refuses the whole answer.
2. does for each repository what today's script does on Mani: gives it a
   seeding policy if it has none, and fetches it from Babbie's node when
   Mani lacks Babbie's head. Babbie's node id is pinned in the dotfiles and
   is never taken from Babbie's answer.
3. reports with `holds`.

So through its answers Babbie can make Mani seed and fetch repositories
from Babbie's own node, up to the limit, and nothing else. A very large
repository can fill Mani's disk, as it can today.

Mani's key is made when the operator applies the dotfiles there, so its
public half reaches this repository only after Mani's return. Everything
else is delivered before. One small change after the return carries the
public half, and the first report then clears the declaration.

## Where each part lives

| Repository | What it gains |
|---|---|
| pentaxis93-nix-config | The module of the mechanism; the sitting's account and program; the second copy's account; every public half; the checks; this repository's guidance |
| The operator's dotfiles | The making of each key when applied; Babbie's pinned host key and node id; the one form of the call; `sit` on Oreb; the timer and its program on Mani; their tests |
| escapewheel.org | The sitting script's unattended form with its test; the intake's guard on the face; the rewritten section of the sitting steps |
| weforge-infra | The devices' addresses and the second copy's program, handed to the module; the second-node service as part 2 has it; the absence's declaration; its operations text; the bump that puts each part on Babbie |

Each repository's own rules govern its part, and each part is delivered by
that repository's route.

**The texts brought true.** `key-off` left texts that read "by the
operator's hand, or by a narrow key once one exists". Under decision 1 they
are no longer true as they read, since no key lets a session act on a
device. They stand in this repository (factory-machine's spec and plan),
in weforge-infra (its guidance, bootstrap, operations and recovery texts),
in weforge-method's delivery text, and in escapewheel.org's sitting steps
and face-code's design. Each is brought true in its own repository: such a
step is the operator's hand, unless the device has a task of its own for
it, which means the sitting and the second copy and nothing else. Records
of decisions are left as they are (principle 10).

## The order, and the operator's acts

Part 1:

1. escapewheel.org: the unattended form and the guard, ordered with
   `entry-routine`'s change.
2. The dotfiles: the part for Oreb.
3. The operator at Oreb, once: applies the dotfiles, installs the new kit,
   and sends the public half to Babbie.
4. This repository: the module, the sitting, and the public half.
5. weforge-infra: the addresses, and the bump.
6. The first sitting by `sit`.

Part 2:

1. weforge-infra: the absence's declaration, first and alone. It is useful
   at once, since the unit is failed for the whole of Mani's known absence
   and would hide any other fault.
2. weforge-infra: the program's two words and the service's change. This
   repository: the second copy's account. The dotfiles: the part for Mani.
3. The operator at Mani, at its return: removes Babbie's general key from
   Mani, which is `key-off`'s own remaining act there, applies the dotfiles,
   and sends the public half to Babbie. One visit does both changes' work.
4. The small change that carries the public half.
5. The first report.

The operator's acts are these. Daily, the sitting: the face put on the watch,
Wireless debugging turned on, and `sit`. Once each, the two visits above, at
Oreb and at Mani's return. And a word to the liaison before a device goes
away for long. No deploy in this change is expected to restart Babbie; the
plan establishes that before it promises it.

## Failures

Every refusal says what happened and what to do, and leaves nothing
half-written.

**The sitting.** `sit` stops with its reason when no face is due, when
Babbie cannot be reached, when the kit has no unattended form, when the
watch is not found, when more or fewer than one face is listed, when `send`
refuses, and when the sums differ. The intake refuses a face already kept.
In each case the sitting made so far stays on Oreb, and the route by hand
remains: the operator's own `seal` and their own login to Babbie.

**The second copy.** When Mani cannot reach Babbie, when an answer is out of
form, or when `holds` refuses, Mani reports nothing and writes the reason in
its own journal. Babbie then shows the gap after the tolerance, as for any
missing report. A broken timer on Mani is thus seen on Babbie, without
Babbie asking Mani anything.

## Proofs

Each part is proven in the repository that owns it.

- **Here**, in the VM check, for each task's account: the key gets no shell;
  a command is refused unless it is one of the task's words; no terminal and
  no forwarding is given; a call from another address is refused; the
  account is in no group but its own and is not trusted by Nix; and the
  folders admit only what the mechanism says. For the sitting's program: the
  name's forms, the size limit, no replacing of a file, and nothing left
  after a refusal.
- **In the dotfiles**, each device program against stand-ins for Babbie and
  the kit: an answer out of form is refused, the sums are compared, the call
  has exactly its fixed form, and a key is never replaced.
- **In escapewheel.org**: the unattended form copies under the given name
  when one face is listed, copies nothing when none or two are, and reads no
  input; the intake refuses a face already kept.
- **In weforge-infra**: the two words; the service's gaps by kind; a stale
  report; and an absence declared, past its date, and cleared by a report.
- **Live, at each delivery.** From Oreb: the sitting's key, asked for a
  shell, is refused, and a sitting by `sit` arrives whole. From Mani the
  same, and the first report clears the declaration and leaves the unit
  active. Babbie's own key is still refused on each device, as `key-off`
  proved.

## Left to the plan

The plan measures or establishes these, and none changes the design: the
size limit of a sitting's archive (the largest so far is 22 MB); the exact
pattern of a face's name, which must admit every name the Wheel gives; the
limit on the number of repositories in one answer; the unattended form's
interface, and how it reports the archive and its sum; where the exchange
directories sit in Babbie's storage, which weforge-infra owns; and whether
any deploy here restarts Babbie.

## Answered from silence

No decision, standing decision or principle of the operator's covers these
answers. Each is the envoy's or the hand's own, with its reason and the
option set aside.

1. **On Oreb the sitting runs as the operator's own account, not an account
   made for it.** Reason: with the direction turned, Babbie can send Oreb
   only one name of exact form, checked by a small program the operator
   applied from their dotfiles; and the sitting already runs as their
   account, by their hand. Set aside: an account of its own on Oreb, holding
   adb's key, the kit and the sittings, so that a flaw in handling that one
   name would reach a watch's packages and no further. Its cost is a one-off
   setup, the watch paired once more, and a step through sudo each day.
2. **The second copy's Babbie-side program lives in weforge-infra.** Reason:
   the service that reads and writes the same files is there, so the files'
   form has one owner and one set of tests. The operator placed the keys and
   the device-side scripts in their own setup and said nothing of programs
   on Babbie's side. This entry puts no key and no device-side script in
   weforge-infra. Set aside: the program in this repository, with the form
   of its files shared between two repositories.
3. **The daily sitting is one command on Oreb.** It asks Babbie which face
   is due, runs the sitting without questions and sends the archive. Reason:
   principle 5, since the hand at the watch is needed and nothing else is;
   and principle 11, since the command is the operator's word to publish
   and so is theirs to start. Set aside: the sitting by hand as today, with
   the name typed.
4. **`sit` prints the name and goes on, with no keypress to confirm it.**
   Reason: principle 5, and a daily confirmation is answered by habit. The
   guard on the face is the check that does not depend on attention. Set
   aside: one keypress before the copy.
5. **A sitting of several faces is not served by `sit`.** Reason: the daily
   need is one face, and a sitting of several needs answers the operator
   gives live in any case. It stays by hand with `seal`. Set aside: a
   command that takes a list of faces from Babbie.
6. **The names.** The command on Oreb is `sit`, beside `seal`; Babbie's
   accounts are `sitting` and `second-copy`. Reason: each names its task.
7. **Declaring a long absence is a standing act of the operator's.** Before
   a device that a task depends on goes away for long, they tell the
   liaison, as they did of Mani on 2026-11-27. Reason: only they know it.
   Set aside: no declaration, with the unit failed for the whole absence.
8. **Mani's timer runs every five minutes.** Reason: it is the service's own
   period, so a new private repository still reaches Mani within minutes.
9. **A report older than two of Mani's periods counts as no report.**
   Reason: one missed run is ordinary, and two in a row mean Mani is not
   reporting; the 30 minutes tolerated then run as decided. Set aside:
   counting any report, however old.
10. **The absence's declaration is delivered first and alone.** Reason: it
    is useful now, while the unit is failed for Mani's known absence, and
    needs nothing of the rest. Set aside: delivering it with the rest of
    part 2.
