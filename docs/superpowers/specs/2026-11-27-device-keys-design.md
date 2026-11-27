# Device keys: a device's recurring task calls Babbie with a key that opens one program

Date: 2026-11-27. Status: approved on 2026-11-27 (about 16:01 UTC) by the
liaison as the operator's envoy, under the operator's standing decision on
an envoy spec, after an outside review read the finished spec that day and
the operator decided four points on it. Slug: `device-keys`. Home:
pentaxis93-nix-config, with parts in the operator's dotfiles,
escapewheel.org and weforge-infra.

The design was made in an envoy brainstorm on 2026-11-27, by the operator's
decision of that day (about 15:18 UTC): the liaison sat in the operator's
chair, answered where the operator's record answered, and carried to the
operator what only they hold. "The operator decided" below marks a decision
of the operator's own. "The envoy answered" marks an answer the liaison gave
from the record, with the record it rests on. What the outside review found
is under "The outside review". Answers the record does not cover are
gathered, complete, under "Answered from silence" at the end; the operator
reads that section.

## Intent

Until 2026-11-27 sessions on Babbie logged into the operator's computers,
Oreb and Mani, with Babbie's own key, and did there whatever a step needed.
That key came off the devices on that day (change `key-off`): a session that
reaches a device reaches, through the operator key the device holds, root on
every WeForge machine, and Babbie is the machine most exposed to a session
that goes wrong. Since then every step on a device is the operator's hand,
from a command a session gives them.

Two of those steps recur. Each day a watch face's code is copied off the
watch, which needs the computer beside the watch, Oreb. This spec calls the
act *the sealing*, as the operator named it; escapewheel.org's texts call it
a sitting, and its script, steps and kit carry that word. And
every private Radicle repository on Babbie is held on Mani as well, which
Babbie's `weforge-second-node` service did every five minutes by logging
into Mani. The first now costs the operator several commands a day; the
second stops for good when the key comes off Mani at its return.

This change gives each of the two tasks back to a machine without giving
Babbie any way into a device. The device runs the task and calls Babbie.
Its call uses a key made for that task alone, and Babbie admits the key to
one program in an account that holds nothing. Babbie never connects to a
device, holds no key that a device admits, and can do to a device only what
the content of its answers can do, which the device holds to an exact form.

## Non-goals

- A key by which a session on Babbie acts on a device. None exists after
  this change, and Babbie starts no connection to one.
- A key or a task that brings a program onto a device. A new sitting kit
  reaches Oreb by the operator's hand.
- A sealing started by a timer or a session. Only the operator's hand runs
  `seal`.
- A check or a unit that assumes a workstation is present.
- The workstations' refresh after each weforge-infra merge, which
  factory-machine's part 5 gives a timer of its own.
- Deploys that restart Babbie, and one-off setups, by any hand but the
  operator's.
- The second copy's own health check, and the daily routine of an entry,
  which is `entry-routine`'s.
- Renaming escapewheel.org's script, steps and kit to follow the word
  sealing.

## The principles the design rests on

Each is the operator's. They agreed to the first five as stated on
2026-11-27 (about 15:18 UTC), when they decided that this design could be
derived from them.

1. **Babbie's general key stays off the operator's devices, for responsible
   security.** The reason `key-off` gives: the strongest reach into the
   devices is not to be held by the most reachable machine. Source:
   factory-machine's decision 4 of 2026-11-18, restored on 2026-11-27
   (change `key-off`).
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
8. **Every private repository on Babbie is held on Mani as well, and a gap
   that Mani reports is seen and named**, tolerated for 30 minutes. Source:
   the operator's decision of 2026-11-23 on the second copy, as their
   decision 2 below refines it by principle 12.
9. **A tagged Babbie starts no connection to the operator's devices.** The
   tailnet's temporary grant from Babbie to the two workstations' SSH is
   removed with the key. Source: factory-machine's decision 18 of
   2026-11-18, and weforge-infra's rule for tagged guests.
