# library-restore Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Every design session in the weforge city is offered the operator's reference library again. A session can find the catalogue, search the cards, tables of contents and originals, open an original and cite it, as the library skill's workflow says.

**Architecture:** pentaxis93-nix-config places the library on this machine in one module of its own, `modules/library.nix`. The originals live in `/var/lib/library/originals`, root's and read by the group `library`, and are mounted read-only at `/library/originals`. The module also carries the reading tools and a user timer that keeps `~/.local/share/library` at the catalogue's `main`, read from this machine's own Radicle storage. The originals are copied once from a workstation's replica, and checked against all 90 of the catalogue's digests on both replicas and on this machine. weforge-internal's pack carries the `library` skill, and the city's pin of that pack moves so that every session is offered it.

**Tech Stack:** NixOS modules, `systemd-tmpfiles` and a systemd mount unit, a systemd user service and timer, `buildPythonApplication`, the NixOS VM test, Gas City packs (`gc import`, `gc lint`, `gc reload`), Radicle storage read with plain `git`.

---

## Source and scope

There is no spec. The brief is the liaison's handover for library-restore,
written 2026-11-18 from the operator's decision of about 20:25 UTC. It sits
at `/var/mnt/scratch/library-restore/handover.md` on Babbie, and the change's
epic in the city's scope summarises it. The operator decided to restore the
library now, ahead of model-policy's brainstorm, so that the brainstorm can
use it. Their reason: the library helps design a great deal, the city should
already be using it, and a dozen security and architecture trade-offs were
settled on 2026-11-18 without it. The Mayor settled the homes when it opened
the change: pentaxis93-nix-config places the catalogue, the originals and
the tools, and weforge-internal, the operator's own pack (weforge-method
ADR 0028), carries the skill. The skill names this collection, which is why
it is not WeForge's.

Not this change's: the library as a WeForge feature for adopters, which the
operator is still shaping for after the release; the audit of the day's
decisions against the library; the books' content; the library's own
documents (see "Found and left").

**Privacy.** No book text goes into this plan, the beads, commits or mail.
A public note made by this change carries at most a citation's title,
identifier and section. The full citation (file, checksum, member and
fragment), the manifest and any listing of the originals stay on Babbie, in
files made with `umask 077`. The originals never enter the Nix store: the
store is world-readable, and its paths are copied to and from the build
pool. They never leave the operator's machines. What the skill itself tells
sessions to write in their specs is a question for the operator, which
Task 2.1 puts first.

**Timing.** Parts 2 and 3 can land quickly. A session is offered the skill
from Task 3.2 on, but finds no catalogue until Task 1.5's deploy and no
originals until Task 1.7. The deploy restarts Babbie, so the Mayor puts it
at a seam that does not fall inside model-policy's brainstorm. Ideally it
falls before the brainstorm, so that the brainstorm starts with the library
whole.

## What the survey found (2026-11-18, read-only)

- The library skill is pentaxis93-library's `skills/library/SKILL.md`
  (`rad:z3CKpnsm2h5Vp9QC15NMWMfdTUVTS`, `main` at `6306e13`). It reads
  `$HOME/.local/share/library/CATALOGUE.md` and searches
  `/library/originals`. WeForge Method's earlier copy of the skill left in
  weforge-method commit `f63261a` (ADR 0010), so that the environment
  installs the skill. The instructions ADR 0010 relied on to send design
  sessions to the skill (`methodologies/superpowers/instructions.md`) left
  in `288cf56`. A session now finds the skill by its description alone.
- On Babbie, `/library`, `~/.local/share/library` and `epub-utils` are all
  absent. `rga` (0.10.10, the qualified pin), `pandoc`, `rg` and `unzip` are
  on the system path from `modules/terminal.nix`. `python3` is on the
  supervisor's path only (`modules/gascity.nix`, ADR 0014), so the city's
  sessions have it and a login shell does not; the VM check asserts the
  second half.
- The account is in `wheel` with no sudo password (`modules/common.nix`),
  until factory-machine's part 4. Until then, file modes alone cannot keep
  a session from changing a book: a session can use sudo.
- pentaxis93-library is a private repository with no allow-list. Its
  delegates are Babbie's, Mani's and Oreb's nodes, and its canonical `main`
  is at the top of this node's storage,
  `~/.radicle/storage/z3CKpnsm2h5Vp9QC15NMWMfdTUVTS` (`refs/heads/main`).
  A private repository with no allow-list reaches its delegates alone.
- The catalogue's digests are the 90 SHA-256 rows of
  `docs/inventory.md`. `docs/replication.md` exports them to a manifest,
  and `bin/catalogue check --archive DIR` checks each card's file, size and
  hash. On a full archive it prints `check: 90 books OK`.
- The 27 Manning books are EPUB 2 with an NCX only, and the rest have an
  EPUB 3 navigation document (`docs/library-design.md`).
- Mani's and Oreb's `~/library/originals` each hold 90 EPUBs, 1.7 GB.
  Both are reachable now with this machine's key through the `mani` and
  `oreb` SSH aliases. factory-machine's part 6 ends that reach.
- Babbie's `/var` is the guest's dataset, with 19 GB free. Its backup
  (weforge-infra `os/guest/babbie`) covers the home only, so `/var/lib` is
  not backed up. `/var/mnt/scratch` has 1.7 GB free, too little to stage
  the books there.
- A change to the guest's configuration restarts the guest
  (weforge-infra `docs/operations.md`). This change's deploy therefore
  restarts Babbie. weforge-infra's guest test
  (`tests/nixos/guest-babbie.nix`) asserts that the account has no failed
  user unit.
- Gas City materialises a pack's `skills/<name>/SKILL.md` as
  `<pack>.<name>` in each session's skill directory. A rig session gets the
  skills of the city's own imports as well. A rig worktree's `gc.mayor`
  links into the `gascity` pack, which only the city imports, since rigs
  import `gascity/roles`. So a skill in the city's `weforge-internal`
  import reaches the rigs too.
- The city pins `weforge-internal` in `pack.toml` and `packs.lock` at
  `4a5e58e`. The pack's `main` is one commit ahead, at `e1a4cbc`, which adds
  to the liaison's charter. Earlier moves of this pin were made by hand
  (`c1fc052`); the `pin` order moves only weforge-method's.
- A pin move drains the sessions whose configuration it changes. After
  today's weforge-method pin move (`packs.lock` fetched 19:40:45Z), the
  controller drained the liaison (19:45:15Z) and the Mayor (19:45:46Z) for
  "config drift detected" without any reload being run
  (`~/cities/weforge/.gc/events.jsonl`). weforge-internal holds exactly
  those two sessions' charters.

## How the placing survives factory-machine

factory-machine's approved spec (this repository,
`docs/superpowers/specs/2026-11-18-factory-machine-design.md`) renames this
machine `weforge`, locks the account down and removes the operator's
personal projects. The library is placed so that each of the three leaves
it working.

