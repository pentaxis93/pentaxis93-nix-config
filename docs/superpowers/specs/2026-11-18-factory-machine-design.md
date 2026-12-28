# The factory's machine: workers that hold only what the factory needs

Date: 2026-11-18. Status: approved by the operator on 2026-11-18 (about
19:17 UTC), after three outside reviews, as it stood at commit `9fc47ad`, and
amended by the operator on 2026-11-18 (about 20:55 UTC), with their approval;
the plan follows on it without a separate approval of theirs. Slug:
`factory-machine`. Home: pentaxis93-nix-config, with parts in weforge-infra,
the operator's dotfiles, weforge-commons, weforge-method and the weforge
city.

The design was made in an envoy brainstorm on 2026-11-18: the liaison sat in
the operator's chair, answered where the operator's decisions answered,
carried the rest to the operator, and approved the design section by section.
"The operator decided" below marks a decision of the operator's own. The
rest was settled with the liaison, from the record. An outside review then
read the finished design against its sources, and what it found is under
"The outside review".

## Re-cut by the operator's decision (2026-12-22)

**Amended on 2026-12-25.** Babbie is WeForge's hosting, and no second city is
stood up (weforge-commons ADR 0057).

**Amended on 2026-12-28.** Releases of the factory that others install are no
longer planned (weforge-commons ADR 0059), so what the sections below owe to a
release, or say of an adopter, has no subject.

On 2026-12-22 the operator decided that they have one place of work, their city,
with all their projects in it, and that the key that administers WeForge's other
machines does not go into it: it moves to a small separate place that deploys
approved changes. A session gone wrong in a city must not reach the other
machines, a client's among them.

So this change does not make Babbie the machine this design describes: the rename
and the tag are not part of it. The design's rule, that a city's workers hold only
what the city needs, and its answers remain a source for the place that holds the
key and for a hosted city. The plan says which tasks are still this change's
("The re-cut of 2026-12-22"). Decision 1, no root, is wanted on Babbie since
2026-12-26, and has a plan of its own,
`docs/superpowers/plans/2026-12-26-sessions-without-root.md`. What else of the
design is wanted there is not decided here.

What became of the decisions below:

| Decision | Now |
| --- | --- |
| 1 and 2, no root, and no key that logs into another machine | Stand, for every hosted city. On Babbie the first is done by the plan of 2026-12-26, and the second waits for the place that holds the key |
| 3, Babbie becomes the factory's machine | Replaced |
| 4, the machine's key comes off the operator's devices | Stands, and is done here |
| 5 and 12, the name `weforge` and its window | Not part of this change |
| 6, one city to a machine | Stands (weforge-commons ADR 0045) |
| 7, the connectors are hidden | Stands, for every hosted city, and is done here for Babbie |
| 8 and 14, the personal projects leave, with their delegation | Replaced: the operator's projects stay in their city |
| 9, creating a guest is the operator's | Stands |
| 10, the account keeps its name | Stands |
| 11 and 19, the whole change before the release, and its cost | Have no subject: the release was given up on 2026-12-21 |
| 13 and 18, the tag at the rename and the temporary grant | Not part of this change |
| 15, weforge-infra gains the workstations' nodes as delegates | Stands, and is done here |
| 16, 17, 20 and 21, a second signature, the credentials replaced, the label and the rotation | Stand, for the place that holds the key |

The sections from here on are those approved on 2026-11-18. "The door" and "The
claim" are where the place's design starts.

## Amended by change-path (2026-12-20)

Under the operator's decision of 2026-12-20 (Decision 1 in weforge-infra's
`docs/superpowers/specs/2026-12-20-change-path-design.md`), change-path builds
"The restart deploy" in weforge-infra ahead of the door. Until the door
lands, the sessions' account acts as the controller. It writes the marker
in its own state and runs the confirmation as a user unit with the key it
already holds. The unit waits for the health check's timer to produce a
passing run from the current boot. For a restart deploy, the engine always
starts activation detached on the host.

This amends the anti-goal below. A deploy that restarts this machine can run
from it once change-path Part 1 is deployed. When such a deploy touches
change-path's protected paths, the interim policy check refuses it on this
machine. The operator runs it from a workstation. When the door lands, it
wraps the engine as its `deploy-restart` verb, moves the marker and the unit
into the controller's account, and requires the signature this design's
decision 16 specifies for the door's own signed set.

## Intent

WeForge's factory is a set of agent sessions that run unattended. They read
what their account can read and run what it can run. On Babbie, guest 40 of
`metal-1`, that account is the operator's own: it has sudo without a
password, it is trusted by the Nix daemon as root is, and its home holds the
key that administers every WeForge machine. A session that goes wrong there
holds all of it.

The factory release puts the same sessions on an adopter's machine. The
operator decided on 2026-11-18 that the release does not ship that way, and
that Babbie changes too, because the release is proven on Babbie and what
holds there is what the product ships.

This change makes Babbie WeForge's own machine, renamed `weforge`, with one
working account, the factory's, which holds only what the factory needs: no
root, no key that logs into another machine, and nothing of the operator's
that the factory does not use. The powers the sessions lose go to accounts
no session works in, and the few acts the factory's loop still needs from
them are asked through a narrow door.

## What the operator decided

All on 2026-11-18, times in UTC, each with its reason; decision 4 records
its later dates as well.

1. **The release ships no passwordless sudo for the factory's workers, and
   Babbie changes too** (about 06:17). The factory runs on an adopter's own
   machine, and passwordless root turns any session gone wrong into control
   of that whole machine. It is fine on the operator's own machine and not
   in a tool for others.
2. **The workers hold only what the factory needs: no root, and no keys that
   log into other machines** (about 06:25), on the condition that the cost
   is affordable. Closing sudo alone would leave a session gone wrong with
   the person's keys and files.
3. **Babbie becomes the factory's machine, with one account, the
   factory's** (about 06:32). It is not split into an operator's account and
   a factory's, and the box takes the same shape. Nearly all the operator's
   work on it is WeForge, and their future projects will be cities of their
   own. The operator works from their devices and reaches the factory
   through its seat; host maintenance runs through `admin`.
4. **The machine's key comes off the operator's devices** (about 16:29;
   restored on 2026-11-27 to come off at once). The brainstorm showed that
   while a device admits the key, a session reaches that device and, through
   the operator key it holds, root on every WeForge machine. The operator's
   reason: keeping it was not sustainable, and it is time to practise
   responsible security. What holds for the product from the earlier
   decision stands: a factory never holds a key into its owner's other
   machines and never depends on reaching into them, and this machine gains
   its own way to run a deploy that restarts it. Files move by Tailscale's
   file sharing. What a step needs on the devices is done by the operator's
   hand, from a command a session hands them, and the operator accepts that
   friction. Change `device-keys` gave the two recurring tasks to the
   devices themselves, which call this machine, and no key lets a session
   act on a device.

   The decision's record, in order:
   - 2026-11-18, about 06:44: the key stays on the devices as the operator's
     personal setup, since their devices hold little and almost everything
     of theirs is in the cloud. Superseded at 16:29 the same day; neither
     the decision nor its reason holds.
   - 2026-11-18, about 16:29: the key comes off once this change's restart
     deploy is proven, for responsible security, as above.
   - 2026-11-26, about 16:45, made complete at 16:55: the key stays, so that
     sessions on this machine log into the devices and do the work there,
     and the operator's hands are kept for what only they can do (change
     low-friction). The decision of 18 November was not named to the
     operator when this one was put to them.
   - 2026-11-27, recorded about 04:24: the decision of 18 November is
     restored after the Gazette's report of that day published the
     exposure, and the key comes off at once rather than after the restart
     deploy. Low friction is to be kept by narrow means: each recurring task
     on a device gets its own forced-command key that runs one program and
     gives no shell.
5. **The machine is named `weforge`** (about 14:55). A guest that serves a
   named thing carries that thing's name, as `gazette` and `pages` do, and
   the city it carries is already named weforge. "Factory" is taken by the
   software. The cost is accepted: weforge is also the name of the whole,
   and of an old server in records written before 2026-10-26.
6. **One city per machine, a guest counting as a machine** (about 14:55).
   Gas City runs several cities on one machine but does not yet keep them
   apart. Only the name and this guest are this change's.