10. **A text that rests on a login is brought true; a record of decisions
    is never rewritten.** Source: `key-off`'s own rule.
11. **The operator's sealing is their word to publish.** escapewheel.org's
    entries go up with no preview: once a sealing's face is kept and the
    working's Site entry is finished, the city publishes the entry. Source:
    the operator's decision of 2026-11-27 (about 15:40 UTC), on change
    `entry-routine`, whose text still calls the act a sitting.
12. **Mani and Oreb are personal workstations that go on and off, and
    nothing assumes that either is present.** A task uses a workstation
    when it is there, and its absence is never a fault. Source: the
    operator's decision of 2026-11-27 (about 15:57 UTC).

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
   because a sealing needs their hand at the watch. Not chosen: a standing
   grant from Babbie to the devices' SSH, which amends decision 18; and keys
   that stop working when the grant is removed.
2. **The second copy is opportunistic** (2026-11-27, about 15:54 UTC, after
   the outside review). Nothing assumes that Mani is present. When Mani is
   there and reports, a report that shows a gap fails under the 30 minutes
   tolerated, as decided on 2026-11-23. Mani's silence is never a fault: it
   shows as offline, with the time of its last report, and fails nothing.
   The operator's reason: Mani and Oreb are personal workstations that go on
   and off, turning a home computer off should not be a problem, and they do
   not always know of an absence in advance. Mani's silence leaves the
   repositories on Babbie and in the nightly archive alone, and that is
   accepted. This refines the decision of 2026-11-23, and it replaces an
   earlier answer of the envoy's, under which the operator declared each
   long absence with its end.
3. **A face that is not the day's working is caught by an automatic check,
   before anything of it is kept** (2026-11-27, about 15:54 UTC, after the
   outside review). The session that takes a sealing's archive checks the
   face's code against the due working's Site entry, its palette, counts
   and motion, as the entry's routine already checks every fact of form. It
   refuses on a mismatch, and nothing of the face is committed or leaves
   Babbie before the check. The command on Oreb asks for no confirming
   keypress. Chosen on the liaison's recommendation, over adding a keypress
   and over relying on one alone. The reason: the check guards without
   depending on the operator's attention, and costs nothing daily.
4. **One rule holds for both workstations** (2026-11-27, about 15:57 UTC).
   It is principle 12. The operator's reason: Mani, a desktop, and Oreb, a
   laptop, are personal workstations, whose use differs in practice and not
   in principle. Decision 2 is this rule applied to the second copy.
5. **Oreb has one command, `seal`, with no flags** (2026-11-27, about
   15:57 UTC). It asks Babbie for the due face's name, and asks the
   operator for the name when none is due. Sealing several faces is one run
   for each face. The act is the sealing, and Babbie's account for it is
   `sealing`. `seal` replaces the interactive command of that name that the
   kit's install makes today. The operator's reason: in their experience
   there is one way to seal. The design had proposed a second command,
   `sit`, beside the interactive `seal`, with a sealing of several faces
   left to the latter; both proposals were listed as answered from silence,
   and this decision settles them.

### The envoy answered, from the record

6. **One spec covers both tasks, in two parts.** Part 1 is the sealing on
   Oreb, delivered first. Part 2 is the second copy on Mani, designed here
   and needed from Mani's return; Mani is away for about two weeks. The
   workstations' refresh after each weforge-infra merge is outside. By
   principle 2, read as narrowness, and by `key-off`'s reason, no reach is
   built that the design does not need, and factory-machine's part 5 already
   gives each workstation a timer of its own for the refresh. Until that
   lands it stays the operator's hand.
7. **No date bends the design.** Until part 1 is delivered each sealing goes
   by the operator's hand, the friction they accepted with `key-off`. By
   `key-off`'s reason no key is placed before its design is reviewed, and by
   the operator's standing decision an envoy spec is held 24 hours for its
   outside review.
