# library-restore Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Every design session in the weforge city is offered the operator's reference library again. A session can find the catalogue, search the cards, tables of contents and originals, open an original and cite it, as the library skill's workflow says.

**Architecture:** pentaxis93-nix-config places the library on this machine in one module of its own, `modules/library.nix`. The module holds the read-only archive at `/library/originals`, the reading tools, and a user timer that keeps `~/.local/share/library` at the catalogue's `main` from this machine's own Radicle storage. The originals are copied once from a workstation's verified replica and checked against all 90 of the catalogue's digests. weforge-internal's pack carries the `library` skill, and the city's pin of that pack moves to bring the skill to every session.

**Tech Stack:** NixOS modules and `systemd-tmpfiles`, a systemd user service and timer, `buildPythonApplication`, the NixOS VM test, Gas City packs (`gc import`, `gc reload`), Radicle storage read with plain `git`.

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
A public note may carry a citation's title, identifier and section, and
nothing more of a book. The full citation (file, checksum, member and
fragment) and any file listing of the originals stay on Babbie, in files
made with `umask 077`. The originals never enter the Nix store: the store
is world-readable, and its paths are copied to and from the build pool.

## What the survey found (2026-11-18, read-only)

- The library skill is pentaxis93-library's `skills/library/SKILL.md`
  (`rad:z3CKpnsm2h5Vp9QC15NMWMfdTUVTS`, `main` at `6306e13`). It reads
  `$HOME/.local/share/library/CATALOGUE.md` and searches
  `/library/originals`. WeForge Method's earlier copy of it left in
  weforge-method commit `f63261a` (ADR 0010), so that the environment
  installs the skill.
- On Babbie, `/library`, `~/.local/share/library` and `epub-utils` are all
  absent. `rga` (0.10.10, the qualified pin), `pandoc`, `rg` and `unzip` are
  on the system path from `modules/terminal.nix`. `python3` is on the
  supervisor's path only, so sessions have it and the login shell does not;
  the VM check asserts the second half.
- pentaxis93-library is a private repository with no allow-list. Its
  delegates are Babbie's, Mani's and Oreb's nodes, and its canonical `main`
  is at the top of this node's storage,
  `~/.radicle/storage/z3CKpnsm2h5Vp9QC15NMWMfdTUVTS` (`refs/heads/main`).
  Since the repository is private with no allow-list, only a delegate
  receives it.
- The catalogue's digests are the 90 SHA-256 rows of
  `docs/inventory.md`. `docs/replication.md` exports them to a manifest,
  and `bin/catalogue check --archive DIR` checks each card's file, size and
  hash. On a full archive it prints `check: 90 books OK`.
- Mani's and Oreb's `~/library/originals` each hold 90 EPUBs, 1.7 GB.
  Both are reachable now with this machine's key through the `mani` and
  `oreb` SSH aliases.
- Babbie's `/var` is the guest's dataset, with 19 GB free. Its backup
  (weforge-infra, `os/guest/babbie`) covers the home only, so a directory
  under `/var/lib` is not backed up. `/var/mnt/scratch` has 1.7 GB free, too
  little to stage the books there.
- A change to the guest's configuration restarts the guest
  (weforge-infra `docs/operations.md`). This change's deploy therefore
  restarts Babbie.
- Gas City materialises a pack's `skills/<name>/SKILL.md` as
  `<pack>.<name>` in each session's skill directory. A rig session's
  directory holds the skills of packs that only the city imports (`core.*`),
  so a skill in the city's `weforge-internal` import reaches the rigs too.
- The city pins `weforge-internal` in `pack.toml` and `packs.lock` at
  `4a5e58e`. The pack's `main` is one commit ahead, at `e1a4cbc`, which adds
  to the liaison's charter. Earlier moves of this pin were made by hand
  (`c1fc052`); the `pin` order moves only weforge-method's.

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
  is refreshed by a user unit, and the tools are system packages. Only
  adding a book to the archive needs root. Until factory-machine's part 4,
  a hand does it with sudo, which is why the copy here comes first. After
  part 4 it is `admin`'s, a person's act, by the procedure Task 1.6 records.
  After part 6 the machine's key no longer reaches the workstations, so a
  later copy comes in by the account's inbox (Tailscale file sharing), and
  `admin` publishes it.
