# pentaxis93-nix-config

This public repository declares the NixOS environment of the operator's
machines: the `pentaxis93` account, its terminal tools and Home Manager
configuration, a Radicle node, a persistent tmux seat, and rootless Podman.
Its first host, `weforge`, is a development guest on `metal-1` that also holds
WeForge's planning store and runs Gas City; weforge-infra imports the host
module and supplies the infrastructure around it.

## Source

This repository's source is on Radicle, at `rad:z4CJuBukmtGdmNLCdVSGj5dRAWn5s`;
read it at
<https://weforge.build/nodes/seed.weforge.build/rad:z4CJuBukmtGdmNLCdVSGj5dRAWn5s>,
or clone it without credentials from
<https://seed.weforge.build/z4CJuBukmtGdmNLCdVSGj5dRAWn5s.git>. Any copy of it
on GitHub is a read-only mirror of its main branch and tags. GitHub is not the
forge this repository is developed with: it takes no issues or pull requests.
Propose a change, or report a problem, with a patch or an issue on Radicle.

## Repository layout

`hosts/<name>` holds a machine's own facts and its imports. `modules/common.nix`
is what every host gets; everything else is a module a host imports by name.
`weforge` imports `common`, `server`, `builder`, `beads`, `gascity`, `library`,
`gold-reference`, `weforge-method`, `device-tasks`, `phone-file`, and
`song-release` itself.