8. **A new sitting kit reaches Oreb by the operator's hand, with no key.**
   The kit holds the sitting script, which runs on Oreb as the operator's
   account. Whatever can put a kit there can run any program there, so a
   task that installs kits is as strong as the key that came off
   (principles 1 and 2). The protection the hand gives is this: no program
   reaches Oreb without the operator's own visible act, at a time they
   choose, and that act is asked for only when the kit changes. A
   compromised Babbie cannot put a program on Oreb silently; it has to ask.
   The kit's checksum is not that protection. Babbie makes both the kit and
   its sum, so the sum shows only that the transfer was whole.
9. **On Babbie each task's key is admitted to an account of its own that
   holds nothing; on the device the task runs as the operator's account.**
   Babbie's side is the model the operator named (principle 2). On Mani the
   task must speak to the operator's own Radicle node. On Oreb the sealing
   already runs as the operator's account, by their hand; that half is also
   listed under "Answered from silence".
10. **The sitting script gains an unattended form, in escapewheel.org.** It
    takes the face's name as an argument, asks nothing, and stops without
    copying unless exactly one face is listed. `seal` is what calls it. The
    absence of questions is a contract between two repositories, and it sits
    where it can be tested, in the script that owns the questions. Feeding
    the present script its answers on its input was set aside: when the
    kit's questions change, nothing fails, and a face is copied under a
    wrong name (principle 7).
11. **Mani says what it holds, on its own call.** Babbie's program for the
    second copy has two words, one that gives the list and one that takes
    Mani's report. Reading Babbie's own node for what Mani announced was set
    aside: it takes nothing from Mani, but it loses the reason a repository
    is lacking, which principle 8 asks for.
12. **The guard against a face already kept stays beside the new check.**
    Pujie keeps every face in one package, so one listed package says
    nothing of which face it holds, and the likeliest daily slip is
    yesterday's face still on the watch. escapewheel.org's `unpack` already
    refuses such a face (principle 7).
13. **The texts that promise a narrow key for a session are brought true.**
    Under decision 1 no key lets a session act on a device (principle 10).

## The mechanism

Both tasks are built from the same six pieces.

**The key.** Each task has one Ed25519 pair, made on the device that runs
the task, with no passphrase. The private half never leaves the device. The
dotfiles make the pair when they are applied, if it is absent, and never
replace one; applying the dotfiles is the operator's hand (principle 4).
The public half comes to Babbie by the operator's own login and is committed
in this repository. Mani's key can have no passphrase, since its timer runs
unattended. Oreb's has none by a choice listed under "Answered from
silence".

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
held to an exact form and a size limit and is written whole or not at all.
Each word that writes has one rule for its files, stated with the word
below: the sealing's `send` never replaces a file, and the second copy's
`holds` replaces its one file.

**The call.** The dotfiles hold one fixed form of the call: the task's key
alone, no agent, no forwarding, no SSH configuration read, Babbie's host key
pinned from the dotfiles, the task's account, one word. The device's program
holds every answer to an exact pattern before anything uses it. An answer is
data and never code: the device's program passes it as an argument, after
`--`, and never puts it into the text of a shell command.

A task's Babbie-side program lives with what it serves. The sealing's is in
this repository. The second copy's is in weforge-infra's ops crate, beside
the service that reads and writes the same files, so that their form has one
owner and one set of tests; weforge-infra hands it to this repository's
module, as it hands the addresses. No key and no device-side script enters
weforge-infra.

What each side can then do to the other is small. A device's key, stolen or
misused, opens its task's words, from that device's address, in an account
that holds nothing. Babbie can only answer a call a device makes, and each
answer is one of a few exact forms.

## Part 1: the sealing on Oreb

The daily act is this. A session names the due face on Babbie. The operator
puts that face on the watch in Pujie, turns Wireless debugging on, and runs
`seal` on Oreb, typing nothing. Wireless debugging cannot be turned on from
afar, so a hand at the watch is part of every sealing. `seal` is the one
way to seal (decision 5): when no face is due it asks the operator for the
face's name, and several faces are sealed by one run for each.