- **The projects leaving.** pentaxis93-library is the factory's: the
  library, not a personal project. The refresh reads this node's storage,
  not the checkout at `~/src/pentaxis93-library`, so removing checkouts
  leaves it working. But the repository is private with no allow-list. If
  this node stopped being a delegate, as decision 14 has it do for personal
  projects, the node would lose the repository, and the refresh would fail
  loudly at its next run. Task 1.7 tells factory-machine so in its own epic.
  pentaxis93-library-originals, the retired transport of 19 books, is
  neither read nor needed here. Whether it stays on this machine is a
  question for the cleaning's list to the operator.

## Parts

Three parts, one repository each, every bead in the city's scope (none of
the three repositories is a rig). Each part is an epic under the change's
epic, labelled `library-restore` and `member:<repository>`, and its tasks
form one chain. Deploy tasks are labelled `deploy` too.

| Part | Repository | Tasks | Done when |
| --- | --- | --- | --- |
| 1 | pentaxis93-nix-config (`rad:z4CJuBukmtGdmNLCdVSGj5dRAWn5s`) | 1.1 to 1.7 | merged, deployed, the originals copied and checked, factory-machine told |
| 2 | weforge-internal (`~/src/weforge-internal`, private) | 2.1 to 2.2 | the skill merged to the pack's `main` |
| 3 | weforge, the city (`rad:zBHqhkM1cFioJbwsVithywp6wLVx`) | 3.1 to 3.3 | the pin moved and applied, and the proof run recorded |

Parts 1 and 2 can run at the same time. Part 3's Task 3.1 waits on Task 2.2,
and its proof (Task 3.3) waits on Task 1.6 too. That last edge crosses parts
but not scopes.

---

## Part 1: pentaxis93-nix-config, the library's place on this machine

Branch `library-restore`, from `main`. A hand the Mayor starts with
`gc weforge-method hand city library-restore --repo ~/src/pentaxis93-nix-config`.
Run one Nix command at a time, and check `free -m` before each VM build:
stop below 1 GiB available.

### Task 1.1: epub-utils, packaged, with a check of the reading tools

**Files:**
- Create: `modules/library/epub-utils.nix`
- Create: `modules/library/make-fixture.py`
- Create: `modules/library/check.nix`
- Modify: `flake.nix` (the `checks.x86_64-linux` set)
- Modify: `README.md` (the checks table, "eight checks" becomes "nine")

- [ ] **Step 1: Write the fixture maker.** The check builds a minimal
  EPUB 3 of its own, so that no private book reaches a check.
  `modules/library/make-fixture.py`:

```python
"""Write a minimal EPUB 3 to argv[1]: one chapter holding a known phrase."""
import sys
import zipfile

CONTAINER = """<?xml version="1.0"?>
<container version="1.0" xmlns="urn:oasis:names:tc:opendocument:xmlns:container">
  <rootfiles><rootfile full-path="OEBPS/content.opf" media-type="application/oebps-package+xml"/></rootfiles>
</container>
"""
OPF = """<?xml version="1.0" encoding="utf-8"?>
<package xmlns="http://www.idpf.org/2007/opf" version="3.0" unique-identifier="id">
  <metadata xmlns:dc="http://purl.org/dc/elements/1.1/">
    <dc:identifier id="id">urn:uuid:00000000-0000-4000-8000-000000000000</dc:identifier>
    <dc:title>Library Fixture</dc:title>
    <dc:language>en</dc:language>
    <meta property="dcterms:modified">2026-11-18T00:00:00Z</meta>
  </metadata>
  <manifest>
    <item id="nav" href="nav.xhtml" media-type="application/xhtml+xml" properties="nav"/>
    <item id="ch1" href="ch1.xhtml" media-type="application/xhtml+xml"/>
  </manifest>
  <spine><itemref idref="ch1"/></spine>
</package>
"""
NAV = """<?xml version="1.0" encoding="utf-8"?>
<html xmlns="http://www.w3.org/1999/xhtml" xmlns:epub="http://www.idpf.org/2007/ops">
<head><title>Contents</title></head>
<body><nav epub:type="toc"><ol><li><a href="ch1.xhtml#fixture">Fixture chapter</a></li></ol></nav></body>
</html>
"""
CHAPTER = """<?xml version="1.0" encoding="utf-8"?>
<html xmlns="http://www.w3.org/1999/xhtml">
<head><title>Fixture chapter</title></head>
<body><h1 id="fixture">Fixture chapter</h1><p>The outbox fixture phrase sits here.</p></body>
</html>
"""

with zipfile.ZipFile(sys.argv[1], "w") as book:
    book.writestr(zipfile.ZipInfo("mimetype"), "application/epub+zip", zipfile.ZIP_STORED)
    for name, text in [
        ("META-INF/container.xml", CONTAINER),
        ("OEBPS/content.opf", OPF),
        ("OEBPS/nav.xhtml", NAV),
        ("OEBPS/ch1.xhtml", CHAPTER),
    ]:
        book.writestr(name, text, zipfile.ZIP_DEFLATED)
```