7. **The connectors of the operator's Claude account are hidden from every
   session on this machine, and the reach that remains is stated** (about
   15:55). WeForge's machines do not need the operator's Gmail, Calendar and
   Drive, and the factory must not have them. The operator uses them through
   Claude, so the account keeps them; hiding is enough for now, and it is
   the only form the product can apply for every adopter, whose factory runs
   on the adopter's own login. Disconnecting them at the account, and a
   Claude login of the factory's own, were declined.
8. **This machine is cleaned of the operator's personal projects** (about
   15:55). They are preserved on the operator's devices, in the Radicle
   nodes there.
9. **Creating a guest is the operator's only** (about 15:55). The one who
   pays for the machines approves and creates them. It can be revisited when
   the factory has its own revenue and pays for its own servers.
10. **The account keeps the name `pentaxis93` in this change** (about
    16:00). The name is not its meaning: it is the factory's account by what
    it holds and does. A rename now would move the home and every stored
    path with it, at a cost of days. The name is decided in the change that
    builds the box's definition, so that it is decided once for every form
    of the factory.
11. **The whole change is done before the release** (about 16:10), at an
    estimated four to six days of the factory's work, where the first
    surveys had measured about a day. The release has no hard deadline, and
    the controller's key in the workers' account is the largest opening the
    brainstorm found. Shipping the product's part first and the door later,
    with the key as a recorded exception, was declined.
12. **The Mayor picks the moment of the rename's deploy itself** (about
    16:43). The Mayor has the visibility to see when it is truly safe.
13. **The guest is tagged on the tailnet as a WeForge guest, at the
    rename** (about 17:18), as WeForge's other machines are. Until then it
    is the operator's own device there.
14. **The operator's nodes on Mani and Oreb both become delegates of every
    personal project, and this machine's node then removes itself** (about
    17:18). Where those projects live in the long run is not this change's.
15. **weforge-infra gains Mani's and Oreb's nodes as delegates** (about
    17:18), as the operator's other private repositories have, each at a
    threshold of one. This machine's node is its only delegate today.
16. **A second signature is required for weforge-infra's few high-value
    paths** (about 20:55): the door's own code, the operator keys, the
    secrets' recipients and the named acts' declarations. The door refuses
    to run a main in which any of those paths changed since the last commit
    it ran, without a signature from one of the operator's own devices.
    Everything else, deploys included, stays autonomous, and the factory's
    node stays a delegate at a threshold of one. The reason: the security
    books the operator's audit read (library record, 1 to 4) hold that a
    sensitive change needs a second party; a session pushed out of alignment
    by prompt injection writes a hostile change without setting out to; and
    Heartwood's
    delegates at a threshold of one are people, where this delegate is an
    unattended agent whose compromise is the threat. It fits the operator's
    principle of 2026-10-15 that a person starts what is alignment-critical,
    and such changes are rare. Keeping the node's full trust and naming
    prompt injection beside the claim was declined. What the reference library
    gave is kept privately in
    `pentaxis93-library: citations/pentaxis93-nix-config/2026-11-18-factory-machine-design.md`.
17. **The controller's key and token are replaced, not moved** (about
    18:27). Without replacement the change would rest on no copy of the old
    key existing anywhere, and three places may hold one: the server this
    guest replaced, left unwiped until about 2026-12-02; sixteen days of
    session records and scratch on this machine; and archives made before
    the move. The secrets in git history that the old key can still read are
    weighed, and the most valuable re-issued. The cost, half a day to a day
    more, is accepted. Moving the key and stating that old copies may exist
    was declined.
18. **With the tag at the rename, the tailnet's policy carries one
    temporary, tested grant from this guest to the two workstations' SSH,
    removed at part 6 with the key** (about 18:55). It is narrower than
    leaving the guest untagged until part 6, when it would reach everything
    the operator's own devices reach. Tagging at part 6 was declined.
19. **The estimate, now six to seven days with the replacement and the
    reviews' changes, is accepted** (about 18:55). Each change was weighed
    one by one for the first release, and the work is the price of gaps in
    security, policy and configuration that came from the operator's
    personal setup carrying into WeForge as a product.
20. **The door's journal records a label for the calling session** (about
    20:55), as untrusted information and never as part of a command, so
    that one session's request can be told from another's and from the
    operator's. Its sources: library record, 5 and 6.
21. **The credentials' replacement becomes a repeatable procedure, run on a
    set interval** (about 20:55), for the controller's key and token, the
    door key, the two build keys and the App's key. The operator gave the
    books it follows (library record, 7 and 8) and no reason
    beyond them.

## The claim

Nothing the workers' account holds, and nothing a worker can run, is root on
this machine, or opens a shell, root or another account's data on any other
machine, except the status and bounded journal of declared units, through
the door's read. A session gone wrong in the ordinary way, one that reads
what it can read and runs what it can run, comes away with no root, no other
machine and nothing of the operator's that the factory does not use.

The claim is about a session that goes wrong in the ordinary way. It does
not claim to withstand a hostile change that a deploy activates, whether a
session set out to write it or was pushed out of alignment by text it read;
the first statement below says which changes wait for a person's signature
and what the rest can reach.

Six statements stand beside the claim, in this document and in the proof
run's record, because each is true and a reader would otherwise find it.

1. **The forge is a door, and its few high-value paths are signed.** The
   factory writes the definitions of its own machines and moves their main
   branches: this machine's node is a delegate of weforge-infra, of this
   repository and of the operator's dotfiles, and where a repository's
   threshold is one, what the node pushes is main. The door runs main's
   programs with the controller's credentials, and a deploy activates main
   as root. Four of weforge-infra's paths are signed: the door's own code,
   the operator keys, the secrets' recipients and the named acts'
   declarations. The door refuses a main in which any of them changed since
   the last commit it accepted until one of the operator's own devices has
   signed it (decision 16), so a hostile change to those declarations waits
   for a person, whether a session set out to write it or was pushed out of
   alignment by text it read. The signature holds those declarations and no
   more. Every other change runs as the factory merges it: the programs the
   door runs with the controller's key (the rest of weforge-infra's `ops`
   crate and its `bin/` commands), their build inputs, and this machine's own
   definition with what it imports can each reach the controller's key
   without a signature; a change to a machine's definition reaches root on
   that machine when it is deployed, and with it what that machine holds,
   its own `admin` keys and its secrets among them; and main reaches the
   operator's devices wherever they
   run what main holds: their dotfiles when applied, weforge-infra's
   checkout when refreshed, this repository when the workstations import
   it. This machine's node is a fully trusted delegate, as each delegate of
   a Radicle repository at a threshold of one is. Review is the loop's
   practice, a separate session reading each change before it merges, and
   outside the four paths no mechanism enforces it. What is mechanical is the
   signature on those paths and the record: the door writes each commit it
   runs, with the label of the session that asked, to a journal the workers
   cannot alter, and keeps that commit itself in storage only the
   controller's account writes, so the record is the code that ran and not
   only its name. Main, to the door, is what the factory's account serves
   it. A person between every merge and its effect is what weforge-commons'
   ADR 0015 rules out; the signature stands only where the operator decided
   a person must.
2. **Two keys open one build service each** on WeForge's build machines,
   and both services run the caller's build code. A check build runs on
   `metal-1` in the Nix daemon's sandbox, as a build user, and a build that
   fetches has that host's network. A run on the compute pool executes the
   client's build code there, as the client's unprivileged account. Neither
   is new: every build this machine asks for already runs so. A third path
   is older than both: this machine's own Nix daemon sends every build a
   session asks of it to `metal-1` with a key that root holds, connecting
   there as `admin`, a trusted Nix user. A session cannot read that key or
   steer that connection, and weforge-infra's guide allowed it because this
   machine's root already held an operator key, which stops being true of
   the workers. The plan points that connection at the untrusted check
   account if builds pass through it, and otherwise this statement names
   the path as it is.
3. **The door's read returns another machine's data**: the status and a
   bounded journal of a declared unit. A journal may hold whatever its
   service logs. WeForge's rule is that no service logs a secret, and the
   door cannot keep a service on another machine from breaking that rule.
4. **The machine's own key logs into each of the operator's devices that
   still admits it**, until the operator removes it from them (decision 4).
   While a device admits it and is on, a session can reach that device and,
   through the operator key it holds, root on every WeForge machine, this
   one included. On this machine the claim therefore holds apart from this
   key. The product has no such key. When the key is removed, the proof run
   records its refusal and this statement is struck. The first statement's
   reach onto those devices does not go with it.