`seal` is more than a copy. By principle 11 it is the operator's word to
publish the entry. So nothing in this design runs `seal` but the operator's
own hand: no timer and no session starts it, and the design never adds one.

That also keeps principle 12 for Oreb. Oreb acts only when the operator
runs `seal`. Nothing on Babbie watches Oreb, waits for it or fails while it
is away, and a due name that nobody has sealed is the fault of no unit.

**On Babbie.** The account is `sealing`. Its program has two words:

- `due` prints the due face's name, one line, from a file a session wrote in
  the outward folder, and only if the name is of the exact form. With no
  file it prints nothing and says by its exit status that no face is due.
- `send` takes one sealing's archive on its input into the inward folder and
  prints the archive's SHA-256. It never replaces a file, and it names each
  file so that two sends cannot collide. It refuses an input over the size
  limit. It refuses a send when the inward folder already holds its limit
  of waiting archives, so that a key misused cannot fill Babbie's disk. And
  it refuses an archive that holds anything but regular files and
  directories under one relative folder: no symbolic or hard link, no device
  file, no absolute path and no `..`. When it refuses it leaves nothing
  behind.

A session writes and clears the due name and takes the archive from the
inward folder. This repository documents the two files and their form; there
is no helper program.

**The face's name.** The name is the one thing Babbie can send Oreb, and it
is held to a pattern on both sides: `due` will not print a name out of form,
and `seal` will not use one. A name the operator types, when none is due, is
the one fact `seal` takes from them, and it is held to the same pattern. The
pattern admits the names the Wheel gives, which hold spaces and `&`, as
"Salt & Void" does. It forbids a path separator, `..`, a control character
and a leading `-`, and it asks for at least one ASCII letter or digit,
from which the kit makes a face's file name.

**On Oreb.** The dotfiles install `seal` on Oreb alone, in place of the
command of that name the kit's install makes today. It takes no flags. It:

1. asks `due`. If a face is due, it takes that name. If none is due, it
   says so and asks the operator for the name.
2. holds the name to its pattern and prints it plainly, as the name under
   which the face on the watch is about to be copied. It goes on without
   waiting for a keypress (decision 3).
3. runs the kit's unattended form with that name. The kit is the one the
   operator installed: `seal` never fetches or replaces a kit. If the kit
   has no unattended form, or the watch is not found, `seal` stops and names
   the step of the sitting steps that sets it right.
4. sends the archive with `send`, compares the SHA-256 Babbie prints with
   the kit's own, and says whether the sealing arrived whole.
5. leaves the sealing on Oreb, as the sitting steps do today. Clearing old
   ones stays the steps' undo, by hand.

**The two checks on the face.** `seal` checks the name; it cannot check the
face. Two checks on Babbie do, both run by the session that takes the
archive, in escapewheel.org's routine for a new entry, and both before
anything of the face is committed or leaves Babbie.

- *The face is the day's working* (decision 3). The session checks the
  face's code against the Site entry of the working the sealing names, in
  the operator's own record: its palette, its counts and its motion. A
  mismatch refuses the face. This closes the case the other check cannot: a
  face that was never kept, such as one of the operator's personal faces
  that is no Wheel working. escapewheel.org's history is public and cannot
  be revised, so such a face must never reach it.
- *The face is not one already kept* (decision 12). `unpack` refuses a face
  whose code matches a kept face's and names that face. Two faces match when
  their XML is the same once each image's name is replaced by the hash of
  its content, since Pujie renames a face's images each time it builds the
  package. This is the check for yesterday's face still on the watch.

After either refusal the due name stays, so the operator puts the day's face
on the watch and runs `seal` again.

**In escapewheel.org.** The sitting script gains its unattended form, with a
test in the kit beside the others. The routine for a new entry gains the
check against the Site entry; the guard on a kept face is there already. The
sitting steps are rewritten around `seal`. "Copying one face", which today
gives the act as steps and as one pasted line, becomes the sealing by
`seal`. "What a session does", whose table has the operator run the
interactive `seal`, answer its questions and send the archive, becomes the
division above: the session names the due face, takes the archive and runs
the checks; and its closing sentence, that a later change designs a narrow
key for a session, goes. The steps that run the interactive script and copy
its archive by the operator's login give way to `seal`, and the kit's
install no longer makes a command of that name. Another hand,
`entry-routine`, is changing the same script and routine now; the plan
orders the changes.