- **The rename.** Everything is in `modules/library.nix`, which the host
  imports. The rename moves the host's directory and keeps its imports. No
  path names the host. `/var/lib/library` lives in the guest's `/var`
  dataset, which the rename moves with its children and its state.
  `~/.local/share/library` lives under `/var/home/pentaxis93`, which stays,
  since the account keeps its name (decision 10). The VM assertions go in
  the check the rename renames. If the rename has merged first, the import
  goes in `hosts/weforge` instead.
- **The lockdown.** At run time nothing needs root, `wheel` or `kvm`. The
  account reads the archive through the group `library`, which this module
  declares, not `common.nix`'s list that the lockdown edits. The catalogue
  is refreshed by a user unit, and the tools are system packages. Once the
  lockdown has removed sudo, the read-only mount and the file modes keep
  every session from changing a book. Only adding a book needs root, and
  that becomes `admin`'s, a person's act, by the procedure Task 1.4 writes
  into the README. The one copy this change makes runs before factory-
  machine's part 4 removes sudo, and before part 6 ends the machine's reach
  to the workstations (Task 1.7, with the edge Task 1.2 asks for).
- **The projects leaving.** pentaxis93-library is the factory's: the
  library, not a personal project. The refresh reads this node's storage,
  not the checkout at `~/src/pentaxis93-library`, so removing checkouts
  leaves it working. But the repository is private with no allow-list. If
  this node stopped being one of its delegates, as decision 14 has the node
  do for personal projects, the node would stop receiving it, and the
  catalogue's copy would stop following `main`. Task 1.2 tells factory-
  machine so in its own epic, before its cleaning lists the projects.
  pentaxis93-library-originals, the retired transport of 19 books, is
  neither read nor needed here. Whether it stays on this machine is a
  question for the cleaning's list to the operator.

## Parts

Three parts, one repository each, every bead in the city's scope (none of
the three repositories is a rig). Each part is an epic under the change's
epic, and each part's tasks form one chain. Deploy tasks are labelled
`deploy` too.

| Part | Repository | Tasks | Done when |
| --- | --- | --- | --- |
| 1 | pentaxis93-nix-config (`rad:z4CJuBukmtGdmNLCdVSGj5dRAWn5s`) | 1.1 to 1.7 | the replicas checked, factory-machine told, merged, deployed, the originals copied and checked |
| 2 | weforge-internal (`~/src/weforge-internal`, private) | 2.1 to 2.3 | the skill merged to the pack's `main` |
| 3 | weforge, the city (`rad:zBHqhkM1cFioJbwsVithywp6wLVx`) | 3.1 to 3.3 | the pin moved and applied, and the proof recorded |

Parts 1 and 2 can run at the same time. Part 3's Task 3.1 waits on Task 2.3,
and its proof (Task 3.3) waits on Task 1.7 too.

---

## Part 1: pentaxis93-nix-config, the library's place on this machine

Branch `library-restore`, from `main`. A hand the Mayor starts with
`gc weforge-method hand city library-restore --repo ~/src/pentaxis93-nix-config`.
Tasks 1.1 and 1.2 change no repository and come first. Run one Nix command
at a time, and check `free -m` before each VM build: stop below 1 GiB
available. Nix reads a flake from git, so every new file is `git add`ed
before any `tests/run`.

### Task 1.1: the two replicas, checked against the catalogue's digests

This needs no deploy. It comes first because the old server's term ends
about 2026-12-02, and its result is the brief's "known complete". Run it in
a city session, which has `python3`, as the account.

- [ ] **Step 1: The manifest, from the catalogue's `main` in this node's
  storage**, written to private scratch. This is `docs/replication.md`'s
  export:

```bash
set -euo pipefail
umask 077
storage="$HOME/.radicle/storage/z3CKpnsm2h5Vp9QC15NMWMfdTUVTS"
work=/var/mnt/scratch/library-restore/manifest
mkdir -p "$work"
git --git-dir="$storage" show main:docs/inventory.md > "$work/inventory.md"
python3 - "$work/inventory.md" "$work/SHA256SUMS" <<'PY'
from pathlib import Path
import re
import sys

rows = re.findall(
    r'^\| `([^`]+\.epub)` \|.*?`([a-f0-9]{64})` \|$',
    Path(sys.argv[1]).read_text(), re.M,
)
assert rows and len({name for name, _ in rows}) == len(rows)
Path(sys.argv[2]).write_text(''.join(f'{digest}  {name}\n' for name, digest in rows))
print(f'{len(rows)} books in the manifest')
PY
cut -c67- "$work/SHA256SUMS" | LC_ALL=C sort > "$work/expected-files"
git --git-dir="$storage" rev-parse main
```

  Expected: `90 books in the manifest`, and the catalogue's full commit,
  which the record names.

- [ ] **Step 2: Check each replica in place, read-only.**

```bash
set -euo pipefail
work=/var/mnt/scratch/library-restore/manifest
for host in mani oreb; do
    echo "== $host"
    ssh -o BatchMode=yes "$host" 'cd ~/library/originals && sha256sum -c --quiet -' < "$work/SHA256SUMS"
    ssh -o BatchMode=yes "$host" 'cd ~/library/originals && find . -maxdepth 1 -type f -name "*.epub" -printf "%f\n"' |
        LC_ALL=C sort | cmp - "$work/expected-files"
    echo "$host: 90 of 90 match, file set exact"
done
```

  Expected: both hosts print their last line. A mismatch stops the loop
  and names the file: record it as that replica's failure, with no book's
  name in public text. If Oreb's Tailscale SSH asks for a browser check,
  that is the operator's act: ask through the Mayor, or record Oreb as not
  checked.

- [ ] **Step 3: Record it** on the part's bead: the time (UTC, from
  `date -u`), the catalogue's full commit, and each host's result. Keep
  `$work`, since Task 1.7 uses it.

### Task 1.2: tell factory-machine what the library needs

factory-machine's plan is written and its cleaning lists the personal
projects, so this goes now.

- [ ] Comment on factory-machine's epic in the city's scope, in these
  words:

```text
library-restore, for factory-machine's cleaning, lockdown and key removal. (1) pentaxis93-library is the factory's, not a personal project. It is private with no allow-list, and Babbie's library-catalogue unit reads it from this node's storage, so this node stays one of its delegates when it leaves the personal projects' delegations (decision 14). (2) library-restore copies the library's originals onto Babbie with the account's sudo and its SSH reach to Mani: please have part 4 (sudo removed) and part 6 (the key off the workstations) wait on library-restore's copy task, an edge within the city's scope. (3) The archive at /var/lib/library is root's, read through the group library, which modules/library.nix declares apart from common.nix's groups, and mounted read-only at /library/originals; adding a book later is admin's, by the README's procedure. (4) The rename moves modules/library.nix's import with the host directory, and no path names the host.
```

- [ ] If factory-machine's part 4 and part 6 beads exist when this
  change's beads are made, make those two edges then, each of them waiting
  on Task 1.7. Note on this part's bead what was done.

### Task 1.3: epub-utils, packaged, with a check of the reading tools

**Files:**
- Create: `modules/library/epub-utils.nix`
- Create: `modules/library/make-fixture.py`
- Create: `modules/library/check.nix`
- Modify: `flake.nix` (the `checks.x86_64-linux` set)
- Modify: `README.md` (the checks table under "Checking a change": "eight checks" becomes "nine")
- Modify: `AGENTS.md` (the `Checks:` line)

- [ ] **Step 1: Write the fixture maker.** The check builds EPUBs of its own
  in the two forms the collection holds, an EPUB 3 navigation document and
  an EPUB 2 NCX, so that no private book reaches a check.
  `modules/library/make-fixture.py`:

```python
"""Write a fixture EPUB to argv[2], in the form argv[1] names.

"nav" is an EPUB 3 book with a navigation document; "ncx" is an EPUB 2 book
with an NCX only, as the collection's Manning books are. One chapter holds a
known phrase.
"""
import sys
import zipfile

form, path = sys.argv[1], sys.argv[2]
assert form in ("nav", "ncx")

CONTAINER = """<?xml version="1.0"?>
<container version="1.0" xmlns="urn:oasis:names:tc:opendocument:xmlns:container">
  <rootfiles><rootfile full-path="OEBPS/content.opf" media-type="application/oebps-package+xml"/></rootfiles>
</container>
"""
METADATA = """  <metadata xmlns:dc="http://purl.org/dc/elements/1.1/">
    <dc:identifier id="id">urn:uuid:00000000-0000-4000-8000-000000000000</dc:identifier>
    <dc:title>Library Fixture</dc:title>
    <dc:language>en</dc:language>
    <meta property="dcterms:modified">2026-11-18T00:00:00Z</meta>
  </metadata>
"""
OPF_NAV = f"""<?xml version="1.0" encoding="utf-8"?>
<package xmlns="http://www.idpf.org/2007/opf" version="3.0" unique-identifier="id">
{METADATA}  <manifest>
    <item id="nav" href="nav.xhtml" media-type="application/xhtml+xml" properties="nav"/>
    <item id="ch1" href="ch1.xhtml" media-type="application/xhtml+xml"/>
  </manifest>
  <spine><itemref idref="ch1"/></spine>
</package>
"""
OPF_NCX = f"""<?xml version="1.0" encoding="utf-8"?>
<package xmlns="http://www.idpf.org/2007/opf" version="2.0" unique-identifier="id">
{METADATA}  <manifest>
    <item id="ncx" href="toc.ncx" media-type="application/x-dtbncx+xml"/>
    <item id="ch1" href="ch1.xhtml" media-type="application/xhtml+xml"/>
  </manifest>
  <spine toc="ncx"><itemref idref="ch1"/></spine>
</package>
"""
NAV = """<?xml version="1.0" encoding="utf-8"?>
<html xmlns="http://www.w3.org/1999/xhtml" xmlns:epub="http://www.idpf.org/2007/ops">
<head><title>Contents</title></head>
<body><nav epub:type="toc"><ol><li><a href="ch1.xhtml#fixture">Fixture chapter</a></li></ol></nav></body>
</html>
"""
NCX = """<?xml version="1.0" encoding="utf-8"?>
<ncx xmlns="http://www.daisy.org/z3986/2005/ncx/" version="2005-1">
  <head><meta name="dtb:uid" content="urn:uuid:00000000-0000-4000-8000-000000000000"/></head>
  <docTitle><text>Library Fixture</text></docTitle>
  <navMap>
    <navPoint id="p1" playOrder="1">
      <navLabel><text>Fixture chapter</text></navLabel>
      <content src="ch1.xhtml#fixture"/>
    </navPoint>
  </navMap>
</ncx>
"""
CHAPTER = """<?xml version="1.0" encoding="utf-8"?>
<html xmlns="http://www.w3.org/1999/xhtml">
<head><title>Fixture chapter</title></head>
<body><h1 id="fixture">Fixture chapter</h1><p>The outbox fixture phrase sits here.</p></body>
</html>
"""

members = [("META-INF/container.xml", CONTAINER), ("OEBPS/ch1.xhtml", CHAPTER)]
if form == "nav":
    members += [("OEBPS/content.opf", OPF_NAV), ("OEBPS/nav.xhtml", NAV)]
else:
    members += [("OEBPS/content.opf", OPF_NCX), ("OEBPS/toc.ncx", NCX)]

with zipfile.ZipFile(path, "w") as book:
    book.writestr(zipfile.ZipInfo("mimetype"), "application/epub+zip", zipfile.ZIP_STORED)
    for name, text in members:
        book.writestr(name, text, zipfile.ZIP_DEFLATED)
```

- [ ] **Step 2: Write the check.** It runs the tools in the forms the
  catalogue's recipe gives. `modules/library/check.nix`:

```nix
# The library's reading tools, run as the catalogue's recipe runs them, on
# fixture EPUBs the check makes itself in both of the collection's forms: no
# private book reaches a check.
{
  runCommand,
  python3,
  ripgrep-all,
  ripgrep,
  pandoc,
  unzip,
  epub-utils,
}:
runCommand "library-tools"
  {
    nativeBuildInputs = [
      python3
      ripgrep-all
      ripgrep
      pandoc
      unzip
      epub-utils
    ];
  }
  ''
    export HOME="$TMPDIR/home"
    mkdir -p "$HOME" "$TMPDIR/books"
    cd "$TMPDIR/books"
    for form in nav ncx; do
      python3 ${./make-fixture.py} "$form" "$form.epub"
      # --format raw, since --format plain prints nothing (CATALOGUE.md).
      epub-utils "$form.epub" toc --format raw | grep -q 'ch1.xhtml#fixture'
      unzip -p "$form.epub" OEBPS/ch1.xhtml | grep -q 'outbox fixture phrase'
    done
    # rga finds the phrase in both EPUBs, and any stderr means an incomplete search.
    rga --glob '*.epub' -l 'outbox fixture' . 2>"$TMPDIR/rga.err" | LC_ALL=C sort > "$TMPDIR/found"
    printf '%s\n' ./nav.epub ./ncx.epub | cmp - "$TMPDIR/found"
    test ! -s "$TMPDIR/rga.err"
    touch "$out"
  ''
```

- [ ] **Step 3: Wire the check to a package that does not exist yet.** In
  `flake.nix`, in the `checks.x86_64-linux` set, after `codex-settings`:

```nix
          library-tools = pkgs.callPackage ./modules/library/check.nix {
            epub-utils = pkgs.callPackage ./modules/library/epub-utils.nix { };
          };
```

- [ ] **Step 4: Run it and see it fail.**
  Run: `git add -N modules/library/make-fixture.py modules/library/check.nix && tests/run --check library-tools`
  Expected: FAIL, an evaluation error saying
  `modules/library/epub-utils.nix` does not exist.

- [ ] **Step 5: Package epub-utils 0.1.0a1, the pin qualified against the
  collection.** Its metadata, read from the uv install on Mani, requires
  `click`, `lxml`, `packaging`, `pygments` and `PyYAML`, on Python 3.8 or
  later. `modules/library/epub-utils.nix`:

```nix
# epub-utils, the pin the library's tools were qualified against
# (pentaxis93-library README): it reads an EPUB's tables of contents and members.
{ python3Packages, fetchPypi }:
python3Packages.buildPythonApplication rec {
  pname = "epub-utils";
  version = "0.1.0a1";
  pyproject = true;
  src = fetchPypi {
    pname = "epub_utils";
    inherit version;
    hash = "sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=";
  };
  build-system = [ python3Packages.setuptools ];
  dependencies = with python3Packages; [
    click
    lxml
    packaging
    pygments
    pyyaml
  ];
  pythonImportsCheck = [ "epub_utils" ];
  meta.mainProgram = "epub-utils";
}
```

- [ ] **Step 6: Take the source's real hash.**
  Run: `git add -N modules/library/epub-utils.nix && tests/run --check library-tools`
  Expected: FAIL with `hash mismatch in fixed-output derivation`, printing
  `got: sha256-…`. Put that value in `hash`. Three other failures have
  known fixes:
  - The fetch fails with 404: the sdist is published as
    `epub-utils-0.1.0a1.tar.gz`. Set `pname = "epub-utils"` in `fetchPypi`
    and run again.
  - The build fails on its build backend: set `build-system` to the backend
    that the unpacked sdist's `pyproject.toml` names in `[build-system]`.
  - The runtime-dependency check refuses a version bound: add
    `pythonRelaxDeps = [ "<that package>" ];`.

- [ ] **Step 7: Run it and see it pass.**
  Run: `tests/run --check library-tools`
  Expected: `tests/run: all passed`. If `epub-utils … toc --format raw`
  fails on the `ncx` fixture alone, stop: that is a real limit of the tool
  on the Manning books, to report to the Mayor, not to work around here.

- [ ] **Step 8: Document the check.** In the README's checks table, after
  `codex-settings`, add this row, and change "eight checks" to "nine":

```markdown
| `library-tools` | The library's reading tools (`epub-utils`, `rga`, `unzip`) on fixture EPUBs, EPUB 3 and EPUB 2, that the check makes |
```

  In AGENTS.md's `Checks:` line, add `library-tools` after
  `codex-settings`, and say "the two crates' tests, the library's reading
  tools".

- [ ] **Step 9: Format and commit.**

```bash
nix fmt -- modules/library flake.nix
git add modules/library flake.nix README.md AGENTS.md
git commit -m "Package epub-utils for the library, with a check of its reading tools"
```

### Task 1.4: the library module: archive, read-only mount, tools and the catalogue's copy

**Files:**
- Create: `modules/library.nix`
- Create: `modules/library/refresh-catalogue`
- Modify: `hosts/babbie/default.nix` (imports; `hosts/weforge` if the rename merged first)
- Modify: `checks/babbie.nix` (after the Radicle node's assertions, before the containers')
- Modify: `README.md` (the layout table; a new section before "Consumption by weforge-infra")
- Modify: `AGENTS.md` (the sentence listing Babbie's own imports)

- [ ] **Step 1: Write the VM assertions first.** In `checks/babbie.nix`,
  after the Radicle node's assertions, which end with
  `assert int(node_pid) > 0`, add:

```python
    # The library: the read-only archive, the reading tools and the catalogue's copy.
    babbie.succeed("id -nG pentaxis93 | tr ' ' '\\n' | grep -qx library")
    babbie.succeed("test \"$(stat -c %U:%G:%a /var/lib/library)\" = root:library:750")
    babbie.succeed("test \"$(stat -c %U:%G:%a /var/lib/library/originals)\" = root:library:750")
    babbie.succeed("test \"$(stat -c %U:%G:%a /var/lib/library/.staging)\" = root:root:700")
    babbie.wait_for_unit("library-originals.mount")
    babbie.succeed("findmnt -no OPTIONS /library/originals | tr , '\\n' | grep -qx ro")
    # python3 is on neither root's nor the login's path, so the store's runs the fixture maker.
    babbie.succeed("${pkgs.python3}/bin/python3 ${../modules/library/make-fixture.py} ncx /var/lib/library/originals/fixture.epub")
    babbie.succeed("chown root:library /var/lib/library/originals/fixture.epub && chmod 0440 /var/lib/library/originals/fixture.epub")
    babbie.succeed("su - pentaxis93 -c 'unzip -p /library/originals/fixture.epub OEBPS/ch1.xhtml' | grep -q 'outbox fixture phrase'")
    babbie.succeed("su - pentaxis93 -c 'epub-utils /library/originals/fixture.epub toc --format raw' | grep -q 'ch1.xhtml#fixture'")
    babbie.succeed("su - pentaxis93 -c \"rga --glob '*.epub' -l 'outbox fixture' /library/originals\" | grep -qx /library/originals/fixture.epub")
    babbie.fail("su - pentaxis93 -c 'touch /library/originals/new.epub'")
    babbie.fail("su - pentaxis93 -c 'rm -f /library/originals/fixture.epub'")
    babbie.fail("su - pentaxis93 -c 'chmod u+w /library/originals/fixture.epub'")
    babbie.fail("su - pentaxis93 -c 'ls /var/lib/library/.staging'")
    # Even root cannot write through the reading path.
    babbie.fail("touch /library/originals/new.epub")
    babbie.succeed(as_user("systemctl --user is-active library-catalogue.timer"))
    # With no library in the node's storage the refresh is skipped, not failed.
    babbie.succeed(as_user("systemctl --user start library-catalogue.service"))
    babbie.succeed(as_user("systemctl --user show -P ConditionResult library-catalogue.service") + " | grep -qx no")
    babbie.fail("test -e /var/home/pentaxis93/.local/share/library")
    # Storage that holds the library but no main fails, so a broken copy is seen.
    babbie.succeed("su - pentaxis93 -c 'git init -q --bare ~/.radicle/storage/z3CKpnsm2h5Vp9QC15NMWMfdTUVTS'")
    babbie.fail(as_user("systemctl --user start library-catalogue.service"))
    babbie.succeed("su - pentaxis93 -c " + shlex.quote(
        "set -e; s=$HOME/.radicle/storage/z3CKpnsm2h5Vp9QC15NMWMfdTUVTS; "
        + "w=$(mktemp -d); cd \"$w\"; git init -q -b main; echo fixture-catalogue > CATALOGUE.md; "
        + "git add CATALOGUE.md; git -c user.name=fixture -c user.email=fixture@invalid -c commit.gpgsign=false commit -qm fixture; "
        + "git push -q \"$s\" main"))
    babbie.succeed(as_user("systemctl --user reset-failed library-catalogue.service"))
    babbie.succeed(as_user("systemctl --user start library-catalogue.service"))
    babbie.succeed("su - pentaxis93 -c 'grep -qx fixture-catalogue ~/.local/share/library/CATALOGUE.md'")
    babbie.succeed("test \"$(stat -c %a /var/home/pentaxis93/.local/share/library)\" = 700")
    # A second run converges on the same main, and a stray file is cleaned away.
    babbie.succeed("su - pentaxis93 -c 'touch ~/.local/share/library/stray'")
    babbie.succeed(as_user("systemctl --user start library-catalogue.service"))
    babbie.fail("test -e /var/home/pentaxis93/.local/share/library/stray")
    babbie.fail(as_user("systemctl --user is-failed library-catalogue.service"))
```

- [ ] **Step 2: Run the VM check and see it fail.**
  Run: `free -m`, then `tests/run --check babbie`
  Expected: FAIL at `id -nG pentaxis93 … grep -qx library`.

- [ ] **Step 3: Write the refresh program.**
  `modules/library/refresh-catalogue` (the module substitutes `@rid@`):

```bash
# Keep ~/.local/share/library at the library's main, read from this node's
# own storage, so the copy needs no network and no checkout. The unit runs
# only where the storage holds the library (ConditionPathIsDirectory); there,
# a storage with no main fails the unit, so a broken copy is seen.
umask 077
storage="$HOME/.radicle/storage/@rid@"
dest="$HOME/.local/share/library"
if ! git --git-dir="$storage" rev-parse --verify --quiet refs/heads/main >/dev/null; then
    echo "library-catalogue: no main in $storage" >&2
    exit 1
fi
mkdir -p "$dest"
git -C "$dest" init --quiet
git -C "$dest" fetch --quiet --no-tags "$storage" refs/heads/main
git -C "$dest" checkout --quiet --force --detach FETCH_HEAD
git -C "$dest" clean --quiet -ffdx
echo "library-catalogue: at $(git -C "$dest" rev-parse --short HEAD)"
```

- [ ] **Step 4: Write the module.** `modules/library.nix`:

```nix
# The operator's reference library on this machine (library-restore). Its
# skill, in the operator's own pack, reads the catalogue at
# ~/.local/share/library/CATALOGUE.md and searches /library/originals.
#
# The originals are root's in /var/lib/library/originals, readable by the
# group library alone, and mounted read-only at /library/originals, where
# even root cannot write. They sit in the guest's /var, outside the home's
# backup and never in the Nix store. Only root adds a book, from the private
# staging directory beside them (README, "The library"). The catalogue is a
# copy of the library's main from this node's storage, refreshed hourly by
# the account's own unit. Nothing here needs root at run time, the account's
# wheel or kvm, or a checkout of the library. python3, which the library's
# bin/catalogue needs, is the sessions' from the supervisor's path.
{ pkgs, ... }:
let
  # pentaxis93-library, a private Radicle repository; its id is not a secret.
  rid = "z3CKpnsm2h5Vp9QC15NMWMfdTUVTS";
  epub-utils = pkgs.callPackage ./library/epub-utils.nix { };
  refresh = pkgs.writeShellApplication {
    name = "library-catalogue";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.git
    ];
    text = builtins.replaceStrings [ "@rid@" ] [ rid ] (builtins.readFile ./library/refresh-catalogue);
  };
