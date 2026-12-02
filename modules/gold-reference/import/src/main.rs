//! `gold-reference-import`, which root runs once per arrival, after the
//! inventory is merged: it reads the inventory from the repository's main
//! in this node's storage and takes the kept files into the archive. Every
//! read of the account's files runs as the account.

use gold_reference_import::{Paths, Source, run};
use std::ffi::OsStr;
use std::fs;
use std::io::{self, Read};
use std::os::unix::fs::MetadataExt;
use std::path::{Path, PathBuf};
use std::process::{Child, ChildStdout, Command, Stdio, exit};

// The host's facts, which the package gives.
const RID: &str = env!("GOLD_REFERENCE_RID");
const ACCOUNT: &str = env!("GOLD_REFERENCE_ACCOUNT");
const GROUP: &str = env!("GOLD_REFERENCE_GROUP");
const ARCHIVE: &str = env!("GOLD_REFERENCE_ARCHIVE");
const RUNUSER: &str = env!("GOLD_REFERENCE_RUNUSER");
const GIT: &str = env!("GOLD_REFERENCE_GIT");
const CAT: &str = env!("GOLD_REFERENCE_CAT");

/// Starts `program` as the account, in `/`, with the account's home as
/// `HOME` and nothing else of root's or sudo's environment.
fn as_account(home: &Path, program: &str, args: &[&OsStr]) -> Command {
    let mut command = Command::new(RUNUSER);
    command
        .args(["-u", ACCOUNT, "--", program])
        .args(args)
        .env_clear()
        .env("HOME", home)
        .current_dir("/")
        .stdin(Stdio::null());
    command
}

/// The account's output, read to its end, or an error when it could not
/// read or its program failed.
struct AccountRead {
    child: Child,
    out: ChildStdout,
}

impl Read for AccountRead {
    fn read(&mut self, buffer: &mut [u8]) -> io::Result<usize> {
        let n = self.out.read(buffer)?;
        if n == 0 && !buffer.is_empty() && !self.child.wait()?.success() {
            return Err(io::Error::other("the account could not read it"));
        }
        Ok(n)
    }
}

impl Drop for AccountRead {
    fn drop(&mut self) {
        let _ = self.child.kill();
        let _ = self.child.wait();
    }
}

/// Opens each path as the account, by `cat`, so a link or a name the
/// account plants opens only what the account could read already.
struct AccountSource {
    home: PathBuf,
}

impl Source for AccountSource {
    fn open(&self, path: &Path) -> io::Result<Box<dyn Read>> {
        let mut child = as_account(&self.home, CAT, &["--".as_ref(), path.as_os_str()])
            .stdout(Stdio::piped())
            .stderr(Stdio::null())
            .spawn()?;
        let out = child.stdout.take().expect("piped");
        Ok(Box::new(AccountRead { child, out }))
    }
}

/// The account's own output, whole, or the reason it failed.
fn output(home: &Path, args: &[&OsStr]) -> Result<String, String> {
    let done = as_account(home, GIT, args)
        .output()
        .map_err(|e| format!("git: {e}"))?;
    if !done.status.success() {
        return Err(String::from_utf8_lossy(&done.stderr).trim().to_string());
    }
    String::from_utf8(done.stdout).map_err(|_| "git: not UTF-8".to_string())
}

/// A field of the line in `/etc/<file>` whose first field is `name`.
fn field(file: &str, name: &str, index: usize) -> Option<String> {
    let text = fs::read_to_string(Path::new("/etc").join(file)).ok()?;
    text.lines()
        .map(|line| line.split(':').collect::<Vec<_>>())
        .find(|fields| fields.first() == Some(&name))
        .and_then(|fields| fields.get(index).map(|f| f.to_string()))
}

fn fail(status: i32, message: &str) -> ! {
    eprintln!("gold-reference-import: {message}");
    exit(status);
}

fn main() {
    if std::env::args_os().len() > 1 {
        fail(2, "it takes no arguments");
    }
    // /proc/self belongs to the process's effective user.
    if fs::metadata("/proc/self").map(|m| m.uid()).ok() != Some(0) {
        fail(2, "run it as root");
    }
    let (Some(home), Some(gid)) = (
        field("passwd", ACCOUNT, 5),
        field("group", GROUP, 2).and_then(|g| g.parse::<u32>().ok()),
    ) else {
        fail(1, "the account or the group is missing");
    };
    let home = PathBuf::from(home);
    let storage = home.join(".radicle/storage").join(RID);
    let git_dir = format!("--git-dir={}", storage.display());
    let commit = match output(
        &home,
        &[
            git_dir.as_ref(),
            "rev-parse".as_ref(),
            "refs/heads/main".as_ref(),
        ],
    ) {
        Ok(out) if out.trim().len() == 40 && out.trim().bytes().all(|b| b.is_ascii_hexdigit()) => {
            out.trim().to_string()
        }
        Ok(out) => fail(1, &format!("main is {:?}", out.trim())),
        Err(why) => fail(1, &format!("main: {why}")),
    };
    println!("inventory: {commit}");
    let show = format!("{commit}:inventory.json");
    let inventory = match output(&home, &[git_dir.as_ref(), "show".as_ref(), show.as_ref()]) {
        Ok(inventory) => inventory,
        Err(why) => fail(1, &format!("inventory: {why}")),
    };
    let archive = Path::new(ARCHIVE);
    let paths = Paths {
        originals: archive.join("originals"),
        text: archive.join("text"),
        staging: archive.join(".staging"),
        incoming: archive.join("incoming"),
        home: home.clone(),
    };
    let report = run(&paths, &inventory, &AccountSource { home }, Some((0, gid)));
    for line in &report.lines {
        println!("{line}");
    }
    exit(report.status.into());
}