**What stays by hand**, as the sitting steps have it: the first pairing with
the watch, and the kit's install (decision 8). The kit that carries the
unattended form is installed once by the operator's hand, at their visit to
Oreb in part 1.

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
  the form the service reads today, and holds each line to that form. It
  keeps one file, the last report, and replaces it whole: it writes the new
  report beside the old and renames it into place, so that a reader never
  sees half a report.

The `weforge-second-node` service still runs every five minutes and still
lets Mani read each private repository. It writes the list to the outward
folder and reads Mani's last report. The service's SSH destination leaves
its configuration: nothing on Babbie connects to Mani, and Babbie's general
key has no use left there.

**Mani present, and Mani silent** (decision 2, by principle 12). A report is
fresh while it is no older than two of Mani's periods.

- While the report is fresh, Mani is present. The service names each gap the
  report shows by its kind, tolerates it for 30 minutes from the first fresh
  report that showed it, and fails the unit after that, as today.
- With no fresh report, Mani is offline. The service prints that at each
  run, with the time of the last report, and fails nothing on Mani's
  account. It counts no gap from a report that is no longer fresh, so a
  returning Mani starts with the tolerance whole.

The age of a report is used for nothing else than telling the two apart. A
fault on Babbie's own side is no part of Mani's silence and fails the unit
as today: a repository Babbie cannot open to the second node, or an identity
it cannot read. A failed unit then means a gap that Babbie can see for
itself or that a present Mani reported, past the tolerance. The second
copy's own health check, which is planned and will watch this unit, takes
that meaning, and a workstation that is off never turns it red.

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
else is delivered before, and until then the service shows Mani as offline.
One small change after the return carries the public half, and Mani's first
report makes it present.

## Where each part lives

| Repository | What it gains |
|---|---|
| pentaxis93-nix-config | The module of the mechanism; the sealing's account and program; the second copy's account; every public half; the checks; this repository's guidance |
| The operator's dotfiles | The making of each key when applied; Babbie's pinned host key and node id; the one form of the call; `seal` on Oreb; the timer and its program on Mani; their tests |
| escapewheel.org | The sitting script's unattended form with its test; the routine's check of the face against the Site entry; the sitting steps rewritten around `seal` |
| weforge-infra | The devices' addresses and the second copy's program, handed to the module; the second-node service as part 2 has it; its operations text; the bump that puts each part on Babbie |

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
it, which means the sealing and the second copy and nothing else. Records
of decisions are left as they are (principle 10).

## The order, and the operator's acts

Part 1:

1. The operator at Oreb, with one pasted line: the sealing's key is made,
   by the command the dotfiles use, and its public half is sent to Babbie.
2. escapewheel.org: the unattended form and the check against the Site
   entry, on `entry-routine`'s merged changes. The dotfiles: the part for
   Oreb. This repository: the module, the sealing, and the public half.
   weforge-infra: the addresses, and the bump.
3. The deploy, by the operator's hand at Oreb. After it the dotfiles' and
   escapewheel.org's changes merge, and the operator applies the dotfiles
   and installs the new kit.
4. The first sealing by the new `seal`.

The key comes first, and the new `seal` reaches Oreb only after the deploy,
so that the daily sealing by today's route never breaks in between. The
plan established this order.

Part 2:

1. weforge-infra: the program's two words and the service's change. This
   repository: the second copy's account. The dotfiles: the part for Mani.
   From this delivery the unit no longer fails for Mani's absence.
2. The operator at Mani, at its return: removes Babbie's general key from
   Mani, which is `key-off`'s own remaining act there, applies the dotfiles,
   and sends the public half to Babbie. One visit does both changes' work.
