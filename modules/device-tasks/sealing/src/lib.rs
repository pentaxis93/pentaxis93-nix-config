//! The sealing's program on weforge: the one program Oreb's sealing key
//! runs. It knows two words. `due` gives the name of the face that is
//! due; `send` takes one sealing's archive. It takes nothing else from
//! the device, and what it takes is held to an exact form.

use sha2::{Digest, Sha256};
use std::ffi::OsStr;
use std::fs::{self, File, OpenOptions};
use std::io::{self, Read, Seek, SeekFrom, Write};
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
    Answer {
        status: 0,
        out,
        err: "",
    }
}

pub fn refused(status: u8, err: &'static str) -> Answer {
    Answer {
        status,
        out: String::new(),
        err,
    }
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
        && stamp[..8]
            .iter()
            .chain(&stamp[9..15])
            .all(u8::is_ascii_digit)
}

/// Whether the file is one sealing's archive: regular files and
/// directories, all under one relative sitting folder, each whole, and
/// the archive's own end. No link, no device file, no absolute path and
/// no `..`: a session unpacks it.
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
    // Where the last entry's data, padded to its block, ends.
    let mut end = 0;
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
        end = (entry.raw_file_position() + size).div_ceil(512) * 512;
    }
    folder.is_some() && ends_whole(path, end)
}

/// Whether the file holds, from `end`, the archive's two closing zero
/// blocks and nothing after them but zeros, as a writer pads its last
/// record. An archive cut where one entry ends and the next would begin
/// lacks them, and so does not pass for a whole one.
fn ends_whole(path: &Path, end: u64) -> bool {
    let Ok(mut file) = File::open(path) else {
        return false;
    };
    if file.seek(SeekFrom::Start(end)).is_err() {
        return false;
    }
    let mut zeros = 0u64;
    let mut buffer = [0u8; 64 * 1024];
    loop {
        match file.read(&mut buffer) {
            Ok(0) => return zeros >= 1024,
            Ok(count) if buffer[..count].iter().all(|&b| b == 0) => zeros += count as u64,
            Err(error) if error.kind() == io::ErrorKind::Interrupted => {}
            _ => return false,
        }
    }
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
        return refused(
            7,
            "the input is not one sealing's archive; nothing is taken",
        );
    }
    // The host's side reads the archive through the task's group.
    let _ = fs::set_permissions(&taking, fs::Permissions::from_mode(0o640));

    let digest: String = hasher
        .finalize()
        .iter()
        .map(|b| format!("{b:02x}"))
        .collect();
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