- [ ] **Step 2: Write the check.** It uses the tools the catalogue's recipe
  runs, in the forms the recipe gives. `modules/library/check.nix`:

```nix
# The library's reading tools, run as the catalogue's recipe runs them, on a
# fixture EPUB the check makes itself: no private book reaches a check.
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
    python3 ${./make-fixture.py} "$TMPDIR/books/fixture.epub"
    cd "$TMPDIR/books"
    # epub-utils: --format raw, since --format plain prints nothing (CATALOGUE.md).
    epub-utils fixture.epub toc --format raw | grep -q 'ch1.xhtml#fixture'
    # rga finds the phrase in the EPUB itself, with nothing on stderr.
    rga --glob '*.epub' -l 'outbox fixture' . 2>"$TMPDIR/rga.err" | grep -qx './fixture.epub'
    test ! -s "$TMPDIR/rga.err"
    # The member opens as raw markup.
    unzip -p fixture.epub OEBPS/ch1.xhtml | grep -q 'outbox fixture phrase'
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
  Run: `tests/run --check library-tools`
  Expected: FAIL, evaluation error, `modules/library/epub-utils.nix` does not
  exist.

- [ ] **Step 5: Package epub-utils 0.1.0a1, the pin qualified against the
  collection.** Its metadata (read from the uv install on Mani) requires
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
  Run: `tests/run --check library-tools`
  Expected: FAIL with `hash mismatch in fixed-output derivation`, printing
  `got: sha256-…`. Put that value in `hash`. If the fetch fails with 404
  instead, the sdist is published as `epub-utils-0.1.0a1.tar.gz`: set
  `pname = "epub-utils"` in `fetchPypi` and run again. If the build then
  fails on its build backend, set `build-system` to the backend that the
  unpacked sdist's `pyproject.toml` names in `[build-system]`.

- [ ] **Step 7: Run it and see it pass.**
  Run: `tests/run --check library-tools`
  Expected: `tests/run: all passed`.

- [ ] **Step 8: Add the check to the README's table**, and change "eight
  checks" to "nine":

```markdown
| `library-tools` | The library's reading tools (`epub-utils`, `rga`, `unzip`) on a fixture EPUB the check makes |
```

- [ ] **Step 9: Commit.**

```bash
git add modules/library flake.nix README.md
git commit -m "Package epub-utils for the library, with a check of its reading tools"
```

### Task 1.2: the library module: archive, tools and the catalogue's copy

**Files:**
- Create: `modules/library.nix`
- Create: `modules/library/refresh-catalogue`
- Modify: `hosts/babbie/default.nix` (imports; `hosts/weforge` if the rename merged first)
- Modify: `checks/babbie.nix` (after the Radicle node's assertions, before the containers')

- [ ] **Step 1: Write the VM assertions first.** In `checks/babbie.nix`,
  after the line `babbie.succeed("test \"$(stat -c %a /var/home/pentaxis93/.radicle/config.json)\" = 644")`
  and the node's PID lines, add:

```python
    # The library: the read-only archive, the reading tools and the catalogue's copy.
    babbie.succeed("id -nG pentaxis93 | tr ' ' '\\n' | grep -qx library")
    babbie.succeed("test \"$(stat -c %U:%G:%a /var/lib/library)\" = root:library:750")
    babbie.succeed("test \"$(stat -c %U:%G:%a /var/lib/library/originals)\" = root:library:750")
    babbie.succeed("test \"$(stat -c %U:%G:%a /var/lib/library/.staging)\" = root:root:700")
    babbie.succeed("test \"$(readlink /library/originals)\" = /var/lib/library/originals")
    # python3 is on neither root's nor the login's path, so the store's runs the fixture maker.
    babbie.succeed("${pkgs.python3}/bin/python3 ${../modules/library/make-fixture.py} /var/lib/library/originals/fixture.epub")
    babbie.succeed("chown root:library /var/lib/library/originals/fixture.epub && chmod 0440 /var/lib/library/originals/fixture.epub")
    babbie.succeed("su - pentaxis93 -c 'unzip -p /library/originals/fixture.epub OEBPS/ch1.xhtml' | grep -q 'outbox fixture phrase'")
    babbie.succeed("su - pentaxis93 -c 'epub-utils /library/originals/fixture.epub toc --format raw' | grep -q 'ch1.xhtml#fixture'")
    babbie.succeed("su - pentaxis93 -c \"rga --glob '*.epub' -l 'outbox fixture' /library/originals\" | grep -qx /library/originals/fixture.epub")
    babbie.fail("su - pentaxis93 -c 'touch /library/originals/new.epub'")
    babbie.fail("su - pentaxis93 -c 'rm -f /library/originals/fixture.epub'")
    babbie.fail("su - pentaxis93 -c 'chmod u+w /library/originals/fixture.epub'")
    babbie.fail("su - pentaxis93 -c 'ls /var/lib/library/.staging'")
    babbie.succeed(as_user("systemctl --user is-active library-catalogue.timer"))
    # With no library in the node's storage the refresh fails, so a lost copy is seen.
    babbie.fail(as_user("systemctl --user start library-catalogue.service"))
    babbie.succeed("su - pentaxis93 -c " + shlex.quote(
        "set -e; s=$HOME/.radicle/storage/z3CKpnsm2h5Vp9QC15NMWMfdTUVTS; git init -q --bare \"$s\"; "
        + "w=$(mktemp -d); cd \"$w\"; git init -q -b main; echo fixture-catalogue > CATALOGUE.md; "
        + "git add CATALOGUE.md; git -c user.name=fixture -c user.email=fixture@invalid -c commit.gpgsign=false commit -qm fixture; "
        + "git push -q \"$s\" main"))
    babbie.succeed(as_user("systemctl --user start library-catalogue.service"))
    babbie.succeed("su - pentaxis93 -c 'grep -qx fixture-catalogue ~/.local/share/library/CATALOGUE.md'")
    babbie.succeed("test \"$(stat -c %a /var/home/pentaxis93/.local/share/library)\" = 700")
    # A second run converges on the same main, and a stray file is cleaned away.
    babbie.succeed("su - pentaxis93 -c 'touch ~/.local/share/library/stray'")
    babbie.succeed(as_user("systemctl --user start library-catalogue.service"))
    babbie.fail("test -e /var/home/pentaxis93/.local/share/library/stray")