3. The small change that carries the public half, and its deploy.
4. The first report.

The operator's acts are these. Daily, the sealing: the face put on the watch,
Wireless debugging turned on, and `seal`. Once each: the line and the visit
at Oreb, and the visit at Mani's return. And the deploys: the plan
established that each deploy of this change restarts Babbie, since by
weforge-infra's rule any change to the guest's configuration restarts the
guest. Such a deploy is the
operator's hand (principle 4), on the Mayor's schedule. The plan orders the
work so that there are two: one for part 1 with part 2's side on Babbie, and
one for Mani's public half.

## Failures

Every refusal says what happened and what to do, and leaves nothing
half-written.

**The sealing.** `seal` stops with its reason when Babbie cannot be reached,
when a name is out of form, when the kit has no unattended form, when the
watch is not found, when more or fewer than one face is listed, when `send`
refuses, and when the sums differ. On Babbie the session refuses a face that
is not the working named and a face already kept. In each case what was
copied stays on Oreb, and the operator runs `seal` again once the cause is
set right. An Oreb that is off or away is no failure at all (principle 12).

**The second copy.** When Mani cannot reach Babbie, when an answer is out of
form, or when `holds` refuses, Mani reports nothing and writes the reason in
its own journal. Babbie then shows Mani as offline, with the time of its
last report. A timer broken on Mani thus looks on Babbie like a Mani that is
off, and fails nothing; the operator accepted this with decisions 2 and 4, since
the repositories on Babbie and the nightly archive do not depend on Mani.
The time of the last report is what tells a reader how long it has been.

## Proofs

Each part is proven in the repository that owns it.

- **Here**, in the VM check, for each task's account: the key gets no shell;
  a command is refused unless it is one of the task's words; no terminal and
  no forwarding is given; a call from another address is refused; the
  account is in no group but its own and is not trusted by Nix; and the
  folders admit only what the mechanism says. For the sealing's program: the
  name's forms, each one the pattern forbids among them; the size limit and
  the limit of waiting archives; two sends that do not collide and replace
  nothing; an archive with a link, a device file, an absolute path or `..`
  refused; and nothing left after a refusal.
- **In the dotfiles**, each device program against stand-ins for Babbie and
  the kit: an answer out of form is refused; a name with a space and `&`
  reaches the kit as one argument; with no face due `seal` asks for the name
  and holds it to the same pattern; the sums are compared; the call has
  exactly its fixed form; and a key is never replaced.
- **In escapewheel.org**: the unattended form copies under the given name
  when one face is listed, copies nothing when none or two are, and reads no
  input; the routine refuses a face that does not match the named working's
  Site entry, and `unpack` refuses a face already kept, as it does today.
- **In weforge-infra**: the two words; `holds` replacing its report whole;
  the service's gaps by kind from a fresh report; and a Mani with no fresh
  report shown as offline with the last report's time, the unit not failed.
- **Live, at each delivery.** From Oreb: the sealing's key, asked for a
  shell, is refused, and a sealing by `seal` arrives whole. From Mani the
  same, and the first report shows Mani present and the unit active.
  Babbie's own key is still refused on each device, as `key-off` proved.

## Left to the plan

The plan measures or establishes these, and none changes the design: the
size limit of a sealing's archive (the largest so far is 22 MB) and the
limit of archives waiting in the inward folder; the exact pattern of a
face's name, within what part 1 says of it; the limit on the number of
repositories in one answer; the unattended form's interface, how it reports
the archive and its sum, and how the watch's address is given when the
remembered one fails; whether the sitting script keeps its interactive form
in the kit; where the exchange directories sit in Babbie's storage, which
weforge-infra owns; and whether any deploy here restarts Babbie.

One question of words is the plan's too: whether escapewheel.org's own
words "sitting" and "sitting kit" change to follow the operator's word for
the act, the sealing. This spec uses the sealing for the act and leaves
those names as they stand.

## The outside review