| Path | Responsibility |
| --- | --- |
| `hosts/weforge/default.nix` | The host's imports, host name, state version, workspace locations, Gas City's directory layout, and the devices' tasks |
| `modules/common.nix` | The account, SSH access, locale, Nix settings, and imports of the shared environment |
| `modules/terminal.nix` | Terminal packages, pinned agent harnesses (Claude Code, Codex, Antigravity CLI), their managed settings, Antigravity's remote-control daemon, and the agy wrapper, which keeps the sign-in in its token file alone and gives the crafting circle's starts (`--project sigil-workings`, and the daemon's) Gemini 4 Neon at High without touching the saved default |
| `modules/home.nix`, `modules/home/` | Home Manager configuration, tool settings, and writable Codex settings |
| `modules/workspace.nix`, `modules/workspace/` | Method workspace configuration and Claude Code worktree hooks |
| `modules/radicle.nix`, `modules/tmux.nix`, `modules/podman.nix` | The account's node, tmux service, and container environment |
| `modules/local-paths.nix`, `modules/local-paths.sh` | Directories held on the local filesystem and bound over their own paths |
| `modules/phone-file.nix`, `modules/phone-file/` | Files to and from the operator's phone, by a service of root's |
| `modules/server.nix` | Headless defaults |
| `modules/builder.nix` | Nix daemon settings and remote build delegation |
| `modules/beads.nix` | The planning store's tools, the city's hub, and the rigs' hubs directory |
| `modules/gascity.nix` | Gas City: the `gc` it is given, its runtime tools, and the supervisor's user unit |
| `modules/weforge-method.nix` | The WeForge pack's programs and the host's `gc`, installed from the `weforge-method` input |
| `hosts/weforge/device-keys/` | The public halves of the devices' task keys |
| `modules/song-release.nix`, `modules/song-release/` | The job that uploads each live song of the Escape Wheel once: its package, built from the `escapewheel-org` input, its command, and the account's ten-minute timer, which runs only where its settings exist |
| `modules/device-tasks.nix` | The devices' recurring tasks: each task's account, its key's line, and its exchange directory |
| `modules/device-tasks/sealing/` | The sealing's program, the one program Oreb's sealing key runs |
| `modules/library.nix`, `modules/library/` | The operator's reference library: the archive and its read-only mount at `/library/originals`, its reading tools, and the hourly copy of its catalogue |
| `modules/gold-reference.nix`, `modules/gold-reference/` | The operator's second reference collection: the archive and its read-only mounts under `/gold-reference`, the PDF tools, the import, and the hourly readers' copy |
| `checks/`, `tests/` | Fixture configuration, VM test, focused tests, and the check runner |

`common` imports `terminal`, `home`, `workspace`, `radicle`, `tmux`,
`podman`, and `local-paths`, so hosts receive those together.

`radicle` runs the packaged `radicle-node` with the patches in
`modules/radicle/`. Without `stale-session-link.patch` a node can list a lost
peer as connected and fetch nothing more until it restarts. The other makes one
of the package's own tests wait for its peer, a race that fails the build on a
loaded builder. Each patch's head says when to drop it. A consumer that wants
the patched build takes `pentaxis93.radicle.package`, since its own
`pkgs.radicle-node` is the unpatched release.

`beads` installs the planning store's tools from the `weforge-method` input.
The host, Gas City's supervisor, and the song release job all use the same
`bd` 1.3.2 and Dolt 2.6.2. The pack builds `bd` with two upstream fixes that
reduce schema queries when a store opens. The store format stays compatible
with the other machines that sync it, as weforge-commons ADR 0012 requires.
`bd version` identifies the patches in the build field.

Gas City selects a store for each session and order. The city and each rig
have separate scopes, each with a Dolt server managed by `bd` under that
scope's `.beads/dolt`. The module prepares the city's bare Git hub and
`~/.local/share/weforge/beads/hubs` for the rigs' hubs. The pack's bridge
order syncs each scope to its hub and publishes the city's scope on Radicle.

The store was bootstrapped by hand, once, at the cutover. The city's hub is
`git+ssh://pentaxis93@weforge.tailee4ebe.ts.net/var/home/pentaxis93/.local/share/weforge/beads/hub.git`.
Every machine reads the hub's address from its scope's `sync.remote`, and
`weforge`, which syncs through the same address, needs its own key authorized
for the account. Dolt commits under the identity in
`~/.dolt/config_global.json`, which the cutover sets with
`dolt config --global --add user.name` and `user.email`.
The
[design](docs/superpowers/specs/2026-10-28-pentaxis93-nix-config-design.md)
explains the architecture and its decisions.

`gascity` prepares `weforge` for Gas City, which runs agent sessions for
WeForge's city during weforge-commons' `gascity-pilot` change. It installs the
`gc` that `pentaxis93.gascity.package` names, and `weforge-method` sets that
to the WeForge pack's carried build, `gc-unwrapped` from the `weforge-method`
input. The pack builds Gas City with the upstream fixes no release carries yet
and records each in its ledger, so the machine runs that one build rather
than a second copy of its patches, which would drift from the first; `gc
version` reports that build's version. `gascity`
declares the tools gc requires beside it: tmux, jq, git, `flock`, `pgrep`,
and `lsof`. gc's machine-wide supervisor runs as the account's user unit
`gascity`, whose log is in `journalctl --user -u gascity`. The unit is not named
`gascity-supervisor`, because gc treats a unit of that name as one it
installed and would stop it destructively in `gc supervisor uninstall`. `GC_SUPERVISOR_SYSTEMD_UNIT` and
`GC_SUPERVISOR_SYSTEMD_SCOPE` hand its lifecycle to that unit, so `gc start`
and `gc supervisor start` drive it and `gc supervisor install` writes no unit
of its own. The city's agents run as tmux sessions under the supervisor, and
the unit is set up to keep them through its own lifecycle:

- A deploy that changes the unit neither restarts nor stops it. A new `gc`
  takes effect at the unit's next restart, which keeps the sessions as the
  next point describes.
- A stop or restart signals only the supervisor's own process, and
  `GC_SUPERVISOR_PRESERVE_SESSIONS_ON_SIGNAL=1` tells gc not to drain the
  sessions itself. The tmux sessions outlive the stop, and the supervisor
  adopts them again when it starts.
- An agent killed for memory leaves the supervisor running. A second
  supervisor that cannot take gc's API port exits with code 3 and is not
  restarted.

The supervisor starts through a login zsh, like the tmux seat, so that its
sessions find `~/.local/bin` and the harnesses. No planning store's `BEADS_*`
variable reaches it or its sessions: gc names each session's store itself.

gc reports usage to an address compiled into it unless told not to, and the
operator decided on 2026-11-22 that this machine reports none, so
`DO_NOT_TRACK=1` and `GC_DISABLE_USAGE_METRICS=1` are in the unit's
environment and the machine's.

The unit also reads `~/.config/gascity/lane.env` when it exists. That file
turns on Gas City's proxied-native lane, in which gc answers its reads of a
store natively instead of starting a `bd` process for each, by holding
`GC_BEADS_PROXIED_NATIVE=1`; it is absent or empty while the lane is off. Only
the WeForge pack's main-line build of gc carries the lane; the release build,
1.5.1, does not read the variable, so the file changes nothing while the
machine runs it. Nix does not write the file, so a deploy leaves the lane as
it is: on the main-line build the lane changes by editing the file and restarting the
unit, with no rebuild.

The host's module lays out the pilot's directories: cities under `~/cities`,
checkouts flat under `~/src`, and the city's `.gc/worktrees`, gc's fixed
worktree path, as a link to `/var/mnt/worktrees/cities/pentaxis93`, which
keeps the city's worktrees on the bounded worktrees dataset. The city is the
operator's, named `pentaxis93` for them, as weforge-commons ADR 0039
records. gc creates the city itself in `~/cities/pentaxis93` when the
operator runs `gc init` there. No rule names the city's earlier path,
`~/cities/weforge`, since a rule would make it again at every boot after the
city has moved; on a machine whose city is still there, the rules make a
skeleton at the new path.

## The library

The operator's reference library is read by its skill, which the
operator's own pack carries. The skill reads the catalogue at
`~/.local/share/library/CATALOGUE.md` and searches the originals at
`/library/originals`. `library-catalogue.timer`, a unit of the account,
keeps that copy at the library's `main` each hour, reading from this
node's own storage. It runs only where the storage holds the library, and
it fails where the storage holds it with no `main`. To refresh the copy at
once and see where it stands, run
`systemctl --user start library-catalogue.service` and
`journalctl --user -u library-catalogue -n 3`, which shows
`library-catalogue: at <commit>`. The library is a private repository with
no allow-list, so this node must stay one of its delegates.

The books are in `/var/lib/library/originals`, root's and readable by the
group `library`, which the account is in. They are mounted read-only at
`/library/originals`, where not even root writes without remounting it.
Until factory-machine's lockdown, the account still reaches root, by its
passwordless sudo and as a trusted Nix user, so a session could change the
books through `/var/lib`. Once the lockdown removes both, no session can.
The books are outside the home's backup and never in the Nix store: the
workstations' replicas are their recovery.

Only `admin` adds a book, from one of the operator's devices, with
passwordless sudo on this machine (the procedure has no terminal to ask for
a password, so `sudo -n` fails at once without it). The book goes over that
login into the archive's private staging under a fixed name, is checked
there against the SHA-256 on its card in the catalogue, and is then linked
into the archive under its own name, which travels on standard input and
so stays out of sudo's log. Set the three values and run it as a whole; the
parentheses keep a failure from closing your shell:

```sh
(
  set -euo pipefail
  host=HOST book=path/to/BOOK.epub sum=SHA256
  name=$(basename -- "$book")
  [[ $name =~ ^[A-Za-z0-9_,+][A-Za-z0-9._,+-]*\.epub$ ]] || { echo "rename the book first: $name" >&2; exit 1; }
  [[ $sum =~ ^[0-9a-f]{64}$ ]] || { echo "not a SHA-256: $sum" >&2; exit 1; }
  stage=$(ssh -n "admin@$host" 'sudo -n mktemp -d /var/lib/library/.staging/add.XXXXXX')
  echo "staging in $stage"
  ssh "admin@$host" "sudo -n tee '$stage/incoming' >/dev/null" < "$book"
  printf '%s\n' "$name" | ssh "admin@$host" "set -e
    echo '$sum  $stage/incoming' | sudo -n sha256sum -c --quiet -
    sudo -n chown root:library '$stage/incoming'
    sudo -n chmod 0440 '$stage/incoming'
    sudo -n sh -c 'read -r name; ln -- \"\$1\" \"/var/lib/library/originals/\$name\"' _ '$stage/incoming'
    sudo -n rm -rf -- '$stage'"
)
```

`ln` refuses an existing name, so a book is never replaced. The book's
name is its file's own, without a directory, and the rule keeps it safe to
quote, so it lands only in the archive. If a step fails, the book stays in the
staging directory the procedure printed, which only root can read; remove
that directory and start again. Never make a book writable to fix an
import.

## The reference

The reference is the operator's second reference collection, kept as the
library is: a private Radicle repository, `pentaxis93-gold-reference`
(`rad:z4CFipUnJ4Rro8efS5ypuJMK9Xwrx`), holds what is written about the
files, and an archive on this machine holds the files and the text drawn
from them. Its readers search the text at `/gold-reference/text` and open
the originals at `/gold-reference/originals`.

The archive is `/var/lib/gold-reference`, root's and readable by the group
`gold-reference`, which the account is in. Its `originals` and `text` are
root's, each file mode 0440, and are mounted read-only at
`/gold-reference/originals` and `/gold-reference/text`, where not even root
writes without remounting them. Root's staging, `.staging`, is beside them.
The account has two directories of its own there, mode 0700, reached
through the group's traverse of the archive's root: `incoming`, where text
it has drawn waits for the import, and `scratch`, where a session makes its
working copies, emptied at every boot. `pdftotext`, `pdfinfo`, `pdftoppm`,
and `tesseract`, with its English data, are on the system's path. As with
the library, until factory-machine's lockdown the account still reaches
root, so only the rule that no session writes the archive keeps a session
from changing it through `/var/lib`.

`gold-reference-catalogue.timer`, a unit of the account, keeps the readers'
copy at `~/.local/share/gold-reference` at the repository's `main` each
hour, reading from this node's own storage. It runs only where the storage
holds the repository, and fails where the storage holds it with no `main`.
To refresh the copy at once and see where it stands, run
`systemctl --user start gold-reference-catalogue.service` and
`journalctl --user -u gold-reference-catalogue -n 3`, which shows
`gold-reference-catalogue: at <commit>`. The repository is private with no
allow-list, so this node must stay one of its delegates.

### The import

Files enter the archive only by `gold-reference-import`, which root runs.
After the inventory that names an arrival's files is reviewed and merged into
the repository's `main`, the city runs it once, on this machine, without
root:

```sh
gold-reference-import-ask
```

The command opens a socket that only the account may, and a service of
root's runs the import. The service reads nothing from the caller; the
command prints what the import printed and exits as it did.

Who runs it is the city's, by the operator's answer of 2 December 2026. The
guards are the program's own: it takes only files whose digests are on the
reviewed `main`, and it replaces nothing. From one of the operator's devices
the command is `ssh admin@weforge sudo -n gold-reference-import`.

It takes no arguments. It reads `inventory.json` from `main` in this node's
storage and takes every file the inventory marks as kept: the original from
the download directory the inventory names (a leading `~` there is the
account's home), and, where the inventory records a digest for the file's
drawn text, that text from `incoming`. The inventory is checked whole before
anything is taken: a kept file's path must stay inside the download, its
name must follow the inventory's name rule, and its digests must be
SHA-256s. Each file is then copied into the staging, checked against the
inventory's SHA-256, made root's and the group's with mode 0440, and linked
into the archive under its own name, the text as `<name without .pdf>.txt`.
A link never replaces a name, so nothing in the archive is ever
overwritten. An original is read no further than one byte past the size
the inventory gives it, and a text no further than 256 MiB, so a source
that never ends fails its digest rather than filling the disk. One import
runs at a time: each holds a lock on the staging, and first sweeps away
any copy an interrupted run left there. It prints these lines:

| Line | Meaning |
| --- | --- |
| `inventory: <commit>` | The commit of `main` whose inventory it read |
| `done: <name>` | The file was verified and is now in the archive |
| `unchanged: <name>` | The archive already holds the name with the inventory's digest |
| `failed: <name> unreadable` | The account could not read the file, or it is not there yet |
| `failed: <name> digest` | The bytes are not the ones the inventory names, or there are more of them; nothing was kept |
| `failed: <name> not staged`, `not sealed`, `not linked`, `unreadable in the archive` | One of root's own steps failed; nothing was linked |
| `refused: <name> present and different` | The archive holds the name with other bytes, and keeps them |
| `refused: <what>` | The inventory is out of its form; nothing was taken |
| `done: incoming emptied` | Every kept file is in, so the regular files in `incoming` were removed |
| `failed: incoming not emptied` | Every kept file is in, but `incoming` could not be emptied |
| `failed: another import is running` | Another run holds the staging; nothing was taken |
| `failed: staging unreadable`, `not locked`, `not swept` | The staging could not be prepared; nothing was taken |

It exits 0 when every file is done or unchanged, 1 on a failure, 3 on a
refusal (which outranks a failure), and 2 when it is not run as root or is
given an argument. It also exits 1, with its reason on standard error, when
it cannot read `main`'s inventory or find the account or the group.
`incoming` is emptied only once every kept file is in, and never by an
inventory that keeps nothing, so a run that fails leaves the drawn text
where it was. The import can be run again at any
time: what is in is reported as unchanged, and a failure is answered by
fixing its cause and running it once more. A `present and different`
refusal is never fixed by the import itself; see the end of this section.

Root opens no file of the account's by root's own rights. The inventory and
every file reach it through commands run as the account, so a link or a
name the account plants opens only what the account could read already;
root only parses the inventory and hashes the bytes. In `incoming` root
lists and removes names, which follows no link, and the account cannot
replace `incoming` itself. "Merged into `main`"
guards by process, not by the machine: the account writes its own storage,
so the merge is a review, not a lock.

The archive is outside the home's backup and never in the Nix store. A
rebuild of the machine loses it, and the answer is the download and the
import, in the order the repository's own plan gives: download the files
again and run the import, which puts the originals back and reports each
missing text as a failure; draw every kept file's text again into
`incoming`; then run the import once more. Replacing a file the archive
already holds, which the import refuses as present and different, is
root's, by hand: remove the old file from `/var/lib/gold-reference/text`
or `/var/lib/gold-reference/originals`, then run the import.

## Files to and from the phone

The account sends files to the operator's phone, and takes the files sent
from their devices, without root:

```sh
phone-file send <name> < file
phone-file take <directory>
```

`send` gives its standard input to the phone under `<name>`. It exits 0 only
if Taildrop's send did, and otherwise prints Taildrop's own message; a send
that takes more than two minutes is stopped. A name is refused if it is
empty or over 255 characters, starts with a dash, or holds a slash or a control
character.

`take` puts the files waiting in Tailscale's inbox into `<directory>` and
prints their names; with none waiting it prints nothing. A file already
there under the same name is kept, renamed to `<name>.~1~`. A file leaves
the inbox as the service takes it, so if the connection breaks during a take,
send the file again from the device, which still has it. A take that fails
part way still delivers what it took.

Both ask a service of root's over `/run/phone-file.sock`, which only the
account may open. The service sends to `pentaxis93.phone` and no other
device, and opens no path that the caller names.

## Device tasks

Two of the operator's recurring tasks need one of their devices. The
sealing copies a watch face's code off the watch beside Oreb, and the
second copy keeps every private Radicle repository on `weforge` held on
Mani as well. The machine holds no key that a device admits, so it never
connects to a device: the device runs the task and calls the machine, with a
key made for
that task alone. `modules/device-tasks.nix` declares what that call
reaches, for each task in `pentaxis93.deviceTasks`. A stolen or misused
task key opens only its task's words, from its device's address, in an
account that holds nothing.

### The line and the account

Each task has an account of its own, named for the task, and the host admits
the task's key for that account with one line:

```text
restrict,from="<a>,<b>",command="<program> /var/lib/device-tasks/<task>" ssh-ed25519 <key> <task>-device
```

`restrict` gives the key no terminal and no forwarding. `from=` admits it
only from the device's tailnet addresses, its IPv4 and IPv6 both, since the
device's call may use either. `command=` runs the task's one program
whatever the device asked for. The program reads the device's request from
`SSH_ORIGINAL_COMMAND`, accepts only its own exact words, and refuses
anything else with status 2 and a line naming its words, so no request
reaches a shell. The account is a system account with a group of its own
and no other, `/var/empty` for its home, outside `wheel` and outside Nix's
trusted users. It has a login shell only because sshd runs a forced command
through one.

Each task has these options:

| Option | Meaning |
| --- | --- |
| `key` | The device's public key file for the task: one line, `ssh-ed25519`, the key, and an optional comment, which the line replaces with `<task>-device`. The default, `null`, admits nobody |
| `from` | The device's tailnet addresses, IPv4 or IPv6; empty by default, and a task with a key and no address fails the evaluation |
| `program` | Absolute path of the task's one program, given the exchange directory as its one argument |
| `exchange` | Read-only: `/var/lib/device-tasks/<task>` |

`weforge` declares two tasks, `sealing` and `second-copy`. The sealing's
program is this repository's; the second copy's is weforge-infra's, beside
the second-node service that reads and writes the same files, which
weforge-infra documents.

### The exchange directory

A task's account and the host's side trade files through the task's
exchange directory, which has one folder for each direction. The host's side
is the
account `pentaxis93`: its sessions and the second-node service. It is a
member of each task's group, which is how it reads and clears `in`; the
task's account is in no group but its own and writes nowhere but `in`.

| Path | Owner, group, mode | Who writes | Who reads |
| --- | --- | --- | --- |
| `/var/lib/device-tasks` | `root`, `root`, 0755 | nobody | all |
| `<task>` | `pentaxis93`, `<task>`, 0750 | nobody | both |
| `<task>/out` | `pentaxis93`, `<task>`, 2750 | the host's side | the task's account |
| `<task>/in` | `<task>`, `<task>`, 2770 | the task's account | the host's side, which also clears it |

Both folders pass their group on to what is made in them, so a file
the host's side writes in `out` belongs to the task's group. Each side writes
its files with mode 0640, so the other side can read them whatever the
writer's umask. The directories are in `/var/lib`, which persists across
the host's restarts and is not backed up, since what passes through them is
in transit.

### The sealing

The operator seals a face by putting it on the watch, turning Wireless
debugging on, and running `seal` on Oreb. `seal` asks `weforge` for the due
face's name with the word `due`, copies the face off the watch under that
name, sends the archive with the word `send`, and checks that the SHA-256
the machine prints is its own. A session on it names the due face before
the sealing and takes the archive after it. escapewheel.org's routine for a
new entry says when; this section says how.

Two files pass through `/var/lib/device-tasks/sealing`:

- `out/due` is one line, the due face's name ending in a newline. It is
  absent when no face is due.
- `in/sealing-<stamp>-<hash>.tar` is one sealing's archive, with `<stamp>`
  the UTC time it arrived as `YYYYMMDDTHHMMSSZ` and `<hash>` the first 12
  hex digits of its SHA-256. It holds one folder, `sitting-` and the time
  of the copy on Oreb in the same form, since escapewheel.org's kit keeps
  the older word for the act.

A face's name is valid when it has 1 to 64 characters, each a Unicode
letter or digit, a space, or one of `& ' - . , ! ? ( ) : +`; at least one
of them is an ASCII letter or digit, from which the kit makes the face's
file name; and it does not start with `-` or a space, end with a space, or
contain `..`. So "Salt & Void" and "Étoile No. 5" are valid, and `-rf`,
`a/b`, `!!!`, and a name of two lines are not. `due` prints no name out of
this form, and `seal` uses none.

The three steps below run in one shell, which keeps `d` and `a` from one
to the next. To name the due face, write the name by a quoted
here-document, since a name may hold an apostrophe, and rename it into
place so that `due` never reads half a file. The same lines replace a name
already due. The mode is set because the sealing's account reads the file
through its group:

```sh
d=/var/lib/device-tasks/sealing
cat > "$d/out/due.next" <<'NAME'
Salt & Void
NAME
chmod 640 "$d/out/due.next" && mv "$d/out/due.next" "$d/out/due"
```

To take an archive, copy it out and unpack the copy, which leaves its
`sitting-` folder in the new directory `$s`. With more than one waiting,
this takes the newest; say so to the liaison, since the older ones stay in
`in` and count towards the eight. When none waits, `a` is empty and no
sealing has arrived:

```sh
s=$(mktemp -d)
a=$(ls -t "$d"/in/sealing-*.tar | head -n 1)
cp "$a" "$s/" && (cd "$s" && tar -xf "${a##*/}")
```

escapewheel.org's routine says what of `$s` is kept. Once the face is
kept, clear both files. The archive belongs to the sealing's account and is
not writable by the host's side, so `rm` would ask before removing it when
run at a terminal; `-f` removes it without asking:

```sh
rm -f "$d/out/due" "$a"
```

A file whose name starts with `.taking-` is a send still arriving, or one
that was cut off. It is the program's: leave it, since the next send
removes one that is over an hour old.

`due` and `send` answer by status:

| Word | Status | Meaning |
| --- | --- | --- |
| `due` | 0 | Prints the name and a newline |
| `due` | 3 | No face is due; prints nothing |
| `due` | 4 | `out/due` is out of form or unreadable |
| `send` | 0 | Prints `sha256 <64 hex digits>` and a newline |
| `send` | 5 | Eight archives already wait; nothing is taken |
| `send` | 6 | The input is over 64 MiB; nothing is taken |
| `send` | 7 | The input is not one sealing's archive; nothing is taken |
| any other | 2 | Prints on stderr the words it knows |

`send` takes an archive only if it holds nothing but regular files and
directories, all under one relative `sitting-YYYYMMDDTHHMMSSZ` folder: no
link, no device file, no absolute path, and no `..`, since a session unpacks
it. It never replaces a file, and a refusal leaves nothing behind. Status 1
means the program could not read or write a file it needed.

### Admitting a device's key

A device makes its task key when the operator applies the dotfiles there,
and the operator brings its public half to `weforge` as
`~/device-keys/<comment>.pub`. The sealing's key is Oreb's, with the comment
`oreb-sealing`, and the second copy's is Mani's, `mani-second-copy`. A
session admits it so:

1. Check that the file is one line of three fields: `ssh-ed25519`, the key,
   and the expected comment. Refuse anything else.
2. Commit it as `hosts/weforge/device-keys/<comment>.pub` and set the task's
   `key` to that file in `hosts/weforge/default.nix`.
3. The consumer supplies the task's `from` in weforge-infra. A session
   reads the device's addresses there with `tailscale ip -4 <device>` and
   `tailscale ip -6 <device>`.

The key is admitted once weforge-infra deploys the merge, a deploy that
restarts `weforge` and is the operator's to run. Then prove it with the real
key, since the VM test uses one of its own:

1. On the device, the operator runs the task's own `ssh` command with `sh` as
   its words. It is refused: it prints the words the task takes and ends with
   status 2.
2. A session on `weforge` runs `ssh -v -o BatchMode=yes -o ConnectTimeout=10
   pentaxis93@<device> true`. It offers the server's own key and ends with
   `Permission denied (publickey)`. A timeout proves only that the device was
   not reached. If it logs in, do nothing more on the device and tell the
   operator at once.
3. A real delivery made after the deploy arrives. For the sealing, the archive
   of that `seal` lies in `/var/lib/device-tasks/sealing/in`, its SHA-256 begins
   with the 12 digits in its name, and it holds one `sitting-` folder. For the
   second copy, `/var/lib/device-tasks/second-copy/in/held` is newer than the
   deploy, and the next run of `weforge-second-node.service` finds the device
   online and succeeds.

## Consumption by weforge-infra

Add this flake as an input using the public seed, with its `nixpkgs` following
the consumer's input:

```nix
inputs.pentaxis93-nix-config = {
  url = "git+https://seed.weforge.build/z4CJuBukmtGdmNLCdVSGj5dRAWn5s.git";
  inputs.nixpkgs.follows = "nixpkgs";
};
```

The flake pins `nixpkgs` to `nixos-26.11` and Home Manager to
`release-26.11`, with Home Manager following `nixpkgs`. The `llm-agents`
input keeps its own unstable pin so its harness packages use the revision
tested upstream. Codex alone comes from `llm-agents-codex`, a later revision
of the same flake, with the release named in `modules/terminal/codex.json`,
so that it can move ahead of the other harnesses. Claude Code and Antigravity
CLI take llm-agents' recipe with the release named in
`modules/terminal/claude-code.json` and `modules/terminal/antigravity-cli.json`,
for the same reason.

weforge-infra imports the host's module into its guest configuration, as
`inputs.pentaxis93-nix-config.nixosModules.babbie`, the output under the
machine's earlier name. It is `nixosModules.weforge` with `pentaxis93.name`
set to `babbie`, so the host name, the Radicle node's alias, and the login
aliases keep the earlier name until weforge-infra takes the new module. Both
`nixosModules.weforge` and `nixosModules.common` are `lib.modules.importApply`
values carrying this flake's Home Manager and `llm-agents` inputs. The
consumer imports the host's module once; it does not need to supply those
inputs through module arguments or import `common`, `server`, or `builder`
separately.

The consumer's `nixpkgs` must be NixOS 26.11: the modules use options that
26.05 lacks, and playwright-cli builds only against 26.11's Playwright.

The modules use the importing system's `pkgs`. They set no
`nixpkgs.pkgs`, `nixpkgs.config`, `nixpkgs.overlays`, or `microvm.*` options
and import no sops-nix or microvm.nix modules. The consumer must permit
the insecure package `radicle-node-1.10.3` and the unfree package `bws` in
its own `nixpkgs.config`; [checks/fixture.nix](checks/fixture.nix) shows
both permissions for this flake's checks.

The consumer admits the node's listen port through its firewall wherever
it exposes the node.

The consumer supplies the following options, which have no defaults:

| Option | Meaning |
| --- | --- |
| `pentaxis93.phone` | The operator's phone, by the name or address Tailscale knows it by |
| `pentaxis93.local` | Mount point of a local, non-virtiofs filesystem for writable upper layers, including container storage and Nix build directories |
| `pentaxis93.radicle.listen` | Addresses on which the account's Radicle node listens |
| `pentaxis93.radicle.externalAddresses` | Addresses the node advertises to peers |
| `pentaxis93.builder.enable` | Whether the guest delegates builds to the remote builder |
| `pentaxis93.builder.hostName` | SSH host name of the remote builder |
| `pentaxis93.builder.sshUser` | SSH user for the remote builder |
| `pentaxis93.builder.publicHostKey` | Base64 encoding of the builder's complete SSH public host key line |
| `pentaxis93.builder.keyFile` | Root-readable SSH private key path outside the Nix store |

For the devices' tasks the consumer supplies two more: each task's
`pentaxis93.deviceTasks.<task>.from`, the device's tailnet addresses, and
`pentaxis93.deviceTasks.second-copy.program`, the absolute path of
weforge-infra's second-copy program. The second copy's program has no
default, so the host's configuration does not evaluate without it; a task
with a key and no addresses fails the evaluation too ([Device
tasks](#device-tasks)).

The consumer may also set `pentaxis93.localPaths`, absolute directories held
on `pentaxis93.local` instead of the filesystem they appear in; it defaults
to none. `pentaxis93-local-paths.service` copies each, whole, to
`<local>/paths/<path>` at the first boot that declares it. Only then does it
move the original aside to `<path>.held-locally`, on the path's own
filesystem, and leave at the path an empty directory that only root may
enter. Every boot then binds the copy over the path, before the operator's
user manager starts, which requires each mount.

The held original is the record of the move. A moved path whose local copy
is missing fails rather than being copied anew from the original, and a
configuration without the mount finds the path unusable, so nothing runs on
a stale copy. A failed copy, or a failed mount of a moved path, keeps the
user manager down. A path is never copied while its owner, if not root, runs
any process. A path that does not exist is left alone and its mount
skipped, so it stays where it appears until a boot finds it; a symbolic link
is refused. The held original keeps the path's contents as they were at the
move; empty it once the move is proved, but keep the directory, since a
moved path without it fails rather than being taken for a fresh one.

A path that nests with another is refused too, in either direction: one
beneath a held path, one above a held path, two declared paths where one
holds the other, or one path declared twice. A copy first removes its local
target, so a path beneath a held one would erase part of that one's copy,
and a path above one would erase all of it. A held path is known by its held
original or, where that is gone, by the empty directory its move left. Paths
are compared as spelled, so a path that resolves elsewhere, through a link or
with `.` or `..`, is refused; declare it as it resolves. A path whose
surroundings cannot be read is refused rather than taken to nest with
nothing.

A held directory moved by its owner's rename of a directory above it keeps
its mount, which the kernel moves with it, and its held original moves
beside it, so it stays in use under the new name until the next boot.
systemd takes the moved mount up as the later path's, and the user manager,
which requires the mounts, runs on, as the VM check proves. That boot must
find its copy where the new path says, since a held directory is never
copied anew. `pentaxis93.localPathsEarlier` therefore pairs a path of
`pentaxis93.localPaths` with an earlier path of the same directory; it
defaults to none. Both paths get a mount, each skipped where its own held
original is absent, and at each boot the service first renames the copy to
the path that exists, in either direction, one pair at a time before any
copy starts, and removes the local directories it emptied. A directory found
at both paths is held at neither, and the service fails naming both, since
which of the two is the record cannot be told; so is one with a copy under
each name, for the same reason. Each path's mount also needs its copy, so
that before that boot neither can be started anew, by a restarted user
manager or a unit that needs the path, on a source that is not there. The
pair is removed only once a boot has moved the copy to the later path on
every machine that held the earlier one.

A directory that is not known when the configuration is made, such as the
store of a rig that a city adds later, is held by
`pentaxis93.localPathsFound`, absolute path patterns with `*` in at least one
component but the first, matched at every boot; it defaults to none. A
pattern may not lie beneath a declared path, whose mount waits for the
service that waits for the mounts above the pattern. The service holds each
match as it holds a declared path, with the same copy, the same held
original, and the same refusals, and binds it over its path itself, by a
transient mount ordered, as a declared path's is, before the sessions and the
operator's user manager, which requires the service. Stopping the service
unmounts those mounts, so that stopping it with the user manager and the
declared mounts, as a restore of the home does, leaves no mount beneath the
home. A directory made while the machine runs stays where it is made until
the next boot finds it.

A held original matched by a pattern with `.held-locally` added is found
too, so that a move cut short after the original was held aside but before
the empty directory was made is bound, with that directory made first, and
nothing is ever made at the bare path. A match that is declared is left to
its own mount, and one that nests with a declared path, one that is not a
directory as spelled, and anything inside a held original or a half-made copy
are passed over. Two refusals apply to a found path alone, since nobody
named it: a directory standing beside its held original that is not the
empty one a move leaves is never covered, and a fresh path is never copied
over a copy already at its place on the local filesystem, which may be
another directory's only one, as a renamed directory's is when its earlier
name is used again.

A match that cannot be held, for one of those reasons, because its copy
failed or because its copy is gone, is reported in the service's journal and
left as it is, on its own filesystem or, once moved, unusable; it fails
nothing else, since a pattern finds what nobody declared and must not keep
the user manager down. The service lists each such path in
`/run/pentaxis93-local-paths/unheld`, which any user may read and which is
empty when every match is held, for the consumer's health check. A found
directory whose owner renames a directory above it has no earlier path to
follow, so the next boot finds its held original without its copy and leaves
it unusable; declare it in `pentaxis93.localPaths` with its earlier path
before that boot.

`hosts/weforge` sets `pentaxis93.workspace.scratch` and
`pentaxis93.workspace.worktrees`, the locations for temporary work and Git
worktrees. These are host facts rather than inputs weforge-infra must supply.

`nixosConfigurations.weforge` is a standalone fixture configuration for
evaluation and builds. It uses the exported module with `checks/fixture.nix`
and a root filesystem declaration; the deployed machine belongs to
weforge-infra. Delivery here uses Radicle patches to `main`; weforge-infra
deploys a merged change by bumping its flake input.

## Checking a change

Run checks from the repository root:

```sh
tests/run                       # all checks and Nix formatting
tests/run --quick               # skip the weforge VM test
tests/run --check NAME...        # selected checks only
```

For selected checks, pass each name as a separate argument, for example
`tests/run --check agent-scripts codex-settings`. The runner stops at the
first failure and prints `tests/run: all passed` on success.

The flake exports fifteen checks under `checks.x86_64-linux`:

| Check | What it verifies |
| --- | --- |
| `toplevel` | Builds the fixture's NixOS system closure |
| `weforge` | Boots a VM and exercises the account, tools, services, workspace, containers, builder configuration, device tasks, and phone files with fixtures, calling the VM's own sshd with a test key |
| `agent-scripts` | Claude Code status line behavior, plus status line shell linting |
| `agy-circle-model` | The agy wrapper's script: a start naming the project `sigil-workings` and no model, effort, or settings takes the circle's model, and no other start changes |
| `beads-pins` | The host installs the pack's `bd` and Dolt builds and both report the pinned versions |
| `gascity-pins` | The host's `gc`, the pack's carried build, reports that build's version |
| `codex-settings` | The `codex-merge` Rust crate: its build and tests of merging declared settings into a writable Codex configuration |
| `library-tools` | The library's reading tools (`epub-utils`, `rga`, `unzip`) on fixture EPUBs, EPUB 3 and EPUB 2, that the check makes |
| `gold-reference-tools` | The reference's PDF tools (`pdftotext`, `pdfinfo`, `tesseract` with English) on a fixture PDF that the check makes |
| `gold-reference-import` | The import's Rust crate: its build and its tests of the inventory's rules, the digest check, the archive's names, and `incoming` |
| `module-names` | Each host module's names: host name, login aliases, and the Radicle node's alias |
| `sealing-program` | The sealing's Rust crate: its build and its tests of the two words, the name's rule, and the archive's check |
| `worktree-hooks` | Worktree creation and removal hooks |
| `song-release` | The job's package, built from escapewheel.org's pinned `main`, with its crate's tests run in the build |
| `song-release-frame` | `song-release prove`, which makes a cover and a master with the pinned ffmpeg and frames them |

The runner uses the installed Nix, or the executable named by `NIX`. On a
controller without Nix, use weforge-infra's wrapper with these exports in
the same shell:

```sh
export NIX=/var/home/core/src/weforge-infra/bin/nix
export WEFORGE_INFRA_EXTRA_CHECKOUT="$PWD"
export NIX_CHECK_STORE=$(root=/var/home/core/src/weforge-infra; . "$root/bootstrap/builder"; printf %s "$builder_store")
```

Run from the checkout being checked: the canonical checkout or any worktree
of it. The wrapper evaluates locally and sends
builds and VM tests to `metal-1` through `NIX_CHECK_STORE`. Run one Nix
command at a time, check `free -m` before heavy evaluation, and stop if
less than 1 GiB is available. To format tracked Nix files, run
`$NIX fmt -- $(git ls-files '*.nix')` with the wrapper exports above.

## Deployment boundary

Secrets and deployment listen addresses do not belong in this public
repository. weforge-infra supplies them through the consumer options and
owns the guest's shell: its grant, volumes, backup, health checks, and
secret provisioning. This repository declares the environment inside that
shell; its fixture checks exercise that environment without deployment
credentials.

Oreb and Mani are planned for December, with their own host facts and
imports of `common` and a new desktop module; their desktop configuration,
node addresses, builder use, and retirement of `pentaxis93-dotfiles` remain
December's decisions.

## Contributing

The decisions that bind more than one WeForge repository, this one included,
are recorded in WeForge Commons, a public Radicle repository
(`rad:z4AwmzGV2fgzyck7sCvy8cwNqeJpY`): clone it with `rad clone
rad:z4AwmzGV2fgzyck7sCvy8cwNqeJpY` or read it at
<https://weforge.build/nodes/seed.weforge.build/rad:z4AwmzGV2fgzyck7sCvy8cwNqeJpY>.
Anyone may propose a decision, or a change to one, there by opening an issue or
a patch.