```

- [ ] **Step 2: Run the VM check and see it fail.**
  Run: `free -m`, then `tests/run --check babbie`
  Expected: FAIL at `id -nG pentaxis93 … grep -qx library`.

- [ ] **Step 3: Write the refresh program.**
  `modules/library/refresh-catalogue` (the module substitutes `@rid@`):

```bash
# Keep ~/.local/share/library at the library's main, read from this node's
# own storage, so the copy needs no network and no checkout. The library is
# private, and the node holds it only while it is one of its delegates: when
# the storage has no main, fail, so that a lost copy shows as a failed unit.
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
# The originals are root's and readable by the group library alone, so the
# sessions read them and cannot change them; only root adds a book, by the
# archive procedure in pentaxis93-library's docs. They sit in the guest's /var,
# outside the home's backup and never in the Nix store. The catalogue is a
# copy of the library's main from this node's storage, refreshed hourly by the
# account's own unit. Nothing here needs root at run time, the account's
# wheel or kvm, or a checkout of the library.
{ pkgs, ... }:
let
  # pentaxis93-library, a private Radicle repository; its id is not a secret.
  rid = "z3CKpnsm2h5Vp9QC15NMWMfdTUVTS";
  epub-utils = pkgs.callPackage ./library/epub-utils.nix { };
  refresh = pkgs.writeShellApplication {
    name = "library-catalogue";
    runtimeInputs = [ pkgs.git ];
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
    "L+ /library/originals - - - - /var/lib/library/originals"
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
    unitConfig.ConditionUser = "pentaxis93";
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
      Persistent = true;
    };
  };
}
```

- [ ] **Step 5: Import it.** In `hosts/babbie/default.nix`, add
  `../../modules/library.nix` to `imports`, after
  `../../modules/gascity.nix`.

- [ ] **Step 6: Run the VM check and see it pass.**
  Run: `free -m`, then `tests/run --check babbie`
  Expected: `tests/run: all passed`. The existing assertion that `python3`
  is not on the login path still holds, since `epub-utils` is a wrapped
  application.

- [ ] **Step 7: Run the quick checks and the formatter.**
  Run: `tests/run --quick`
  Expected: `tests/run: all passed`.

- [ ] **Step 8: Commit.**

```bash
git add modules/library.nix modules/library/refresh-catalogue hosts/babbie/default.nix checks/babbie.nix
git commit -m "Place the library: its read-only archive, its tools and the catalogue's copy"
```

### Task 1.3: the README and agent guidance

**Files:**
- Modify: `README.md` (the module table, after the `modules/weforge-method.nix` row; a short section after the Gas City section)
- Modify: `AGENTS.md` (the paragraph that lists what Babbie imports)

- [ ] **Step 1: Add the module's row.**

```markdown
| `modules/library.nix`, `modules/library/` | The operator's reference library: the read-only archive at `/library/originals`, its reading tools and the hourly copy of its catalogue |
```

- [ ] **Step 2: Add the section.** Under a heading `## The library`:

```markdown
The operator's reference library is read by its skill, which the
operator's own pack carries. The skill reads the catalogue at
`~/.local/share/library/CATALOGUE.md` and searches the originals at
`/library/originals`. `library-catalogue.timer`, a unit of the account,
keeps that copy at the library's `main` each hour, reading from this
node's own storage, so the node must stay one of the private repository's
delegates. The unit fails when the storage has no `main`.

`/library/originals` links to `/var/lib/library/originals`: root's, readable
by the group `library`, which the account is in. Sessions read the books and
cannot change them. A book is added only by root, from the private staging
directory `/var/lib/library/.staging`, checked against the catalogue's
digests before it is published. The books are outside the home's backup and
never in the Nix store: the workstations' replicas are their recovery.
```

- [ ] **Step 3: Add `library` to AGENTS.md's list of Babbie's own imports:**
  "Babbie imports `common`, `server`, `builder`, `beads`, `gascity`,
  `library` and `weforge-method` …".

- [ ] **Step 4: Commit.**

```bash
git add README.md AGENTS.md
git commit -m "Say where the library lives on Babbie"
```

### Task 1.4: the patch, its review and the merge

- [ ] Run the full `tests/run` (VM included, `free -m` first) on the
  branch's head. Expected: `tests/run: all passed`.
- [ ] Open the Radicle patch to `main` and carry it through the `ship`
  skill: reshape, review, merge. Note the merged commit on the part's
  bead.

### Task 1.5 (`deploy`): weforge-infra's input, and the deploy that restarts Babbie

This deploy changes the guest's configuration, so it **restarts Babbie**,
and the city's sessions stop with it. The Mayor runs it at a seam it picks,
letting the builds under way publish first. Until factory-machine's door
lands, the route is today's: from Oreb or Mani, since deploy-guard refuses
it inside the guest. Once the door is live, the route is the door's
`deploy-restart`.

- [ ] In weforge-infra, move the `pentaxis93-nix-config` input's `rev` to
  Task 1.4's merged commit, then
  `bin/nix flake lock --update-input pentaxis93-nix-config`, then
  `tests/run --check guest-babbie`. Merge it by weforge-infra's own
  procedure.
- [ ] The Mayor deploys `.#metal-1` from a workstation on the merged
  commit, by weforge-infra's `docs/operations.md`, and announces the window
  by mail first.