A model of another provider read the finished spec against its sources on
2026-11-27. The operator decided four points after it, decisions 2 to 5
above. Decision 2 withdrew the declared absence the spec then had, with the
operator's standing act of declaring one and its early delivery. Decision 5
settled three answers then listed as from silence: the one command, a
sealing of several faces, and the command's and the account's names. The
review's other findings were each checked against the sources and taken:

- The case decision 3 closes is named: a face never kept, such as a personal
  face, which must not reach the public history.
- Each writing word has its own rule for files: `send` never replaces and
  cannot collide; `holds` replaces its one report by writing and renaming.
- `send` has a limit of waiting archives, and refuses an archive holding
  anything but regular files and directories under one relative folder.
- The sitting steps' sections that change are named as they stand, "Copying
  one face" and "What a session does", with what each becomes.
- That Oreb's key has no passphrase is listed under "Answered from silence".
- Decisions 6 and 7 cite what they rest on: principle 2 read as narrowness,
  `key-off`'s reason, and the standing decision on an envoy spec.
- The face's name is data and never code, with what its pattern forbids and
  what it must admit.
- "Answered from silence" is in two groups, with every entry kept that the
  operator has not since decided.

## Answered from silence

No decision, standing decision or principle of the operator's covered these
answers when they were given. Each is the envoy's or the hand's own, with
its reason and the option set aside. Three answers once listed here are the
operator's since decision 5 and stand there: that the daily act is one
command, that a sealing of several faces has no command of its own, and the
names `seal` and `sealing`.

### Trade-offs

1. **On Oreb the sealing runs as the operator's own account, not an account
   made for it.** Reason: with the direction turned, Babbie can send Oreb
   only one name of exact form, checked by a small program the operator
   applied from their dotfiles; and the sealing already runs as their
   account, by their hand. Set aside: an account of its own on Oreb, holding
   adb's key, the kit and the sealings, so that a flaw in handling that one
   name would reach a watch's packages and no further. Its cost is a one-off
   setup, the watch paired once more, and a step through sudo each day.
2. **The second copy's Babbie-side program lives in weforge-infra.** Reason:
   the service that reads and writes the same files is there, so the files'
   form has one owner and one set of tests. The operator placed the keys and
   the device-side scripts in their own setup and said nothing of programs
   on Babbie's side. This entry puts no key and no device-side script in
   weforge-infra. Set aside: the program in this repository, with the form
   of its files shared between two repositories.
3. **`seal` prints a due name and goes on, with no keypress to confirm it.**
   This is a trade-off. Principle 5 argues for the operator's eye: seeing
   that the face on the watch is the one named is something only they can
   do at the watch, and a keypress would ask for it. Against it, a daily
   confirmation is soon answered by habit. What lets the keypress go is the
   automatic check of the face against the working's Site entry. The
   operator has since decided this point, with decision 3. Set aside: one
   keypress before the copy, alone or beside the check.
4. **Oreb's key for the sealing has no passphrase.** Reason: the operator's
   account on Oreb already holds their own key into Babbie, which opens far
   more than the sealing's two words, so a passphrase on the narrow key
   protects nothing and costs a prompt at each sealing. Set aside: a
   passphrase.

### Minor defaults

5. **Babbie's account for the second copy is `second-copy`.** Reason: it
   names its task, as `sealing` does.
6. **Mani's timer runs every five minutes.** Reason: it is the service's own
   period, so a new private repository still reaches Mani within minutes.
7. **A report is fresh for two of Mani's periods.** Past that, Mani shows as
   offline. Reason: one missed run is ordinary, and two in a row mean Mani
   is not reporting. Set aside: one period, which would show a present Mani
   as offline at every late run.
8. **A returning Mani starts with the tolerance whole.** No gap is counted
   from a report that is no longer fresh, and the 30 minutes run from the
   first fresh report that shows the gap. Reason: Mani's absence is no
   fault, so the time it was away is not time a gap was tolerated. Set
   aside: counting from a stale report, which would fail a returning Mani
   at once.
