//! The reference's import: root takes into the archive exactly the files
//! the merged inventory names as kept, each verified against its digest.
//!
//! Root reads nothing the account controls by its own credentials: the
//! inventory and every source reach it through a [`Source`], which on the
//! machine runs as the account. Root only parses the inventory and hashes
//! the bytes it is given. A verified copy is made in root's staging,
//! made read-only, and linked into the archive with `link(2)`, which
//! refuses an existing name, so nothing in the archive is ever replaced.

use serde::Deserialize;
use sha2::{Digest, Sha256};
use std::fs::{self, File, OpenOptions};
use std::io::{self, Read, Write};
use std::os::unix::fs::{OpenOptionsExt, PermissionsExt};
use std::path::{Component, Path, PathBuf};

/// Where the archive's parts are, and the account's home, against which
/// the inventory's `~` is read.
pub struct Paths {
    pub originals: PathBuf,
    pub text: PathBuf,
    pub staging: PathBuf,
    pub incoming: PathBuf,
    pub home: PathBuf,
}

/// How root reads a path the account controls.
pub trait Source {
    fn open(&self, path: &Path) -> io::Result<Box<dyn Read>>;
}

/// What a run printed, one line each, and its exit status: 0 when every
/// file is done or unchanged, 1 on a failure, 3 on a refusal.
#[derive(Debug, Default)]
pub struct Report {
    pub lines: Vec<String>,
    pub status: u8,
}

impl Report {
    fn say(&mut self, line: String) {
        self.lines.push(line);
    }

    fn failed(&mut self, line: String) {
        self.say(line);
        if self.status == 0 {
            self.status = 1;
        }
    }

    fn refused(&mut self, line: String) {
        self.say(line);
        self.status = 3;
    }
}

#[derive(Deserialize)]
struct Inventory {
    download: String,
    files: Vec<Entry>,
}

#[derive(Deserialize)]
struct Entry {
    path: String,
    name: String,
    bytes: u64,
    sha256: String,
    kept: bool,
    text: Option<Text>,
}

#[derive(Deserialize)]
struct Text {
    sha256: String,
}

/// The most a kept text may hold. The inventory gives no text's size, and a
/// book's text is a few megabytes, so this only stops a source that never
/// ends from filling the archive's filesystem.
pub const TEXT_LIMIT: u64 = 256 * 1024 * 1024;

/// One file to take: where it comes from, its name in the archive's part,
/// the digest it must have and the most it may hold.
struct Item {
    from: PathBuf,
    part: PathBuf,
    name: String,
    sha256: String,
    limit: u64,
}

/// The inventory's name rule for a kept file: no `/`, control character
/// or backtick, no leading `.` or `-`, and a final `.pdf` in any case.
pub fn valid_name(name: &str) -> bool {
    name.len() > 4
        && name.is_char_boundary(name.len() - 4)
        && name[name.len() - 4..].eq_ignore_ascii_case(".pdf")
        && !name.starts_with(['.', '-'])
        && !name.chars().any(|c| c == '/' || c == '`' || c.is_control())
}

fn valid_digest(digest: &str) -> bool {
    digest.len() == 64
        && digest
            .bytes()
            .all(|b| matches!(b, b'0'..=b'9' | b'a'..=b'f'))
}

/// A path relative to the download: not absolute, no `..`, and its last
/// component the entry's name.
fn valid_path(path: &str, name: &str) -> bool {
    let path = Path::new(path);
    !path.as_os_str().is_empty()
        && path
            .components()
            .all(|c| matches!(c, Component::Normal(_) | Component::CurDir))
        && path.file_name().and_then(|n| n.to_str()) == Some(name)
}

/// The download's directory, with `~` the account's home.
fn download(text: &str, home: &Path) -> Option<PathBuf> {
    let path = if text == "~" {
        home.to_path_buf()
    } else if let Some(rest) = text.strip_prefix("~/") {
        home.join(rest)
    } else {
        PathBuf::from(text)
    };
    let normal = path
        .components()
        .all(|c| !matches!(c, Component::ParentDir));
    (path.is_absolute() && normal).then_some(path)
}