5. **The agents' login reaches what its account reaches.** The factory's
   sessions run on the operator's Claude login. The machine hides that
   account's connectors from every session, but the login's credential sits
   in the account's home, and a process that holds it can ask the account's
   connector service itself. An adopter's factory runs on the adopter's own
   login in the same way, and the product's documents say so.
6. **What a person brings into the account, the workers hold.** The
   operator's logins land in the workers' account, whose shell files a
   session can change. So the operator never types a credential into a
   session on this account, and never forwards their SSH agent to it: a
   forwarded agent would lend a session their operator key for as long as
   the login lasted. Their devices' configuration turns forwarding off for
   this machine explicitly, and a check holds it there.

## Goals

1. The claim holds on the live machine, shown by a recorded proof run.
2. Deploys keep working, with no person in the loop outside the signed
   paths, the deploy that restarts this machine included.
3. The machine runs its own restart deploy with nothing outside reaching in.
4. Guest 40 is `weforge` wherever a current file, a running machine or a
   peer names it.
5. Factory-identity's statement that the GitHub App's key is unreadable by
   the workers' account becomes true on this machine.
6. The factory depends on the operator's devices for nothing.

## Non-goals

- The light install's factory account and its own Radicle identity. They are
  the install's change, as is the account's name in every form.
- Isolating the secrets that only the liaison needs. They stay readable by
  every session for now, the key to the operator's own record among them.
- A wall stronger than an account's between the workers and the controller.
- Reducing the planning store's cost, consolidating WeForge's repositories,
  a guest for another city, and the old server's end of term.
- Commits on Radicle that still name the operator's git identity, which
  factory-identity filed for a change of its own.

## Anti-goals

- A sudo rule of any width for the workers' account.
- Code a worker has not merged running with the controller's credentials.
- A request to the door that carries a path, a branch, an option or any text
  that becomes part of a command.
- A key, token or decrypted secret in a journal, in the door's answer or in
  any record.