in
{
  users.groups.library = { };
  users.users.pentaxis93.extraGroups = [ "library" ];

  systemd.tmpfiles.rules = [
    "d /var/lib/library 0750 root library -"
    "d /var/lib/library/originals 0750 root library -"
    "d /var/lib/library/.staging 0700 root root -"
    "d /library 0755 root root -"
    "d /library/originals 0755 root root -"
  ];

  # A mount unit, not fstab: its source and mount point exist only after
  # tmpfiles has run, and tmpfiles runs after local-fs.target, so the unit
  # leaves local-fs.target's default ordering, which would make a cycle.
  systemd.mounts = [
    {
      what = "/var/lib/library/originals";
      where = "/library/originals";
      type = "none";
      options = "bind,ro";
      unitConfig.DefaultDependencies = false;
      wantedBy = [ "multi-user.target" ];
      requires = [ "systemd-tmpfiles-setup.service" ];
      after = [ "systemd-tmpfiles-setup.service" ];
      before = [ "umount.target" ];
      conflicts = [ "umount.target" ];
    }
  ];

  # The tools the catalogue's recipe runs. terminal.nix carries most of them
  # already; listing them here keeps the library whole wherever it is imported.
  environment.systemPackages = [
    epub-utils
    pkgs.ripgrep-all
    pkgs.ripgrep
    pkgs.pandoc
    pkgs.unzip
  ];

  systemd.user.services.library-catalogue = {
    description = "Keep the library's catalogue at its main";
    unitConfig = {
      ConditionUser = "pentaxis93";
      ConditionPathIsDirectory = "%h/.radicle/storage/${rid}";
    };
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${refresh}/bin/library-catalogue";
    };
  };
  systemd.user.timers.library-catalogue = {
    description = "Refresh the library's catalogue hourly";
    unitConfig.ConditionUser = "pentaxis93";
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBootSec = "2min";
      OnUnitActiveSec = "1h";
    };
  };
}
```

- [ ] **Step 5: Import it.** In `hosts/babbie/default.nix`, add
  `../../modules/library.nix` to `imports`, after
  `../../modules/gascity.nix`.

- [ ] **Step 6: Run the VM check and see it pass.**
  Run: `git add -N modules/library.nix modules/library/refresh-catalogue`, then
  `free -m`, then `tests/run --check babbie`.
  Expected: `tests/run: all passed`. The existing assertion that `python3`
  is not on the login path still holds, since `epub-utils` is a wrapped
  application. If the mount unit fails to start, look at its ordering
  first, with `systemctl status library-originals.mount` in the VM. Only if
  `bind,ro` itself is refused over the guest's virtiofs `/var`, stop and
  report it: then the archive's read-only state rests on modes alone until
  the lockdown, and the README must say so.

- [ ] **Step 7: Document the module.** In the README's layout table, after
  the `modules/weforge-method.nix` row:

```markdown
| `modules/library.nix`, `modules/library/` | The operator's reference library: the archive and its read-only mount at `/library/originals`, its reading tools and the hourly copy of its catalogue |
```

  Before "## Consumption by weforge-infra", a section:

````markdown
## The library

The operator's reference library is read by its skill, which the
operator's own pack carries. The skill reads the catalogue at
`~/.local/share/library/CATALOGUE.md` and searches the originals at
`/library/originals`. `library-catalogue.timer`, a unit of the account,
keeps that copy at the library's `main` each hour, reading from this
node's own storage. It runs only where the storage holds the library, and
it fails where the storage holds it with no `main`. The library is a
private repository with no allow-list, so this node must stay one of its
delegates.

The books are in `/var/lib/library/originals`, root's and readable by the
group `library`, which the account is in. They are mounted read-only at
`/library/originals`, where even root cannot write. While the account has
passwordless sudo, a session could still change the books through
`/var/lib`. Once factory-machine's lockdown removes sudo, no session can.
The books are outside the home's backup and never in the Nix store: the
workstations' replicas are their recovery.

To add a book, as `admin` from one of the operator's devices, with the
book's SHA-256 from its card in the catalogue:

```sh
set -euo pipefail
stage=$(sudo mktemp -d /var/lib/library/.staging/add.XXXXXX)
# The book arrives over the operator's own login, straight into staging.
sudo tee "$stage/BOOK.epub" >/dev/null < BOOK.epub   # or: ssh admin@HOST 'sudo tee …' < BOOK.epub
echo "SHA256  BOOK.epub" | sudo sh -c "cd '$stage' && sha256sum -c --quiet -"
sudo chown root:library "$stage/BOOK.epub"
sudo chmod 0440 "$stage/BOOK.epub"
sudo ln -- "$stage/BOOK.epub" /var/lib/library/originals/BOOK.epub
sudo rm -rf -- "$stage"
```

`ln` refuses an existing name, so a book is never replaced. Never make a
book writable to fix an import.
````

  In AGENTS.md, add `library` to the sentence "Babbie imports `common`,
  `server`, `builder`, `beads`, `gascity` and `weforge-method` …", after
  `gascity`.

- [ ] **Step 8: Run the quick checks and the formatter.**
  Run: `nix fmt -- modules/library.nix`, then `tests/run --quick`.
  Expected: `tests/run: all passed`.

- [ ] **Step 9: Commit.**

```bash
git add modules/library.nix modules/library/refresh-catalogue hosts/babbie/default.nix checks/babbie.nix README.md AGENTS.md
git commit -m "Place the library: its read-only archive, its tools and the catalogue's copy"
```

### Task 1.5: the patch, its review and the merge

- [ ] Run the full `tests/run` (VM included, `free -m` first) on the
  branch's head. Expected: `tests/run: all passed`.
- [ ] Open the Radicle patch to `main` and carry it through the `ship`
  skill: reshape, review, merge. Note the merged commit on the part's
  bead.

### Task 1.6 (`deploy`): weforge-infra's input, and the deploy that restarts Babbie

This deploy changes the guest's configuration, so it **restarts Babbie**,
and the city's sessions stop with it. The Mayor runs it, at a seam it picks
of the builds under way and outside model-policy's brainstorm. Until
factory-machine's door lands, the route is today's: from Oreb or Mani,
since deploy-guard refuses the deploy inside the guest. Once the door is
live, the route is the door's `deploy-restart`.

- [ ] In weforge-infra, read what the bump carries:
  `git -C ~/src/pentaxis93-nix-config log --oneline <weforge-infra's current rev>..<Task 1.5's merged commit>`.
  If it carries another change's commits, factory-machine's rename above
  all, stop and agree the deploy's moment with the Mayor: the rename has
  its own ordered window.
- [ ] Move the `pentaxis93-nix-config` input's `rev` to Task 1.5's merged
  commit, then run
  `bin/nix flake lock --update-input pentaxis93-nix-config`, then
  `tests/run --check guest-babbie`. The guest test's VM holds no library
  in its storage, so the refresh is skipped there and its no-failed-units
  assertions hold. Merge by weforge-infra's own procedure.
- [ ] The Mayor mails the window, then deploys `.#metal-1` from a
  workstation on the merged commit, by weforge-infra's
  `docs/operations.md`.