/// Every file the inventory names as kept, or why the inventory is
/// refused whole.
fn plan(inventory: &str, paths: &Paths) -> Result<Vec<Item>, String> {
    let inventory: Inventory =
        serde_json::from_str(inventory).map_err(|e| format!("the inventory: {e}"))?;
    let Some(download) = download(&inventory.download, &paths.home) else {
        return Err(format!("the download {:?}", inventory.download));
    };
    // Two names that differ only in their final `.pdf`'s case would share
    // one text's name, so it is the slugs that must differ.
    let mut slugs = std::collections::BTreeSet::new();
    let mut items = Vec::new();
    for entry in inventory.files.iter().filter(|e| e.kept) {
        if !valid_name(&entry.name) || !slugs.insert(&entry.name[..entry.name.len() - 4]) {
            return Err(format!("the name {:?}", entry.name));
        }
        if !valid_path(&entry.path, &entry.name) {
            return Err(format!("the path {:?}", entry.path));
        }
        if !valid_digest(&entry.sha256) {
            return Err(format!("the digest of {:?}", entry.name));
        }
        items.push(Item {
            from: download.join(&entry.path),
            part: paths.originals.clone(),
            name: entry.name.clone(),
            sha256: entry.sha256.clone(),
            limit: entry.bytes,
        });
        let Some(text) = entry.text.as_ref().filter(|t| !t.sha256.is_empty()) else {
            continue;
        };
        if !valid_digest(&text.sha256) {
            return Err(format!("the text's digest of {:?}", entry.name));
        }
        let slug = &entry.name[..entry.name.len() - 4];
        let name = format!("{slug}.txt");
        items.push(Item {
            from: paths.incoming.join(&name),
            part: paths.text.clone(),
            name,
            sha256: text.sha256.clone(),
            limit: TEXT_LIMIT,
        });
    }
    Ok(items)
}

fn hex(digest: &[u8]) -> String {
    digest.iter().map(|b| format!("{b:02x}")).collect()
}

/// The SHA-256 of what `reader` gives, copied into `out` when given.
fn hash(reader: &mut dyn Read, mut out: Option<&mut File>) -> io::Result<String> {
    let mut sha = Sha256::new();
    let mut buffer = vec![0; 1 << 16];
    loop {
        let n = match reader.read(&mut buffer) {
            Ok(0) => break,
            Ok(n) => n,
            Err(e) if e.kind() == io::ErrorKind::Interrupted => continue,
            Err(e) => return Err(e),
        };
        sha.update(&buffer[..n]);
        if let Some(out) = out.as_mut() {
            out.write_all(&buffer[..n])?;
        }
    }
    Ok(hex(&sha.finalize()))
}