- [ ] Read back on Babbie, as the account:
  `id -nG | tr ' ' '\n' | grep -x library`;
  `stat -c %U:%G:%a /var/lib/library/originals` prints
  `root:library:750`; `readlink /library/originals`;
  `command -v epub-utils rga pandoc rg unzip`;
  `systemctl --user start library-catalogue.service`, after which
  `journalctl --user -u library-catalogue -n 3` shows
  `library-catalogue: at 6306e13` (or `main`'s later head); and
  `test -f ~/.local/share/library/CATALOGUE.md`. Note the readings on the
  part's bead.

### Task 1.6: the originals, checked on both replicas, copied, and checked again

Run on Babbie by a hand with sudo, after Task 1.5 and before
factory-machine's part 4 removes the account's sudo. After part 4, `admin`
runs Step 4 onward, by the operator's act. No book's name or text goes into
a bead, mail or commit: the record is counts, times and the catalogue's
commit.

- [ ] **Step 1: The manifest, from the catalogue's copy.** This is
  `docs/replication.md`'s export, written to private scratch:

```bash
umask 077
work=$(mktemp -d /var/mnt/scratch/library-restore/manifest.XXXXXX)
cd ~/.local/share/library
python3 - "$work/SHA256SUMS" <<'PY'
from pathlib import Path
import re
import sys

rows = re.findall(
    r'^\| `([^`]+\.epub)` \|.*?`([a-f0-9]{64})` \|$',
    Path('docs/inventory.md').read_text(), re.M,
)
assert rows and len({name for name, _ in rows}) == len(rows)
Path(sys.argv[1]).write_text(''.join(f'{digest}  {name}\n' for name, digest in rows))
print(f'{len(rows)} books in the manifest')
PY
cut -c67- "$work/SHA256SUMS" | LC_ALL=C sort > "$work/expected-files"
git rev-parse --short HEAD
```

  Expected: `90 books in the manifest`, and the catalogue's commit, which
  the record names.

- [ ] **Step 2: Check both replicas in place, read-only.** For each of `mani`
  and `oreb`:

```bash
ssh -o BatchMode=yes "$host" 'cd ~/library/originals && sha256sum -c --quiet -' < "$work/SHA256SUMS"
ssh -o BatchMode=yes "$host" 'cd ~/library/originals && find . -maxdepth 1 -type f -name "*.epub" -printf "%f\n"' |
  LC_ALL=C sort | cmp - "$work/expected-files"
```

  Expected for each host: no output and exit 0 from both commands, which
  means 90 of 90 hashes match and the file set is exactly the manifest's.
  Use a replica that passes as the source; Mani is the first choice. If
  Oreb's Tailscale SSH asks for a browser check, it is the operator's act:
  ask through the Mayor, or record Oreb as not checked.

- [ ] **Step 3: Stage the copy in the archive's private staging.**

```bash
stage=$(sudo mktemp -d /var/lib/library/.staging/attempt.XXXXXX)
ssh -o BatchMode=yes mani 'cd ~/library/originals && tar -cf - -- *.epub' |
  sudo tar -C "$stage" -xf - --no-same-owner --no-same-permissions
```

- [ ] **Step 4: Check the staged files before anything is published.**

```bash
sudo sh -c "cd '$stage' && sha256sum -c --quiet '$work/SHA256SUMS'"
sudo find "$stage" -maxdepth 1 -type f -name '*.epub' -printf '%f\n' |
  LC_ALL=C sort | cmp - "$work/expected-files"
test -z "$(sudo find "$stage" -mindepth 1 ! -name '*.epub' -print -quit)"
```

  Expected: no output, exit 0. On any mismatch, stop, remove only this
  attempt's stage, and retry from Step 3. Never change an expected digest.

- [ ] **Step 5: Publish with no-replace hard links** (staging and the
  archive share the filesystem):

```bash
# The stage is root's 0700, so the account's shell cannot expand a glob in it.
sudo find "$stage" -maxdepth 1 -type f -name '*.epub' -exec chown root:library {} +
sudo find "$stage" -maxdepth 1 -type f -name '*.epub' -exec chmod 0440 {} +
while IFS= read -r book; do
    dest=/var/lib/library/originals/$book
    if sudo test -e "$dest"; then
        sudo cmp -- "$stage/$book" "$dest"
    else
        sudo ln -- "$stage/$book" "$dest"
    fi
done < "$work/expected-files"
sudo rm -rf -- "$stage"
```

- [ ] **Step 6: Check the archive as the account, the way the sessions read it.**

```bash
cd ~/.local/share/library && python3 bin/catalogue check --archive /library/originals
find -L /library/originals -maxdepth 1 -type f -name '*.epub' -printf '%f\n' |
  LC_ALL=C sort | cmp - "$work/expected-files"
test -z "$(find -L /library/originals -mindepth 1 ! -name '*.epub' -print -quit)"
touch /library/originals/probe 2>/dev/null && echo WRITABLE || echo read-only
rm -rf -- "$work"
```

  Expected: `check: 90 books OK`, no output from the comparison, and
  `read-only`.

- [ ] **Step 7: Record it.** On the part's bead: the date and time (UTC,
  from `date -u`), the catalogue's commit, and for each of Mani, Oreb and
  Babbie "90 of 90 SHA-256 match, file set exact", or what failed. Write no
  book's name. The copy is then known complete before the old server's
  term ends, about 2026-12-02.

### Task 1.7: tell factory-machine what the library needs

- [ ] Comment on factory-machine's epic in the city's scope, in these
  words:

```text
library-restore, for factory-machine's cleaning and lockdown: pentaxis93-library is the factory's, not a personal project. It is private with no allow-list, and Babbie's library-catalogue unit reads it from this node's storage, so this node stays one of its delegates when the node leaves the personal projects' delegations (decision 14); a node that leaves would lose the repository and the unit would fail. The archive at /var/lib/library is root's and read through the group library, which modules/library.nix declares apart from common.nix's groups. Adding a book is root's: after part 4 it is admin's, and after part 6 a book arrives through the account's inbox. The rename moves modules/library.nix's import with the host directory, and no path names the host.
```

- [ ] Note on this part's bead that the comment is made.

---

## Part 2: weforge-internal, the skill in the operator's own pack

Branch `library-restore`, in `~/src/weforge-internal`. This repository is
private, so nothing of it is copied anywhere public. The skill text is the
library's own and holds no book text.

### Task 2.1: the library skill in the pack

**Files:**
- Create: `pack/skills/library/SKILL.md`
- Modify: `README.md` (the `pack/` row of "Where things are")

- [ ] **Step 1: Copy the skill, byte for byte, from the library's `main`.**

```bash
mkdir -p pack/skills/library
git --git-dir="$HOME/.radicle/storage/z3CKpnsm2h5Vp9QC15NMWMfdTUVTS" show main:skills/library/SKILL.md > pack/skills/library/SKILL.md
git --git-dir="$HOME/.radicle/storage/z3CKpnsm2h5Vp9QC15NMWMfdTUVTS" rev-parse --short main
```

  Note the commit printed: `6306e13` today.

- [ ] **Step 2: Check the copy.** Run
  `git --git-dir="$HOME/.radicle/storage/z3CKpnsm2h5Vp9QC15NMWMfdTUVTS" show main:skills/library/SKILL.md | cmp - pack/skills/library/SKILL.md`
  and expect no output. Then run
  `sed -n '1,4p' pack/skills/library/SKILL.md` and check that it shows
  `name: library`.

- [ ] **Step 3: Extend the README's `pack/` row.** Append to its cell:

```markdown
 It also carries the `library` skill, `pack/skills/library/SKILL.md`, which sessions see as `weforge-internal.library`: a copy of pentaxis93-library's `skills/library/SKILL.md` at `6306e13`. The skill is changed there first and copied here, with the commit named
```

- [ ] **Step 4: Run the repository's checks.** Run
  `cargo test --offline` in `tool/`, and
  `tool/target/debug/weforge-internal validate`. Expected: both pass, since
  neither register is touched.

- [ ] **Step 5: Commit.**

```bash
git add pack/skills/library/SKILL.md README.md
git commit -m "Carry the library skill in the pack, copied from the library at 6306e13"
```

### Task 2.2: the patch and the merge

- [ ] Open the Radicle patch to `main`, carry it through the `ship` skill,
  merge it, and note the merged commit on the part's bead. Part 3 pins it.

---

## Part 3: weforge, the city, the pin and the proof

In a city worktree of `~/cities/weforge`, on branch `library-restore`. The
checkout at `~/cities/weforge` stays on `main`.

### Task 3.1: move weforge-internal's pin to the skill's commit

- [ ] **Step 1: Edit the pin.** In `pack.toml`, set
  `[imports.weforge-internal] version = "sha:<Task 2.2's full commit>"`. In
  `packs.lock`, in `[packs."file:///var/home/pentaxis93/src/weforge-internal//pack"]`,
  set `version` and `commit` to the same commit, and `fetched` to now (UTC).
  This is the form of the earlier move, `c1fc052`. The move also brings
  `e1a4cbc`, the operator's addition to the liaison's charter, which the
  liaison takes at its next start: say so in the commit message.
- [ ] **Step 2: Check it.** Run `gc import install`, `gc import check` and
  `gc lint .`. Expected: all pass. Then check that the skill resolves:
  `gc import list` names `weforge-internal` at the new commit.
- [ ] **Step 3: Commit, patch and merge.**

```bash
git add pack.toml packs.lock
git commit -m "Move the private pack's pin to <short>, the library skill"
```

  Carry the patch through the `ship` skill and merge it. Then pull `main`
  in `~/cities/weforge`.

### Task 3.2: apply the move without restarting the city

- [ ] In `~/cities/weforge`, run `gc import install`, then
  `gc reload --soft --json`. A plain `gc reload` drains every open session
  whose configuration hash the new pack changes, which here is likely every
  session, the Mayor and the liaison included. `--soft` accepts that drift
  instead, so nothing restarts. New sessions are offered the skill at once,
  and open sessions at their next start. Note the reload's summary (how
  many sessions drifted) on the part's bead.

### Task 3.3: the proof

The proof waits on Task 1.6 and Task 3.2. The Mayor starts a new hand at the
city and charges it, alone, with this question: "How can a service save a
change and send the message announcing it without losing either?" The
library's README names that question as its own example.

- [ ] The new hand's skill directory holds the skill:
  `ls "$(pwd -P)/.claude/skills" | grep -x weforge-internal.library`.
- [ ] The hand follows the skill. It finds
  `~/.local/share/library/CATALOGUE.md`, states the need, searches the
  cards and tables of contents with `grep`, searches the originals with
  `rga` (stderr empty), opens the member into private scratch with
  `unzip -p`, reads the section whole and deletes the scratch.
- [ ] It writes the full citation (title, identifier, file, short checksum,
  `member#fragment` with its heading, and depth) to
  `/var/mnt/scratch/library-restore/proof.md`, with `umask 077`. On the
  part's bead it writes the title, identifier and section, the depth read,
  and that the path held the full citation. It writes no quotation.
- [ ] A session started in a rig after Task 3.2 holds
  `.claude/skills/weforge-internal.library/SKILL.md` in its worktree.
  Check the newest rig worktree's skill directory and note the check. If
  the city materialises skills for Codex sessions, check one of those too
  and note what was found.
- [ ] The Mayor closes the change's phases by the loop. The epic's
  completion holds: a new hand found the catalogue, searched it, opened an
  original and cited it, and Task 1.6 recorded the digest check of all 90.

---

## Beads

All in the city's scope, at P1, each labelled `library-restore`:

- Three part epics under the change's epic, each with metadata
  `weforge.plan.part`, and each with a description naming the repository,
  the branch, this plan's path and the part's section:
  - Part 1, `member:pentaxis93-nix-config`, with Tasks 1.1 to 1.7 as its
    tasks. Task 1.5 is also labelled `deploy`.
  - Part 2, `member:weforge-internal`, with Tasks 2.1 and 2.2.
  - Part 3, `member:weforge`, with Tasks 3.1 to 3.3.
- Within each part, each task blocks the next, so each part is one chain.
- One edge across parts, within the one scope: Task 3.1 depends on
  Task 2.2, and Task 3.3 depends on Task 1.6.
- The plan's phase bead stays open: the Mayor closes it.

## Found and left

- pentaxis93-library's own documents describe the old server: the archive
  at `/var/mnt/stores/library/originals`, `root:core 0440`, "mounted
  read-only in Orca", and the hourly `host refresh`. The catalogue's recipe
  paths are still right. A small change there brings the archive's and the
  refresh's description to this machine. It is a finding for the Mayor to
  file, and not this change's work.