- A step of the factory's loop that logs into the operator's devices, once
  the change is complete. Until part 3 lands, deploys that restart this
  machine go through a workstation, by the operator's hand.
  See [Amended by change-path (2026-12-20)](#amended-by-change-path-2026-12-20)
  for the restart deploy route.
- A tailnet client the workers' account controls.
- An edit to a historical record to change the machine's name.

## Constraints

- **The loop does not wait for a person** (ADR 0015). What moves to the
  operator is maintenance, and the signature that a change to a signed path
  needs (decision 16), which is rare.
- **A person starts what is alignment-critical among a tenant's state**:
  creating, destroying or restoring it, and installing, resetting or
  rescuing a host. This is weforge-infra's principle of 2026-10-15, and the
  operator's decision 9 reaffirms it for creating a guest. The rename moves
  a tenant's state without creating, destroying or restoring it, and the
  operator decided that its moment is the Mayor's (The rename).
- **This repository is public** and weforge-infra is private. This document
  names no address, credential or secret.
- **The module the operator's three machines share** stays theirs: what is
  true only of the factory's machine is declared for that host alone.
- **Factory-identity's branches are untouched.** This change makes its
  caution unnecessary and edits none of its text.
- **A change to this machine's interior restarts it**, and the city's
  sessions with it.

## What the survey found

The first surveys counted the sudo grant. A read-only survey for this design
found that sudo is one of five ways the account reaches root or another
machine.

- **The grant.** The account is in `wheel`, which uses sudo with no
  password. Ten days of the sudo log held 150 reads of one firewall table by
  a drill, seven manual starts of the store's collection, five probes, four
  sends by Tailscale's file sharing and a handful of one-off probes.
- **The Nix daemon.** The account is a trusted Nix user, which the daemon
  treats as root.
- **The controller's key.** Babbie is the controller of WeForge's
  infrastructure. Its account's home holds an operator key, admitted as
  `admin` on `metal-1`, on `compute-1` and on every guest, this one
  included, so with the grant gone a session still reaches root here by
  logging in as `admin` on its own machine. The same key decrypts every
  machine's secrets, and the token for the controller's other credentials
  sits beside it. Deploys, the `bin/ops` commands, every check run and every
  cargo run use this key.
- **The operator's devices.** The machine's own key logs into Mani and Oreb,
  which hold operator keys of their own.
- **The agents' login.** Every Claude session on the machine is offered the
  operator's Gmail, Calendar and Drive.

The store's collection, which the first surveys expected to build, exists:
weforge-infra has collected the store on a timer since 2026-11-11, and the
manual starts in the sudo log end that day.

## Approaches

**What the machine must withstand.** *A session gone wrong in the ordinary
way*: chosen, as the claim states it. *A hostile change to the paths that
decide who holds `admin`, who decrypts and what the door does*: chosen, by a
signature from one of the operator's devices before the door runs it
(decision 16); such changes are rare. *A hostile change anywhere*: declined,
because it needs a person or an outside party between every merge and its
deploy, which ADR 0015 rules out.

**Which of the controller's acts stay in the loop.** *Deploys, the commands
that check, reconciling a secret, a read, and named routine acts*: chosen.
*Deploys alone*: declined, since every change that adds a secret would wait
for a person. *Every command*: declined, since a session could then destroy
a tenant by asking.

**The routes that builds take.** *Two keys of the workers' own, each opening
one forced command*: chosen. Building checks and running cargo is what the
factory needs, many times a day, and a key that opens one build service with
no shell is not a login in the sense the rule was given. *No worker-held
key, both through local services*: declined, for the bounded local store's
pressure and a new service in front of the pool. *Both behind the door*:
declined, since every check would become a request.

**Where the controller's key lives.** *An account of its own on this
machine, asked through one forced command*: chosen. It is the pattern
weforge-infra already uses for its build key and the pool's clients, and the
separation factory-identity's minter rests on. *A guest
of its own*: declined for now, as a wall no decision asks for at a seventh
guest's cost; the door moves there unchanged should the operator want it.
*A sudo rule for one command*: declined, because a narrowed rule is still
passwordless sudo.

**The account's name, the connectors and the machine's key** were put to the
operator with their alternatives; decisions 10, 7 and 4 record the answers.

## Design

### The accounts

"One account" means one account that people and sessions work in. The
operator has none of their own on this machine. Beside the working account
stand accounts that no one works in, each holding one credential apart from
the workers.

| Account | Declared by | Holds | Reached by |
|---|---|---|---|
| The factory's, `pentaxis93` | pentaxis93-nix-config | The seat, the city, the node and its key, the agents' logins, the two build keys, the door's key | The operator's devices; the sessions run in it |
| The controller's | weforge-infra | The controller's key, the secrets manager's token, its own clone of weforge-infra | The door alone |
| The minter's | weforge-infra, by factory-identity's delivery | The GitHub App's key | Nothing; a timer runs it |
| `admin` | weforge-infra | Root, by sudo | The operator's devices, by their operator keys; the controller, through the door's fixed verbs |

What separates them is the ordinary separation of accounts, and it holds
only while the workers have no root on this machine. That is the whole of
what this change makes true, for the minter and the controller alike.

Only the first row and the rule are the product's. The controller, `admin`
and the build keys are WeForge's own infrastructure, and an adopter's
factory has none of them.

### What leaves the workers' account

In pentaxis93-nix-config, except where another repository is named.

**Root.** The account leaves `wheel`, and the line that lets `wheel` use
sudo without a password leaves the module the operator's machines share.
With no password and no group the account cannot use sudo at all, and it
loses the standing `wheel` has with polkit. `admin` keeps its own grant,
which weforge-infra declares. The workstations, when they join, state their
own grant in their own host files.

**The Nix daemon.** The account stops being a trusted Nix user, and that
line too leaves the shared module, for the workstations to state their own.
The caches the harnesses need are declared for the whole machine, so nothing
the sessions fetch changes.

**The group `kvm`** goes too. VM tests run on `metal-1`, and nothing the
factory runs here uses it. The builder restores it only if a check shows a
use.

**The journal.** The account joins `systemd-journal`, so that a session can
read why a unit of this machine failed. Reading a log is not root. It does
mean a session reads every unit's journal on this machine, so each unit that
handles a secret is held to logging none: the minter and the door, and also
the tailnet client, the units that place secrets at activation, sshd and
`admin`'s sudo log. The minter's and the controller's units keep the output
of any tool they run from carrying a secret into the journal. A check of
the machine, run as root, searches the journal for the exact values of the
secrets this machine holds and fails on a match, printing nothing of the
value. Run as the factory's account it could only guess at patterns.

**Files to and from the operator's devices.** Tailscale's file sharing needs
root or a named operator of the tailnet client, and sessions send files with
sudo today. Naming the account as the client's operator would hand it the
whole client: it could publish a local port, turn on the client's own SSH
server, which runs as root, or sign the machine into another tailnet. So the
account is given no control of the client. weforge-infra, which owns this
guest's tailnet client, declares two small units instead. One receives:
files sent to this machine land in an inbox directory in the account's home.
One sends: a file the account places in an outbox directory, under the name
of one of the tailnet's devices, is sent to that device and removed.

Both directories are the account's, and the account can replace either, or
anything in it, with a link to somewhere else. So root never opens, writes
or removes a path inside them. Each unit has two halves joined by a staging
directory that only root writes. The half that touches the inbox or the
outbox runs as the factory's account; the half that talks to the tailnet
client runs as root and touches only the staging directory. Sending, the
account's half opens the file following no link, copies its bytes to the
root half, and removes the file itself once it is sent. Receiving, root
takes files from the client into staging, and the account's half moves them
into the inbox as regular files under names made safe. Two more rules hold
for sending: the device must be on a declared list of the operator's
devices; and the file's name must match a strict pattern for a plain name,
with no leading dash, and is passed to every program after the marker that
ends its options.

**The tailnet device.** Today the guest is the operator's own device on the
tailnet, enrolled by hand, and reaches what their policy lets their own
devices reach. By decision 13 it becomes a tagged guest at the rename, as
WeForge's other machines are: the operator tags it in the tailnet's
console, and it then reaches only what the policy grants the tag.

weforge-infra's rule for tagged guests is that the policy grants no
connection a guest starts, and its policy tests deny a guest the operator's
devices' SSH. Parts 2 and 3 are deployed through a workstation, which this
machine reached by SSH when decision 18 was made, so a tag at the rename,
under that rule, would leave nobody but a person able to deploy them. So
with the tag the operator's policy carries one temporary grant, with its own
policy test: from this guest to the two workstations' SSH. The operator
removes it at part 6, with the key. The proof at part 6 is made in that
order: the key is tried while the grant still stands, so that the refusal
recorded is the key's and not the network's; then the grant is removed and
the network's refusal is recorded too. The operator chose this over tagging
at part 6 (decision 18).

Two more things must hold after the tag, and the plan proves both before
the window.
The policy must go on admitting the operator's devices to the seat and to
the node's port, which the operator's logins and the hubs use. And files
must still move: Tailscale's file sharing is built for a person's own
devices, and whether it serves a tagged one is not established. If it does
not, the inbox and the outbox stay as the two fixed places, and the
operator's devices carry files to and from them over their own logins,
which need nothing granted here.

**What is the operator's alone.** The personal vault's CLI, its shell
functions and their test, and the IRC client with its configuration move to
a module that only the workstations import. The secrets manager's CLI, which
only the controller uses, moves to weforge-infra. The stored GitHub login
and the fine-grained GitHub token that weforge-infra places for the account
both leave by factory-identity's delivery, and this change checks that they
are gone. The aliases for the operator's devices leave this machine's SSH
configuration when the key comes off those devices.

**The operator's personal projects** are the repositories on this machine
that are not WeForge's or the city's. Each is shown to be held on the
operator's devices' nodes before it is removed. A name is not the only test,
since some repositories without the `weforge` prefix are WeForge's or the
machine's; any whose side is unclear goes to the operator by list first.
Removing a checkout is not enough: this machine's node is a delegate of
those projects, and a delegate can move their main from anywhere. So for
each project the node first makes the operator's nodes on Mani and Oreb
delegates, by decision 14, and then removes itself, and the cleaning is
complete when this machine's node is a delegate of none of them.

**The connectors.** Claude Code's managed settings on this machine, which a
session cannot change, switch the account's connectors off for every
session. Statement 5 says what this does not do.

**The check.** The VM check that asserts `sudo -n true` succeeds is
inverted, and widened to the claim: sudo refuses; the account is in neither
`wheel` nor `kvm`; it is not a trusted Nix user. weforge-infra's own check
adds what only it can see: no key in the account's home is admitted as
`admin`.

**Staying:** the machine's own key, which the planning hubs' sync uses
through this machine's own address; the key to the operator's own record;
what only the liaison needs; the agents' logins.

### The two build keys

Both are weforge-infra's to declare. Each pair is a secret of this guest,
minted as other guests' pool keys are, placed readable by the factory's
account, with its public half committed where the other machine admits it.
Each is admitted only from this guest's own addresses, restricted to no
shell, no terminal and no forwarding, for one forced command.

**Checks, on `metal-1`.** Today the check runners build every check, VM
tests included, in `metal-1`'s store by connecting as `admin`, a trusted Nix
user there. `metal-1` gains an account for check builds that is not `admin`,
is in no privileged group and is not a trusted Nix user, with the Nix daemon
as its one forced command. Through it a session can add derivations and
sources and ask for sandboxed builds. It cannot import an unsigned output,
override the daemon's settings or run anything outside a build's sandbox.
The runners on this guest use that account. The workstations go on as they
do.

Whether a whole check run passes through an untrusted connection is proven
before the build relies on it. If it does not, the plan first finds which
setting an untrusted client cannot pass and sets it on `metal-1`'s daemon
instead. Only if that fails do checks build through this machine's own Nix
daemon, which delegates with its root-held key, with their outputs landing
in the local store, which the collector and the health check already watch.
In that case the plan states the local store's headroom and limits how many
check runs go at once, so that the store cannot fill before a collection.
The plan records which route it took.

**Cargo, on the compute pool.** Today this machine's pool client uses the
controller's key and shares an account on `compute-1` with the workstations.
`compute-1` gains a client account for this guest, admitting its pool key,
as the `gazette` guest has. The pool's own rules then hold for it as for any
client: its shell accepts a run and the confined mirror operations and
nothing else, and the account's mirrors, crate cache and toolchains are its
own. A pool run executes the client's build code, since a cargo build runs
build scripts and tests; what bounds it is the pool, which runs it as the
client's unprivileged account inside the pool's resource slice. The client
rule is the pool's, and goes with the pool wherever it runs.

weforge-infra's policy checks gain three: the check account's only key line
is the forced, restricted one from this guest; that account is not a trusted
Nix user; and this guest's pool account admits only its pool key.

### The door

All of it is weforge-infra's: the controller's account on this guest, the
door's program in its `ops` package, and the key that asks.

The controller's account holds, in its own home, the controller's key, the
secrets manager's token and a clone of weforge-infra that it alone writes.
sshd on this machine admits one key to that account: the door key, a secret
of this guest placed readable by the factory's account, admitted from this
machine's own addresses only, restricted, with the door as its forced
command. The account has no other way in and no login shell.

**A request** is a verb and a target from a fixed list, optionally the
commit the caller expects, and the caller's label. Nothing else is read from
the caller, with one exception stated below. The label names the calling
session (decision 20): held to a strict pattern, it is written to the
journal beside the request as information the caller chose and the door
does not trust, and it is never part of a command.

| Verb | Target | What runs |
|---|---|---|
| `deploy` | `metal-1`, `compute-1` | The deploy that `bin/deploy` runs today |
| `deploy-restart` | `metal-1` | The same deploy, when it restarts this machine |
| `secrets reconcile` | A declared machine | As today, committing in the door's clone |
| `secrets public-key` | A declared machine and secret name | As today; it prints a public key |
| `backup prove` | A declared tenant | As today |
| `verify`, `compute prove`, `version` | None. Where the command takes a checkout or a vantage host today, the door supplies its own clone and a declared host | As today |
| `read` | A declared machine, and a unit's name or none | The unit's status and its journal, bounded in lines and time; with no unit, the machine's failed units and its health check's last result |
| `controller next-key` | None | Makes the controller's next key in its own account and prints its public half, for the credentials' rotation |
| A named act | Its name | The one command its declaration fixes |

Anything else is refused with the list. Creating a guest, destroying,
restoring, installing, resetting, rescuing and any free command are not on
it. They are a person's.

**A named act** is a routine act inside a guest that the loop needs and that
a session runs as `admin` today. It is declared in weforge-infra's main as a
name, one machine and one fixed command there, and the caller supplies the
name and nothing that becomes part of a command. Four are declared first,
each found in weforge-infra's operations guide as a step a deploying task
takes today:

- **The seed's check**, which ends every deploy that changes the seed: it
  reads the versions the seed's programs report and starts one oneshot unit.
- **The seed's publish**, the last step of releasing the `weforge` command.
  It takes a version that must already be in the merged record, and the
  release's files on the door's input. The input is a bounded stream of
  files in the order of the merged record, which supplies their names and
  sizes; the stream supplies bytes only, and nothing is unpacked as an
  archive. The publisher checks every byte against the merged record, by
  digest and a delegate's signature, before it exposes anything, as it does
  today. A stream is used, and not a directory the factory's account writes
  and the controller reads, because a directory would let a file be swapped
  between its check and its use. The check guards against a wrong file, not
  against the factory, whose own node is among the delegates that sign.
- **A following guest's retry of its build**, after a failure whose cause
  was outside the repository: it clears the guest's failure marker and
  starts its build unit.
- **Starting Gazette's day**, after a deploy that restarted the Gazette's
  guest during a day.

The plan reads the operations guide and a month of deploying tasks for any
other act of this kind before the build, and what it finds is declared the
same way or named as a person's.

A named act is not a free command. It is one of three forms, and the
declaration gives only the form's parts: start a named unit of the machine;
remove a named marker file under a named service's state directory; or run
a program that the guest's own definition installs for the purpose, named
there, with arguments the door builds. The four acts above are each of
these forms. weforge-infra's checks hold a declaration to the forms and
refuse any other.

A new routine act joins by a merged change that declares it, so the list of
what a session can cause on another machine is a file on main, reviewed as
any change. A named act may never be one of the acts that are a person's.
The forms keep a declaration from reaching for one by accident; they do not
bound what a unit or an installed program does, which is main's to say, as
the first statement beside the claim has it.

**What it runs.** Before each verb the door brings its clone to
weforge-infra's canonical main as this machine's node holds it, and runs
only that commit's programs. A caller that names a commit is refused unless
it is that commit, so a deploy cannot activate a main other than the one the
caller checked. The door holds one lock for its whole run. It writes each
request, the caller's label, the commit and the outcome to the journal, and
streams the command's own output and exit status to the caller.

**The signed paths.** weforge-infra declares the four high-value paths of
decision 16 in a file that is itself among them: the door's own program and
its declaration on this machine; the operator keys; the secrets' recipients,
which are the committed rules and every machine's public key they are
rendered from; and the named acts' declarations, which the door reads from
their own file. Before it runs a commit, the door compares those paths
between that commit and the last commit it accepted. Where any differs, it
runs the commit only if the commit carries a signature made with the key of
one of the operator's own devices. The devices' keys are a file the operator
places in the controller's account, as they place the token, and no change
to main can alter it, so that no change can name its own signer. The first
commit the door runs is signed the same way. Otherwise it refuses, naming
the commit and the paths that changed and saying that a device's signature
is a person's act. A reconcile is refused while the recipients the door
would render differ from the committed rules, so that a recipient changes
only by a signed change. A signed commit is recorded as such in the
journal.

The node's storage belongs to the factory's account, so the door takes main
from it as it would from any source it does not trust. It fetches over SSH
into the factory's account, with a key that account admits for one forced
command, git's upload of that one repository. The upload therefore runs as
the factory's account, never as the controller over the factory's files and
their configuration. The controller's own git configuration refuses the
local-path transport and checks every object it receives, and the door
checks main out by its exact commit. The storage is opened to no other
account. weforge-infra is private, and its existing way of opening a node's
storage to a build account is for public repositories only, so it is not
used here.

Once it holds its lock, and before every verb, the door clears a git lock
left by an interrupted run, resets and cleans its clone, and checks main out
afresh. `read`, `version` and `secrets public-key` do not wait on the lock a
deploy holds: they run from the last commit the door accepted, kept apart
from the clone the lock resets, so a long or hung deploy never blinds
diagnosis.

**What callers see.** `bin/deploy` and `bin/ops` remain the commands a task
names. Run on this guest by the factory's account, each asks the door, with
the calling session's name as its label, when the door is there, and runs
as it does today until then, so the change that brings the door can merge
before its deploy. Run on a workstation with an
operator key, each works as today. A verb that is not on the list answers
that it is a person's.

**A secret takes two merges.** Today a worker declares a secret and
reconciles it in one branch. The door runs only merged main, so the
declaration merges first; `secrets reconcile` then commits in the door's
clone and returns that commit as a patch on its output; and a worker applies
the patch and delivers it as any change. The commit holds only encrypted
files and public facts. The factory's account needs no way into the door's
clone, and the door writes nothing into the factory's storage.

**The controller's credentials are replaced, not moved.** The key and the
token in the factory's home today came from the machine this guest
replaced, have sat in the workers' reach since, and are held in every
archive and snapshot made meanwhile. Moving the files would leave every one
of those copies working. So they are replaced, by the operator's decision
17.

A new key is made inside the controller's account, where no session has
ever read it, as the minter's key is written straight into the minter's.
Its public half joins the operator keys and the secrets' recipients by a
merged change, and a deploy admits it. The old key then leaves the operator
keys and the recipients by a second change and deploy, after which it logs
in nowhere and decrypts nothing written from then on. The old files are
removed from the factory's home by the factory's account itself, so that
root removes nothing by a path the account controls. The secrets manager's
token is replaced the same way: the operator makes a new machine token and
places it in the controller's account, as `admin` becoming that account, and
revokes the old one. These are steps of the door's part, made by today's
route. The backup takes the controller's home.

Replacing the key does not reach back. Every secret in weforge-infra's
history was encrypted to the old key, and a holder of both that history and
the old key can still read those. The plan lists each secret so held, with
what its holder could do with it, and proposes which are re-issued, in this
order of value: first what opens a service from outside WeForge's machines,
such as an enrollment secret, a storage account's key or an API key; then
keys that log into a machine; last the passphrases that only guard data
behind those. The operator decides from that list.

**The credentials' rotation.** The replacement above is the first run of a
procedure that weforge-infra's operations guide states and the city repeats
on a set interval (decision 21), for the controller's key and token, the
door key, the two build keys and the App's key. The door makes the
controller's next key in its own account (`controller next-key`), and the
key then joins and leaves the operator keys and the recipients as above; the
door key and the build keys are issued anew by their declaration and the
door's reconcile, and the machines that admit them are deployed; the token
and the App's key are made by the operator, the token at the secrets manager
and the App's key at GitHub, and placed as at their first making. A step
that changes a signed path waits for a device's signature. While a key is
being replaced the door offers both the current key and the next, so that no
deploy confirms with a key the machine no longer admits. The interval is
declared with the city's order that opens the procedure's task when it falls
due, and the procedure names it.

A restore of an archive made before the replacement would put the old files
back in the factory's home. They would be dead, since the old key and token
are revoked, and the recovery guide has the person restoring remove them.

The backup and the health check run as root over paths the factory's account
controls. The plan checks each such job, so that none carries another
account's file to where the factory's account can read it.

**What the door does not bound.** A deploy activates whatever main holds.
The door narrows who holds the credentials and what can be asked. It does
not judge the change, which is the first statement beside the claim.

### The restart deploy

**2026-12-20 amendment (change-path).** The door inherits activation that
always starts detached on the host and a user confirmation unit that waits
for a passing run from the current boot's health check timer. These rules
supersede the detachment fallback and the root unit below. See
[Amended by change-path (2026-12-20)](#amended-by-change-path-2026-12-20).

A deploy of `metal-1` that restarts this guest is refused from inside it
today. The deploy tool's safety is the reason: the host activates, waits for
the deploying side to confirm, and rolls back if no confirmation comes, and
a guest that has just been restarted cannot confirm. So the Mayor runs such
a deploy from one of the operator's workstations, reached with this
machine's key.

The plain `deploy` keeps that refusal, so no ordinary deploy stops the city
by surprise. The Mayor asks for `deploy-restart` at a seam it picks, as it
picks one now. The door then:

1. Runs the guard as today, to learn whether the deploy restarts this
   machine. If it does not, the request proceeds as a plain deploy.
2. Writes a marker in the controller's own state: the commit, where the host
   waits for confirmation, and a deadline.
3. Starts the same deploy with a confirmation window long enough for this
   guest to restart and report healthy. The deploy tool is built for most of
   this: the host's activation waits for a confirmation file to be removed,
   takes its window as an option, and ignores the hangup when the connection
   drops. Whether the switch it starts also survives is not established:
   the confirmation file is made only after the switch ends, and the switch
   may fail when it writes to a connection that has closed under it. The VM
   test cuts the connection in the middle of the switch to settle it, and
   if the switch does not survive, the door starts the activation on the
   host detached from the connection.
4. The host activates and restarts this guest. The door, the city and every
   session stop with it.

After the restart, a unit of the machine finds the marker at boot and has
the machine's health check run afresh. The unit runs as root: it must start
the health check, which is root's, and read its result, and an unprivileged
account can do neither. It is the machine's own unit, declared in
weforge-infra, takes nothing from the factory's account, and uses the
controller's key only to confirm. It does not trust a stored result: the
run must belong to the current boot. It then waits a settle period, over which the health check goes on
succeeding, the city's supervisor stays up, and sshd and the door go on
accepting, so that a machine that comes up and then fails is not confirmed.
Only then does it confirm to the host with the controller's key,
records the outcome in the journal and clears the marker. If the machine
never becomes healthy inside the window, the unit confirms nothing; the host
rolls back and restarts the guest into the system it ran before, and the
unit finds a marker past its deadline, records the rollback and clears it.

Nothing outside reaches in at any step, and the operator's devices are not
part of it. The city comes back as it does after any restart of this
machine, and the task closes on the journal's record: the machine and the
city's supervisor back on the commit asked for, or rolled back.

The window's length is set from a measured restart of this machine to
healthy, the city's supervisor and the settle period included, with its
margin stated. A window
guessed short rolls back a good deploy, and one guessed long leaves a failed
one unhealthy for longer than it need.

Three limits. A deploy that needs the host itself rebooted is still a reset,
which is a person's. A restart deploy that fails takes the window's length
to roll back. And the deploys of this change that come before the door are
made by today's route, since the door does not exist until it lands.

### The operator's host work and the workstations

Nothing is built for the operator's host work. Their devices each hold an
operator key that weforge-infra already admits as `admin` on every machine.
Host work is the operator at one of those devices, or an agent session they
run on a workstation, which holds the checkouts and the recovery tools. It
covers the acts that are a person's, free work in an `admin` shell, and the
recovery procedures.

When the loop meets one of those, the Mayor escalates through its channel,
naming the command and its target as the task wrote them, and the task
waits. ADR 0015 already names an act only a hand outside the city can do as
a reason to escalate.

One practice has the factory reach into the operator's devices as routine.
weforge-infra's bootstrap guide has the controller, after every merge to its
main, push the reviewed commit to each workstation's checkout and build the
recovery outputs there, so that either workstation can start a rebuild when
the host is lost. The design turns it around. Each workstation refreshes
itself: a timer there fetches weforge-infra's main through the workstation's
own node, fast-forwards the reviewed checkout and builds the recovery
outputs, beside the hourly mirror the workstations already run. A
workstation that is off catches up when it is next on. The timer is declared
in the operator's dotfiles. It does not change what the workstations trust:
their mirror already builds and runs weforge-infra's programs from that
checkout every hour, and the first statement beside the claim names it.

The seed's check has a second step that a session runs on a workstation
today. It moves to this machine, through the pool, as part of the seed's
named act. The plan proves first that a pool run can reach the seed's public
address. If it cannot, the step is named beside the claim as a dependence
and a follow-up is filed.

Until both are moved, what either needs on a workstation is done by the
operator's hand, since the machine's key comes off the devices at once
(decision 4, part 6). With both moved, the
factory needs nothing on the operator's devices.

### The minter

Factory-identity's texts say the GitHub App's key is unreadable by the
workers' account once the workers hold no root, and that until then a
session that escalates can read it. Three things together make the first
half true, not the grant alone: the sudo grant gone and the account out of
`wheel`; the account no longer a trusted Nix user; and no key in the
account's home admitted as `admin`. The App is not registered on this
machine until all three are deployed, unless the operator chooses otherwise
knowing what those texts say. Registration is the operator's own act.

Factory-identity has the owner run the registration, and the trial's
exchange, as the minter's user at a terminal on the machine. On this machine
that is the operator, from their device, as `admin`, becoming the minter's
user for the one command. No session can do it.

### The rename

Guest 40 becomes `weforge` wherever a current file, a running machine or a
peer names it. Its number, its granted IPv4 and IPv6 addresses, its SSH host
identity, its node's DID, its backup account and its Borg repository do not
change. Its network card's address and its link-local address do change,
since weforge-infra derives both from the tenant's name; the host's
declarations follow in the same deploy, and the rehearsal covers it. History
keeps its words: specs, plans, evidence, decision records and the planning
store's records are not edited.

| Where | What changes |
|---|---|
| pentaxis93-nix-config | The host directory and the module output; the host name; the node's alias; the check; the SSH aliases (`weforge`, `weforge-seat`), the first replacing an alias of that name for a server that no longer exists, and both turning agent and display forwarding off explicitly; the README and agent guidance |
| weforge-infra, declarations | The tenant and its guest directory with its encrypted files and their sops rules; the backup facts; the two health checks' names; the custodian's two secrets named for the tenant; the controller key's name among the operator keys; tests and the ops code's fixtures; the current documents |
| `metal-1`, state | The guest's dataset with its places, their mount points, and the guest's runner state, moved in place |
| The tailnet | The device's name, and so its MagicDNS name; and its standing, from the operator's own device to a tagged guest, by their act in the console. weforge-infra declares the client's host name for this guest, which is enrolled by hand and has none declared today |
| What peers store | The node's advertised address; the `connect` entries and SSH aliases on the operator's devices, in their dotfiles, where the two aliases for this machine also turn off agent and display forwarding explicitly, with a check; each planning scope's hub address, stored on this machine and on those devices |
| weforge-method, weforge-commons, weforge, the city | Current guidance and READMEs that name the machine, each by a small change of its own |

**How the state moves.** A guest's name is its dataset's name on the host.
The host's unit that prepares a guest's dataset creates one when it finds
none, so deploying the new name alone would give `weforge` an empty dataset
beside the old one, and rolling that deploy back after a move by hand would
give `babbie` an empty one. A procedure of several steps on the host has a
second fault: the Mayor's session runs on the guest the window stops, so
nobody would be watching the steps after the first.

So the configuration makes the move itself, in both directions, and the
window is one deploy.

- The host's dataset preparation learns that a guest may have been renamed.
  When the dataset it is to prepare is missing and the dataset of the
  guest's declared earlier name exists, it snapshots that dataset, renames
  it with its children, sets their mount points, moves the runner's state
  directory, and marks the dataset with the name it came from. When the
  dataset it is to prepare is missing and another dataset carries that mark
  for its name, it renames that dataset back. Only when neither holds does
  it create a dataset.
- The move back is the exact inverse of the move forward, step for step:
  the guest stopped and its filesystems unmounted first; the dataset renamed
  back; its children's mount points back, which a mount point inherited from
  the parent carries with the rename; the runner's state directory back; and
  the mark cleared. The snapshot taken before the first move is kept.
- This logic is deployed first, under the old name, as a change of its own,
  because it must be in the generation a rollback returns to. A change to
  the dataset preparation restarts the guest, so this deploy too goes by
  today's route.
- The renamed configuration is then deployed. Dropping a guest from the
  host's declaration does not stop it: its runner is a template unit that a
  deploy leaves running, which is why destroying a guest stops it by name.
  So the forward move itself stops the earlier name's runner and its
  file-sharing daemon before it touches the dataset, as the move back
  does. The host then moves the state and starts `weforge`, which boots
  with its home, its host key, its tailnet identity and its node's key. If the activation fails or
  is not confirmed, the deploy tool rolls back to the generation before, and
  that generation moves the state back and starts the guest under its old
  name.
- The earlier name is removed from the declaration in a later change, once
  the rename is proven.

A VM test of a host with a guest proves the move forward, the move back on a
rollback, and that no path leaves an empty dataset in use, before the
window. It checks each step of each direction, not only that the guest
boots.

**Who runs it.** The Mayor picks the moment itself. The operator decided
this on 2026-11-18 (about 16:43): the Mayor has the visibility to see when
it is truly safe. The window runs from a workstation, by today's route for a
deploy that restarts this machine: by the operator's hand, or by a narrow
key once one exists, since the machine's key is off the devices (decision
4). Before the window the tenant's latest backup is read back as restorable
and its time recorded, so that the way back does not rest on the snapshot
alone; and the tailnet is checked for a device already named `weforge`,
since the client would otherwise take a numbered name. The city and its
sessions stop with the guest through the window, and the Mayor's mail
announcing it says how long it expects and how the city is seen back.

**The order within it.**

1. weforge-infra's dataset preparation learns the rename, merges and is
   deployed, under the old name.
2. pentaxis93-nix-config's change merges: the host and module under the new
   name, with the old module output kept as an alias, so that no other
   change that bumps the input fails in between.
3. weforge-infra's rename merges when the Mayor is ready to deploy it: the
   input bumped, the declarations renamed, the new health checks made. From
   this merge until the window, any deploy of `metal-1` makes the move, so
   the two are kept close. The deploy guard, which today refuses only a
   deploy that stops or restarts this guest's own runner, also refuses,
   from inside the guest, a deploy whose target no longer declares the
   guest it runs in; without that, an ordinary deploy from inside would
   pass the guard and stop the machine under itself.
4. The window: the deploy.
5. At once after: the hubs' addresses on this machine, the node's address,
   and the tailnet name read back.
6. The operator's devices: the dotfiles' change, merged by the city and
   applied by the operator, and the hubs' addresses there. Until they apply
   it their old aliases do not resolve, and the tailnet name is what they
   type.
7. The small changes to current guidance elsewhere; the old module output
   and the earlier name removed; and the obsolete health checks removed.

Texts on branches not yet merged, factory-identity's among them, say Babbie
and are not touched. Where such a text is a current document when it merges,
the change that merges it uses the new name.

## Parts, in order

Each part is a change with its own merge and deploy, and none leaves a
session without something it needs in between. The order is the order within
this change. Where the change stands among the others on the road is the
Mayor's, and the operator decided on 2026-11-18 that the change reducing the
planning store's cost is built before this one.

1. **The rename.** pentaxis93-nix-config, weforge-infra, the operator's
   dotfiles and small text changes elsewhere. It comes first for three
   reasons: it renames encrypted files and their keys, which the later parts
   make a person's work, so first it is done by today's means; everything
   the later parts add is named once; and the later parts' checks run
   against the final names. The cost is that the
   riskiest window comes before any of the isolation lands, which is
   accepted because nothing of the isolation depends on the old name.
2. **The two build keys.** weforge-infra. First the proof that checks build
   through an untrusted connection, or the fallback taken; then the accounts
   on `metal-1` and `compute-1`, and the runners switched on this guest.
3. **The door.** weforge-infra. The controller's account; the door with its
   verbs, the read and the named acts; the check on named acts; `bin/deploy`
   and `bin/ops` asking the door on this guest; the signed paths and the
   journal's label; the restart deploy with its unit, its VM test and its
   measured window; and the controller's credentials replaced, in the steps
   the door's section gives, as the first run of the credentials' rotation,
   whose procedure weforge-infra's operations guide states. Its deploys
   are the last by today's route, and at their end the factory's home holds
   no credential of the controller's.

   **2026-12-20 amendment (change-path).** The door inherits the restart
   deploy's engine, unit, VM test and measured window. Its deploys follow the
   amended route above. A restart deploy that touches change-path's protected
   paths still goes through a workstation until the door takes over.
4. **What leaves the workers' account.** pentaxis93-nix-config, then
   weforge-infra for the two file-sharing units and the input's bump. Its
   deploy restarts this machine and is the door's first restart deploy, so
   this part proves the restart deploy on the live machine.

   **2026-12-20 amendment (change-path).** change-path's Delivery 2-2 is
   the first restart deploy from this machine. This part proves the first
   restart deploy through the door on the live machine.
5. **The workstations refresh themselves.** The operator's dotfiles and
   weforge-infra's bootstrap guide. With it, this machine's node makes
   Mani's and Oreb's nodes delegates of weforge-infra, by decision 15.
6. **The machine's key comes off the operator's devices**, at once and
   ahead of the other parts (decision 4): off Oreb on 2026-11-27, and off
   Mani when it is next on. No repository declares those devices' authorized
   keys, so the removal is the operator's own act. This machine's aliases
   for the devices leave its declaration with the key (change key-off), and
   its check holds that they are gone. The proof run
   tries the key against both devices while the tailnet's temporary grant
   still stands, and records the key's refusal; the operator then removes
   the grant, and the network's refusal is recorded too. From
   then the fourth statement is struck, and the route through a workstation
   is a person's recovery.
7. **The record and the guidance.** A record proposed in weforge-commons,
   since the rule binds every form of the factory: the workers hold only
   what the factory needs; the claim and the statements beside it; and which
   acts are a person's, a device's signature on the few signed paths among
   them. The record says which earlier records it amends:
   ADR 0015, where a worker runs with its machine's keys and where no person
   stands between a merge and its effect, and ADR 0019,
   where the factory works with the person's keys, as ADR 0033 already
   amends it. weforge-infra's agent guidance and its operations,
   recovery and bootstrap documents rewritten to the door's line. The pack's
   Mayor fragment, where it sends a restart deploy through a workstation, and
   the Mayor's guidance on carrying a signature to the operator when the door
   refuses a signed path. The city's order that opens the credentials'
   rotation when its interval falls.
   The pack's README gains the statement for users that decision 7 asks for.
   This repository's README and agent guidance say what the machine is now.
8. **The cleaning and the proof run.** The operator's personal projects
   leave, with their delegation; then the proof run on the live machine,
   recorded as evidence in weforge-infra.

## Completion

The change is complete when the proof run's record holds each of these,
tried as the factory's account on the live machine, with its refusal or
success:

- sudo refuses; the account is in neither `wheel` nor `kvm`; a Nix operation
  that needs trust is refused.
- With every key in the home, no login as `admin` on this machine, on
  `metal-1`, on `compute-1` or on a guest.
- The check key and the pool key give no shell, no command but their own and
  no root; another client's files are unreachable.
- The door key gives no shell; a verb off the list, a person's verb and a
  commit that is not main are each refused.
- A main that changed a signed path is refused without a device's
  signature and runs once one of the operator's devices has signed it; the
  journal names each request's label.
- The credentials' rotation is in weforge-infra's operations guide with its
  interval, the city opens its task when it falls due, and its first run is
  part 3's replacement.
- The controller's key and token are unreadable, and the App's key once it
  exists. The key that sat in the factory's home logs in nowhere, tried from
  a copy kept for the trial and then destroyed, and the old token is
  refused.
- A new session is offered no connector.
- The tailnet client refuses the account every change of its settings, and
  a file placed in the outbox arrives on the device named.
- The stored GitHub login and the fine-grained token are gone.
- This machine's node is a delegate of none of the operator's personal
  projects.
- The journals of the units that handle a secret hold no token, key or
  code.
- The operator's devices' configuration turns agent and display forwarding
  off for this machine.
- A deploy through the door succeeds, and a restart deploy through the door
  succeeds.
- The machine's key is refused on both of the operator's devices.
- The machine answers as `weforge` on the tailnet, as a tagged guest, and
  its node announces that alias under its unchanged DID.
- weforge-infra's delegates are this machine's node, Mani's and Oreb's.

The record carries the statements beside the claim, word for word.

## Failures

- A refused request exits with weforge-infra's refusal form, saying what was
  refused and what to do.
- The door busy: the request waits a bounded time, then is refused.
- Canonical main unreadable, or not the commit named: refused, and nothing
  runs.
- A signed path changed without a device's signature: refused, naming the
  paths; the task waits while the Mayor carries the signature to the
  operator.
- A deploy that fails rolls back as today. A restart deploy that fails rolls
  back at the window's end.
- The door itself broken: recovery is a person's, from a workstation with
  its own operator key, as the recovery guide has it. Once the machine's key
  is off the operator's devices, no session can start it.

## Tests

- Unit tests on plain data for the door's reading of a request, its label,
  and its decision on the signed paths: a change to each path needs a
  signature, the signers are read at the last commit run, and an unsigned
  commit, or one signed by a key that is not a device's, is refused.
- A VM test of the guest with the door and a fixture key: listed verbs
  accepted, everything else refused; the commit each run used kept in the
  controller's storage; a signed path changed without a signature refused,
  then run once signed; the caller's label in the journal and in no
  command.
- The deploy guard's tests gain the case of a target that no longer
  declares the guest it runs in.
- A check that every named act's declaration is one of the three forms.
- The restart deploy's VM test at both ends: confirmed after the restart,
  and rolled back when the guest comes back unhealthy.
- The rename's VM test: a host with a guest, renamed forward, and moved back
  by a rollback, with its state kept each way.
- The file-sharing units: a file in the outbox is read as the factory's
  account, and a link there to another account's file is not followed.
- This repository's VM check, inverted and widened.
- weforge-infra's policy checks for the three accounts' keys, and for a
  named act that runs a person's verb.
- The check that the minter's and the door's journals hold no secret.

## Left to the plan and the builder

To prove before the build relies on it:

- That a whole check run passes through an untrusted connection to
  `metal-1`'s Nix daemon.
- That the sessions' ordinary commands work as an untrusted Nix user.
- That the managed setting hides the account's connectors from a new
  session, and what a process holding the login's credential can still
  reach.
- That a pool run can reach the seed's public address.
- That a tagged guest can still send and receive by Tailscale's file
  sharing, and that the tailnet's policy admits the operator's devices to
  the tagged guest's seat and node.
- That the dataset's move keeps the guest's state forward and back, and
  that the guest's changed network card address breaks nothing, by the VM
  test.
- That the restart deploy confirms and rolls back as designed, with the
  deploying side cut off in the middle of the switch, by its VM test; and
  the
  measured restart from which its window is set.
- Which other routine acts sessions make as `admin` today, from the
  operations guide and a month of deploying tasks.

The plan's: the signature's form, and the rotation's interval.

The builder's own: the names of the controller's account, the check
account, the door's program and its unit; the read's bounds; the label's
pattern; the settle period's length; how the
door waits on its lock; whether the health checks are renamed in place or
made anew; and the wording of every refusal.

## For the operator

Their own acts, gathered:

- Confirm the list of personal projects before any is removed.
- Log the personal vault out on this machine and delete its state.
- Apply the dotfiles on their devices when they change: the aliases, the
  node's address and the refresh timer; and set the hubs' addresses there.
- At the rename, tag the tailnet device as a WeForge guest in the tailnet's
  console, see that the policy admits their devices to its seat and its
  node, and set its name if it does not follow the declaration.
- Remove the obsolete health checks.
- Type no credential into a session on this machine's account, and forward
  no agent to it.
- Register the App after part 4, unless they choose otherwise.
- At part 3, make the new machine token for the secrets manager, place it
  in the controller's account and revoke the old one; and decide, from the
  plan's list, which secrets in weforge-infra's history are re-issued.
- With the tag, add the temporary grant from this guest to the two
  workstations' SSH, with its policy test; remove it at part 6.
- Remove this machine's key from their devices' authorized keys at once
  (part 6).
- Run by hand what a step needs on their devices, from the command a
  session hands them.
- Sign, from one of their devices, the first commit the door runs and each
  main of weforge-infra that changes a signed path, before the door runs it.
- On each run of the credentials' rotation, make the new token and, where
  the App exists, its new key, and place them as at their first making.
- Place the file of their devices' signing keys in the controller's account,
  as `admin` becoming it, before the door's first run, and change it when a
  device changes; read each signed path's change in their own checkout on a
  device before signing it.

## Findings this change files

- The account's name, for the change that builds the box's definition
  (decision 10).
- The statement for users about the agents' login, which the pack's README
  gains here, is also owed to the release's site and install, in the
  install's change.

## The outside review

A session that did not make the design read it against its sources on
2026-11-18 and reported seventeen problems. The design takes them as
follows.

Taken into the design:

- The first statement beside the claim said a change is merged, reviewed
  and then deployed. It now says what is mechanical and what is practice:
  the node's push is main, any verb of the door runs main, and main reaches
  the operator's devices.
- The tailnet client's operator grant could have reached root through the
  client's own SSH server or another tailnet. The account now controls
  nothing of the client, and two units carry files.
- A move of the guest's dataset by hand would have left an empty guest
  running on a rollback, and no session could have watched it. The
  configuration now makes the move in both directions.
- The door would have read main through a mechanism meant for public
  repositories. It now fetches from the factory's account as from any
  source it does not trust.
- The unit that confirms a restart deploy could not have run the health
  conditions. It reads the health check's result.
- The deploy tool's activation was said to survive a dropped connection as
  built. That is now a thing the VM test settles, with a fallback.
- Two verbs took a path and a host from the caller. The door supplies both.
- Two more routine acts in guests are named, and the plan looks for others.
- The node's delegation of the operator's personal projects goes with the
  projects.
- The fine-grained GitHub token, archives that hold the controller's key at
  its old path, root's jobs over the account's paths, the guest's changed
  network card address, the workstations' own Nix trust, an existing alias
  of the new name, a module output kept through the rename, and commands
  that ask a door not yet deployed are each answered where they belong.

Two findings were the operator's to answer. What the operator's tailnet
identity reaches is answered by decision 13: the guest is tagged. Who may
move main is answered by decision 16: a device's signature for the paths that
decide who holds `admin`, who decrypts and what the door does, and the rest
stated beside the claim.

A second outside review, which the operator obtained on 2026-11-18 and the
liaison checked point by point, read the design after the first was taken
in. The design takes thirteen of its points, and two in a narrower form.

- The door's fetch of main is by SSH into the factory's account for one
  forced command, with the controller's git refusing local paths and
  checking what it receives.
- A reconciled secret comes back as a patch on the door's output, so the
  factory's account needs no way into the door's clone.
- The outbox and the inbox are held to a declared list of devices, plain
  names, no followed link, and staging the account cannot write.
- A sixth statement stands beside the claim: what a person brings into the
  account, the workers hold. Forwarding is turned off explicitly.
- The check of the journals covers every unit that handles a secret.
- A restart deploy is confirmed only on a health check of the current boot,
  run afresh, holding over a settle period.
- The rename's move back is the exact inverse of its move forward, and the
  VM test checks each step.
- The tailnet is checked for the new name before the window.
- The door's reads do not wait on a deploy's lock, and its clone is made
  clean before every verb.
- The checks' fallback is taken only after the daemon's setting is tried,
  and then with the store's headroom stated.
- The cleaning comes before the proof run, which had been ordered against
  its own completion list.
- The credentials' move was ordered before sshd and the city's supervisor;
  the third review's first finding then replaced the move itself.

Taken in a narrower form: the release's files stay on the door's input, with
the stream's framing defined, because a staging directory would bring back
the swap the outbox rules close; and the old copies of the credentials are
removed, not overwritten, because overwriting erases nothing on this
machine's storage, with what still holds them said plainly.

A third outside review, with checks on the live machine, read the design
after the second. It confirmed what the design says of today, and reported
nine problems, all taken.

- Moving the controller's key and token would have left every earlier copy
  working. They are replaced, by the operator's decision.
- A tagged guest starts no connection under weforge-infra's rule, which
  would have cut the route parts 2 and 3 are deployed by. The policy carries
  one temporary grant until the key comes off, and the proof tells the
  key's refusal from the network's.
- Dropping a guest from the declaration does not stop it. The forward move
  stops the earlier name's runner itself, and the deploy guard refuses a
  target that no longer declares the guest it runs in.
- Root would have acted on paths inside directories the factory's account
  controls. The file-sharing units are split so that root touches only its
  own staging, and no root step moves or removes by such a path.
- The door's journal held a commit's name with nothing behind it. The door
  keeps each commit it ran.
- The check on named acts was a list of things refused, which a destructive
  command could pass. Named acts are now of three forms, and the sentence
  that claimed more than review is gone.
- The journal's check could not see the secrets it looked for. It runs as
  root, on their exact values.
- The unit that confirms a restart deploy needs root to start and read the
  health check, and the design says so.
- This machine's own Nix daemon reaches `metal-1` as a trusted user with a
  key root holds. The second statement beside the claim names the path, and
  the plan narrows it if builds allow.

## Inputs

- The liaison's handover of 2026-11-18, and the operator's decisions of that
  day as the liaison recorded them.
- weforge-commons' ADR 0015 and ADR 0019, and ADR 0033 as proposed on its
  branch `factory-identity`.
- weforge-method's `github-adapter` design as revised on its branch
  `factory-identity`, for the minter.
- weforge-infra's private-cloud design of 2026-10-14, for the naming rule of
  2026-10-17 and the principle of 2026-10-15, and its current operations,
  recovery and bootstrap documents and guest definitions.
- This repository's design of 2026-10-28, which took the guest as the
  isolation boundary; this design replaces that choice for this machine.
- A read-only survey of the machine on 2026-11-18: its accounts, groups,
  keys, timers, ten days of its sudo log, and the deploy tool's own options.