- [ ] Read back on Babbie, in a session of the account:
  - `id -nG | tr ' ' '\n' | grep -x library`;
  - `stat -c %U:%G:%a /var/lib/library/originals` prints `root:library:750`;
  - `findmnt -no OPTIONS /library/originals` includes `ro`;
  - `command -v epub-utils rga pandoc rg unzip`;
  - `systemctl --user start library-catalogue.service`, then
    `journalctl --user -u library-catalogue -n 3` shows
    `library-catalogue: at 6306e13` (or `main`'s later head);
  - `test -f ~/.local/share/library/CATALOGUE.md`.

  Note the readings on the part's bead.

### Task 1.7: the originals, copied onto Babbie and checked again

Run on Babbie after Task 1.6, in a city session, which has `python3`, by a
hand with sudo. It must run before factory-machine's part 4 removes the
account's sudo and before its part 6 ends the account's SSH reach to Mani
(Task 1.2 asks for both edges). If it is too late for either, the books go
in by the README's add-a-book procedure, one `admin` act for each book.
No book's name or text goes into a bead, mail or commit: the record is
counts, times and the catalogue's commit.

- [ ] **Step 1: The manifest.** If Task 1.1's
  `/var/mnt/scratch/library-restore/manifest` has gone, which a restart
  does not cause since scratch is kept, rerun Task 1.1's Step 1. Then check
  that the catalogue's copy is at the same commit:
  `git -C ~/.local/share/library rev-parse HEAD` equals the commit Task 1.1
  recorded. If `main` has moved, rerun Task 1.1's Step 1 for a fresh
  manifest.

- [ ] **Step 2: Stage the copy in the archive's private staging**, from
  Mani, whose replica Task 1.1 checked (Oreb if Mani failed or is
  unreachable):

```bash
set -euo pipefail
work=/var/mnt/scratch/library-restore/manifest
source_host=mani
stage=$(sudo mktemp -d /var/lib/library/.staging/attempt.XXXXXX)
echo "$stage" > "$work/stage"
ssh -o BatchMode=yes "$source_host" 'cd ~/library/originals && tar -cf - -- *.epub' |
    sudo tar -C "$stage" -xf - --no-same-owner --no-same-permissions
```

- [ ] **Step 3: Check the staged files before anything is published.**

```bash
set -euo pipefail
work=/var/mnt/scratch/library-restore/manifest
stage=$(cat "$work/stage")
sudo sh -c "cd '$stage' && sha256sum -c --quiet '$work/SHA256SUMS'"
sudo find "$stage" -maxdepth 1 -type f -name '*.epub' -printf '%f\n' |
    LC_ALL=C sort | cmp - "$work/expected-files"
test -z "$(sudo find "$stage" -mindepth 1 ! -name '*.epub' -print -quit)"
```

  Expected: no output, exit 0. On any mismatch, stop, remove only this
  attempt's stage (`sudo rm -rf -- "$stage"`), and retry from Step 2. Never
  change an expected digest.

- [ ] **Step 4: Publish with no-replace hard links.** Staging and the
  archive share the filesystem. The stage is root's 0700, so the account's
  shell cannot expand a glob in it, and `find` runs as root:

```bash
set -euo pipefail
work=/var/mnt/scratch/library-restore/manifest
stage=$(cat "$work/stage")
sudo find "$stage" -maxdepth 1 -type f -name '*.epub' -exec chown root:library {} +
sudo find "$stage" -maxdepth 1 -type f -name '*.epub' -exec chmod 0440 {} +
while IFS= read -r book; do
    dest=/var/lib/library/originals/$book
    if sudo test -e "$dest" || sudo test -L "$dest"; then
        sudo test -f "$dest"
        sudo test ! -L "$dest"
        sudo cmp -- "$stage/$book" "$dest"
    else
        sudo ln -- "$stage/$book" "$dest"
    fi
done < "$work/expected-files"
sudo rm -rf -- "$stage"
```

  An existing identical book is left as it is. A different one, or a link,
  stops the loop: report it to the Mayor and do not replace it.

- [ ] **Step 5: Check the archive as the account, the way the sessions read it.**

```bash
set -euo pipefail
work=/var/mnt/scratch/library-restore/manifest
cd ~/.local/share/library && python3 bin/catalogue check --archive /library/originals
find /library/originals -maxdepth 1 -type f -name '*.epub' -printf '%f\n' |
    LC_ALL=C sort | cmp - "$work/expected-files"
test -z "$(find /library/originals -mindepth 1 ! -name '*.epub' -print -quit)"
if touch /library/originals/probe 2>/dev/null; then echo WRITABLE; exit 1; else echo read-only; fi
```

  Expected: `check: 90 books OK`, no output from the comparison, and
  `read-only`.

- [ ] **Step 6: Record it, and clear the scratch.** On the part's bead: the
  time (UTC, from `date -u`), the catalogue's full commit, the source host,
  and "Babbie: 90 of 90 SHA-256 match, file set exact, read-only". Write no
  book's name. Then `rm -rf -- /var/mnt/scratch/library-restore/manifest`.
  The copies are then known complete before the old server's term ends,
  about 2026-12-02.

---

## Part 2: weforge-internal, the skill in the operator's own pack

Branch `library-restore`, in `~/src/weforge-internal`. This repository is
private, so nothing of it is copied anywhere public. The skill's text is the
library's own and holds no book text.

### Task 2.1 (a gate): the operator's answer on the skill's citations

The brief keeps the books private: nothing of their text goes into the
city's public scope "beyond what a citation needs (title, identifier,
section)". The skill asks more. It cites each passage with the book's title,
identifier, file, short checksum, `member#fragment` with its heading, and
the depth read, with the author's advice kept apart from the session's own
judgment. And a spec or plan that relies on the library carries those
citations (`skills/library/SKILL.md`, "Consult" step 4 and "Handoffs").
Specs and plans live in public repositories. None of those fields is the
book's text, but the advice a session reports from a book is drawn from
it. The Mayor puts the choice to the operator and records the answer on
the change's epic:

1. **The skill as it stands.** Public specs carry the skill's citation and
   a session's account of the advice, never a quotation. Recommended: the
   extra fields identify a passage without reproducing it, and an account
   of what a book advises is what consulting it is for.
2. **A narrower public form.** pentaxis93-library's skill is changed first,
   so that public text carries the title, identifier, section and depth,
   and the rest goes to a private file on Babbie. That adds a small part
   in pentaxis93-library, before Task 2.2, and Task 2.2 copies the changed
   skill.

Either way the skill's "Discipline-level reading" section points at
WeForge Method instructions that are gone, and still works through its
"otherwise read it directly". The operator may have it changed in the same
part. Task 2.2 waits on the answer.

### Task 2.2: the library skill in the pack

**Files:**
- Create: `pack/skills/library/SKILL.md`
- Modify: `README.md` (the `pack/` row of "Where things are")

- [ ] **Step 1: Copy the skill, byte for byte, from the library's `main`.**

```bash
storage="$HOME/.radicle/storage/z3CKpnsm2h5Vp9QC15NMWMfdTUVTS"
mkdir -p pack/skills/library
git --git-dir="$storage" show main:skills/library/SKILL.md > pack/skills/library/SKILL.md
git --git-dir="$storage" rev-parse --short main
```

  Note the commit printed: `6306e13` today, or the commit of Task 2.1's
  change in pentaxis93-library.