/// What became of one file.
enum Outcome {
    Done,
    Unchanged,
    Failed(&'static str),
    Refused,
}

/// The archive's own file under `name`, if there is one: root's, so root
/// reads it itself.
fn present(dest: &Path) -> io::Result<Option<String>> {
    match fs::symlink_metadata(dest) {
        Err(e) if e.kind() == io::ErrorKind::NotFound => Ok(None),
        Err(e) => Err(e),
        Ok(meta) if !meta.is_file() => Ok(Some(String::new())),
        Ok(_) => Ok(Some(hash(&mut File::open(dest)?, None)?)),
    }
}

fn take(item: &Item, paths: &Paths, source: &dyn Source, owner: Option<(u32, u32)>) -> Outcome {
    let dest = item.part.join(&item.name);
    match present(&dest) {
        Ok(Some(digest)) if digest == item.sha256 => return Outcome::Unchanged,
        Ok(Some(_)) => return Outcome::Refused,
        Ok(None) => {}
        Err(_) => return Outcome::Failed("unreadable in the archive"),
    }
    let Ok(mut reader) = source.open(&item.from) else {
        return Outcome::Failed("unreadable");
    };
    let staged = paths
        .staging
        .join(format!("{}-{}", std::process::id(), item.name));
    let Ok(mut file) = OpenOptions::new()
        .write(true)
        .create_new(true)
        .mode(0o600)
        .open(&staged)
    else {
        return Outcome::Failed("not staged");
    };
    let outcome = (|| {
        // One byte past the limit is enough to fail the digest: a source
        // the account makes endless is never read to its end.
        let digest = match hash(&mut reader.by_ref().take(item.limit + 1), Some(&mut file)) {
            Ok(digest) => digest,
            Err(_) => return Outcome::Failed("unreadable"),
        };
        if digest != item.sha256 {
            return Outcome::Failed("digest");
        }
        let sealed = file.sync_all().and_then(|()| {
            if let Some((uid, gid)) = owner {
                std::os::unix::fs::fchown(&file, Some(uid), Some(gid))?;
            }
            file.set_permissions(fs::Permissions::from_mode(0o440))?;
            file.sync_all()
        });
        if sealed.is_err() {
            return Outcome::Failed("not sealed");
        }
        match fs::hard_link(&staged, &dest) {
            Ok(()) => Outcome::Done,
            Err(e) if e.kind() == io::ErrorKind::AlreadyExists => Outcome::Refused,
            Err(_) => Outcome::Failed("not linked"),
        }
    })();
    drop(file);
    let _ = fs::remove_file(&staged);
    outcome
}

/// Removes the regular files in `dir`, leaving anything else. Root lists
/// and unlinks names there but opens no file: `unlink` never follows a
/// link, and the account cannot replace `incoming` itself, whose parent is
/// root's.
fn empty(dir: &Path) -> io::Result<()> {
    for entry in fs::read_dir(dir)? {
        let entry = entry?;
        if entry.file_type()?.is_file() {
            fs::remove_file(entry.path())?;
        }
    }
    Ok(())
}

/// Takes every kept file the inventory names into the archive. `owner`,
/// when given, is the user and group each archived file is given.
pub fn run(
    paths: &Paths,
    inventory: &str,
    source: &dyn Source,
    owner: Option<(u32, u32)>,
) -> Report {
    let mut report = Report::default();
    // One import at a time. A run interrupted while it copied leaves its
    // copy in the staging, which only root writes, so the next run, holding
    // the lock, sweeps it away.
    let Ok(lock) = File::open(&paths.staging) else {
        report.failed("failed: staging unreadable".to_string());
        return report;
    };
    match lock.try_lock() {
        Ok(()) => {}
        Err(fs::TryLockError::WouldBlock) => {
            report.failed("failed: another import is running".to_string());
            return report;
        }
        Err(fs::TryLockError::Error(_)) => {
            report.failed("failed: staging not locked".to_string());
            return report;
        }
    }
    if empty(&paths.staging).is_err() {
        report.failed("failed: staging not swept".to_string());
        return report;
    }
    let items = match plan(inventory, paths) {
        Ok(items) => items,
        Err(why) => {
            report.refused(format!("refused: {why}"));
            return report;
        }
    };
    let mut all_in = true;
    for item in &items {
        match take(item, paths, source, owner) {
            Outcome::Done => report.say(format!("done: {}", item.name)),
            Outcome::Unchanged => report.say(format!("unchanged: {}", item.name)),
            Outcome::Failed(why) => {
                all_in = false;
                report.failed(format!("failed: {} {why}", item.name));
            }
            Outcome::Refused => {
                all_in = false;
                report.refused(format!("refused: {} present and different", item.name));
            }
        }
    }
    // incoming is emptied only once an inventory that keeps files has every
    // one of them in the archive, and the archive's links are on disk.
    if all_in && !items.is_empty() {
        let synced = [&paths.originals, &paths.text]
            .iter()
            .try_for_each(|dir| File::open(dir)?.sync_all());
        match synced.and_then(|()| empty(&paths.incoming)) {
            Ok(()) => report.say("done: incoming emptied".to_string()),
            Err(_) => report.failed("failed: incoming not emptied".to_string()),
        }
    }
    report
}