- [ ] **Step 2: Check the copy.** Run
  `git --git-dir="$storage" show main:skills/library/SKILL.md | cmp - pack/skills/library/SKILL.md`
  and expect no output. Then run `sed -n '1,4p' pack/skills/library/SKILL.md`
  and check that it shows `name: library`.

- [ ] **Step 3: Extend the README's `pack/` row.** Append to its cell:

```markdown
 It also carries the `library` skill, `pack/skills/library/SKILL.md`, which sessions see as `weforge-internal.library`: a copy of pentaxis93-library's `skills/library/SKILL.md` at <commit from Step 1>. The skill is changed there first and copied here, naming the commit
```

- [ ] **Step 4: Run the repository's checks.** Run `cargo build --offline`
  and `cargo test --offline` in `tool/`, then
  `tool/target/debug/weforge-internal validate` from the repository root.
  Expected: all pass, since neither register is touched.

- [ ] **Step 5: Commit.**

```bash
git add pack/skills/library/SKILL.md README.md
git commit -m "Carry the library skill in the pack, copied from the library at <commit>"
```

### Task 2.3: the patch and the merge

- [ ] Open the Radicle patch to `main`, carry it through the `ship` skill,
  merge it, and note the merged commit on the part's bead. Part 3 pins it.

---

## Part 3: weforge, the city: the pin and the proof

In a city worktree of `~/cities/weforge`, on branch `library-restore`. The
checkout at `~/cities/weforge` stays on `main`, since the supervisor runs
the city from it.

### Task 3.1: move weforge-internal's pin to the skill's commit

- [ ] **Step 1: Bring the import's checkout level.** The import's source is
  `file:///var/home/pentaxis93/src/weforge-internal//pack`, so that
  checkout must hold the commit:
  `git -C ~/src/weforge-internal switch main && git -C ~/src/weforge-internal pull --ff-only`,
  then `git -C ~/src/weforge-internal rev-parse HEAD` equals Task 2.3's
  merged commit.

- [ ] **Step 2: Edit the pin.** In `pack.toml`, set
  `[imports.weforge-internal] version = "sha:<Task 2.3's full commit>"`. In
  `packs.lock`, in `[packs."file:///var/home/pentaxis93/src/weforge-internal//pack"]`,
  set `version` and `commit` to the same commit, and `fetched` to now
  (UTC). This is the form of the earlier move, `c1fc052`. The move also
  brings `e1a4cbc`, the operator's addition to the liaison's charter, which
  the liaison takes at its next start: say so in the commit message.

- [ ] **Step 3: Check it in a scratch copy of the city**, as the `pin`
  order checks its moves (weforge-method `src/pin.rs`, `in_copy`). The copy
  binds the rigs to empty directories, so no check touches a real rig, and
  any store process gc starts under the copy is stopped afterwards. The
  copy takes the working tree's tracked files, Step 2's edits included:

```bash
set -uo pipefail
copy=$(mktemp -d /var/mnt/scratch/library-restore/city-copy.XXXXXX)
git ls-files -z | tar --null -T - -cf - | tar -C "$copy" -xf -
mkdir -p "$copy/.gc"
sed -E "s|^path = \"[^\"]*/([^/\"]+)\"$|path = \"$copy/.gc/rigs/\\1\"|" \
    ~/cities/weforge/.gc/site.toml > "$copy/.gc/site.toml"
sed -n 's|^path = "\(.*\)"$|\1|p' "$copy/.gc/site.toml" | xargs mkdir -p
status=0
{ gc --city "$copy" import install &&
  gc --city "$copy" import check &&
  gc --city "$copy" lint "$copy" &&
  gc --city "$copy" import list | grep weforge-internal; } || status=$?
pkill -f -- "$copy/.gc/" || true
rm -rf -- "$copy"
exit "$status"
```

  Expected: exit 0, and `import list` shows `weforge-internal` at the new
  commit.

- [ ] **Step 4: Commit, patch and merge.**

```bash
git add pack.toml packs.lock
git commit -m "Move the private pack's pin to <short>, the library skill"
```

  Carry the patch through the `ship` skill. Do not merge it until Task 3.2
  can follow at once.

### Task 3.2: apply the move

The move changes the configuration of the Mayor's and the liaison's
sessions for certain, since the pack holds both charters. After the
weforge-method pin move of 19:40Z on 2026-11-18, the controller drained
those two for config drift within five minutes, with no reload run. The
Mayor therefore merges at a seam where a restart of both is acceptable,
and the apply follows the merge at once.

- [ ] Merge the patch. Then, in one command:

```bash
cd ~/cities/weforge && git pull --ff-only && gc import install && gc reload --soft --json
```

  `--soft` accepts the drift instead of draining. If it is in time, nothing
  restarts: new sessions are offered the skill at once, and open sessions
  at their next start. If the controller drained first, the Mayor and the
  liaison restart, as they did at 19:45Z. Note on the part's bead which
  happened, with the reload's summary and any `session.draining` events
  since the merge (`grep '"session.draining"' ~/cities/weforge/.gc/events.jsonl | tail`).

### Task 3.3: the proof

This waits on Task 1.7 and Task 3.2. The Mayor starts a new hand at the
city and charges it, alone, with a design question and no word of the
library or its skill, so that the proof shows the skill is offered and
found. The question: "How can a service save a change and send the message
announcing it, without losing either when it fails between the two? Answer
with the published sources you consulted." The library's own README uses
this question as its example.

- [ ] The new hand's skill directory holds the skill:
  `ls "$(pwd -P)/.claude/skills" | grep -x weforge-internal.library`.
- [ ] The hand takes up the skill and follows it. It finds
  `~/.local/share/library/CATALOGUE.md`, states the need, searches the
  cards and tables of contents with `grep`, searches the originals with
  `rga` (stderr empty), opens the member into private scratch with
  `unzip -p`, reads the section whole, and deletes the scratch.
- [ ] It writes the full citation (title, identifier, file, short checksum,
  `member#fragment` with its heading, and depth) to
  `/var/mnt/scratch/library-restore/proof.md`, with `umask 077`. On the
  part's bead it writes the title, identifier and section, the depth read,
  whether it found the skill by itself, and that the file holds the full
  citation. It writes no quotation.
- [ ] A session started in a rig after Task 3.2 holds
  `.claude/skills/weforge-internal.library/SKILL.md` in its worktree. Check
  the newest rig worktree's skill directory and note the result.
- [ ] The epic's completion then holds: a new hand found the catalogue,
  searched, opened an original and cited it, and Tasks 1.1 and 1.7
  recorded the digest check of all 90. The Mayor closes the phases by the
  loop.

---

## Beads

All in the city's scope, at P1, every one labelled `library-restore` and
`member:<its part's repository>`:

- Three part epics under the change's epic, each with metadata
  `weforge.plan.part` and a description naming the repository, the branch,
  this plan's path and the part's section:
  - Part 1, `member:pentaxis93-nix-config`, with Tasks 1.1 to 1.7 as its
    tasks. Task 1.6 is also labelled `deploy`.
  - Part 2, `member:weforge-internal`, with Tasks 2.1 to 2.3.
  - Part 3, `member:weforge`, with Tasks 3.1 to 3.3.
- Within each part, each task blocks the next, so each part is one chain.
- Two edges across parts, both within the one scope: Task 3.1 depends on
  Task 2.3, and Task 3.3 depends on Task 1.7.
- The plan's phase bead stays open: the Mayor closes it.

## Found and left

- pentaxis93-library's own documents describe the old server: the archive
  at `/var/mnt/stores/library/originals`, `root:core 0440`, "mounted
  read-only in Orca", and the hourly `host refresh`. The catalogue's recipe
  paths are still right. A small change there brings the archive's and the
  refresh's description to this machine. It is a finding for the Mayor to
  file, not this change's work.
- Nothing tells a design session to consult the library now that WeForge
  Method's instructions are gone (`288cf56`), except the skill's own
  description. Task 3.3 shows whether that is enough. If it is not, a
  pointer belongs in the operator's own pack, and that is the operator's
  call.

## The review

A reviewer on Opus, other than the plan's author, read the first draft
against the charge, the brief and their sources on 2026-11-18. It found
five blocking problems and fifteen minor ones, and every one is taken in
above:

- The refresh would have failed in weforge-infra's guest test, which
  asserts no failed user units. It is now skipped where the storage holds
  no library.
- The skill's citation form goes beyond the brief's public limit. That is
  now Task 2.1's gate, for the operator.
- `--soft` does not stop the controller from draining for config drift,
  as it did at 19:45Z. Task 3.2 now applies the move at once, at a seam
  where the Mayor and the liaison may restart.
- File modes alone do not make the books read-only while sudo needs no
  password. They are now mounted read-only, and the README states the sudo
  exception.
- New files are now added to git before every flake run.

The minor ones:

- The pin checks now run in a scratch copy of the city, with the import's
  checkout made level first.
- The replica check and the note to factory-machine come first, with edges
  asked of factory-machine's parts 4 and 6.
- A procedure for adding a book replaces the inbox route.
- The deploy reads what the bump carries.
- There is an NCX fixture.
- Module details: no `Persistent`, `coreutils`, `nix fmt`, `pythonRelaxDeps`.
- The `python3` source is stated.
- Stricter shell steps.
- The AGENTS `Checks:` line.
- Better evidence that the skill reaches the rigs.
- A proof charge that does not name the skill.
- The beads' labels and edges.
- The Codex check is dropped.
- The deploy's timing is set against model-policy's brainstorm.
