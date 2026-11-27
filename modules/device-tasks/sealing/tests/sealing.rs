use sealing::{Answer, MAX_BYTES, due, send, stamp, valid_name};
use sha2::{Digest, Sha256};
use std::fs;
use std::io::{self, Read};
use std::path::{Path, PathBuf};
use std::time::{SystemTime, UNIX_EPOCH};
use tar::{Builder, EntryType, Header};

/// 2026-11-27T15:08:00Z.
const CLOCK: u64 = 1_795_792_080;
const FOLDER: &str = "sitting-20261127T150800Z";

/// A temporary exchange directory with its two folders.
struct Exchange {
    _temp: tempfile::TempDir,
    root: PathBuf,
}

impl Exchange {
    fn new() -> Self {
        let temp = tempfile::tempdir().unwrap();
        let root = temp.path().to_path_buf();
        fs::create_dir(root.join("out")).unwrap();
        fs::create_dir(root.join("in")).unwrap();
        Exchange { _temp: temp, root }
    }

    fn due(&self, text: &[u8]) -> Answer {
        fs::write(self.root.join("out/due"), text).unwrap();
        due(&self.root)
    }

    fn send(&self, bytes: &[u8], seconds: u64, unique: &str) -> Answer {
        send(&self.root, &mut &bytes[..], seconds, unique)
    }

    fn inward(&self) -> PathBuf {
        self.root.join("in")
    }

    /// The names in the inward folder, sorted.
    fn names(&self) -> Vec<String> {
        let mut names: Vec<String> = fs::read_dir(self.inward())
            .unwrap()
            .map(|entry| entry.unwrap().file_name().into_string().unwrap())
            .collect();
        names.sort();
        names
    }
}

fn hex(bytes: &[u8]) -> String {
    Sha256::digest(bytes)
        .iter()
        .map(|b| format!("{b:02x}"))
        .collect()
}

/// A tar of the given regular files, built by the `tar` crate.
fn archive(files: &[(&str, &[u8])]) -> Vec<u8> {
    let mut builder = Builder::new(Vec::new());
    for (path, data) in files {
        let mut header = Header::new_gnu();
        header.set_size(data.len() as u64);
        header.set_mode(0o644);
        header.set_entry_type(EntryType::Regular);
        builder.append_data(&mut header, path, *data).unwrap();
    }
    builder.into_inner().unwrap()
}

/// A good sealing's archive whose log holds `log`.
fn sealing(log: &str) -> Vec<u8> {
    archive(&[
        (&format!("{FOLDER}/log.txt"), log.as_bytes()),
        (
            &format!("{FOLDER}/packages/tide-basin.apk"),
            b"PK\x03\x04 a face",
        ),
    ])
}

/// A tar of one entry of `kind` at `path` that links to `target`.
fn special(kind: EntryType, path: &str, target: &str) -> Vec<u8> {
    let mut builder = Builder::new(Vec::new());
    let mut header = Header::new_gnu();
    header.set_size(0);
    header.set_mode(0o644);
    header.set_entry_type(kind);
    if !target.is_empty() {
        header.set_link_name(target).unwrap();
    }
    builder.append_data(&mut header, path, io::empty()).unwrap();
    builder.into_inner().unwrap()
}

/// A tar of one regular file whose header is written byte by byte, for
/// names the crate's `Builder` refuses: the name in the first 100 bytes,
/// the type flag, the size and the checksum.
fn raw(name: &str, data: &[u8]) -> Vec<u8> {
    let mut header = [0u8; 512];
    header[..name.len()].copy_from_slice(name.as_bytes());
    header[100..108].copy_from_slice(b"0000644\0");
    header[108..116].copy_from_slice(b"0000000\0");
    header[116..124].copy_from_slice(b"0000000\0");
    header[124..136].copy_from_slice(format!("{:011o}\0", data.len()).as_bytes());
    header[136..148].copy_from_slice(b"00000000000\0");
    header[156] = b'0';
    header[257..265].copy_from_slice(b"ustar\x0000");
    header[148..156].fill(b' ');
    let sum: u32 = header.iter().map(|&b| u32::from(b)).sum();
    header[148..156].copy_from_slice(format!("{sum:06o}\0 ").as_bytes());
    let mut bytes = header.to_vec();
    bytes.extend_from_slice(data);
    bytes.resize(bytes.len().div_ceil(512) * 512, 0);
    bytes.extend_from_slice(&[0u8; 1024]);
    bytes
}

fn now() -> u64 {
    SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap()
        .as_secs()
}

fn assert_refused(answer: &Answer, status: u8) {
    assert_eq!(answer.status, status, "{answer:?}");
    assert_eq!(answer.out, "", "{answer:?}");
}

#[test]
fn the_names_rule_holds_its_vectors() {
    let long = "a".repeat(65);
    let vectors: &[(&str, bool)] = &[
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
        (&long, false),
    ];
    for (name, valid) in vectors {
        assert_eq!(valid_name(name), *valid, "{name:?}");
    }
}

#[test]
fn no_due_file_is_status_three_and_silent() {
    let exchange = Exchange::new();
    let answer = due(&exchange.root);
    assert_refused(&answer, 3);
}

#[test]
fn a_due_name_is_printed_with_a_newline() {
    let exchange = Exchange::new();
    let answer = exchange.due(b"Salt & Void\n");
    assert_eq!(answer.status, 0, "{answer:?}");
    assert_eq!(answer.out, "Salt & Void\n");
}

#[test]
fn a_due_name_out_of_form_is_refused() {
    let exchange = Exchange::new();
    let long = "a".repeat(600);
    for text in [&b"a/b\n"[..], b"-rf\n", b"two\nlines\n", long.as_bytes()] {
        assert_refused(&exchange.due(text), 4);
    }
}

#[test]
fn an_archive_is_taken_and_its_sum_printed() {
    let exchange = Exchange::new();
    let bytes = sealing("a log");
    let digest = hex(&bytes);
    let answer = exchange.send(&bytes, CLOCK, "one");
    assert_eq!(answer.status, 0, "{answer:?}");
    assert_eq!(answer.out, format!("sha256 {digest}\n"));
    let name = format!("sealing-20261127T150800Z-{}.tar", &digest[..12]);
    assert_eq!(exchange.names(), std::slice::from_ref(&name));
    assert_eq!(fs::read(exchange.inward().join(name)).unwrap(), bytes);
}

#[test]
fn the_stamp_is_utc_from_the_clock() {
    assert_eq!(stamp(CLOCK), "20261127T150800Z");
    assert_eq!(stamp(0), "19700101T000000Z");
}

#[test]
fn two_sends_do_not_collide_and_replace_nothing() {
    let exchange = Exchange::new();
    let (first, second) = (sealing("first"), sealing("second"));
    assert_eq!(exchange.send(&first, CLOCK, "one").status, 0);
    assert_eq!(exchange.send(&second, CLOCK, "two").status, 0);
    let names = exchange.names();
    assert_eq!(names.len(), 2, "{names:?}");
    for bytes in [first, second] {
        let name = format!("sealing-20261127T150800Z-{}.tar", &hex(&bytes)[..12]);
        assert_eq!(fs::read(exchange.inward().join(name)).unwrap(), bytes);
    }
}

#[test]
fn the_same_archive_twice_is_one_file() {
    let exchange = Exchange::new();
    let bytes = sealing("once");
    assert_eq!(exchange.send(&bytes, CLOCK, "one").status, 0);
    assert_eq!(exchange.send(&bytes, CLOCK, "two").status, 0);
    assert_eq!(exchange.names().len(), 1);
}

#[test]
fn a_ninth_archive_is_refused() {
    let exchange = Exchange::new();
    for n in 0..8 {
        fs::write(exchange.inward().join(format!("sealing-{n}.tar")), b"").unwrap();
    }
    assert_refused(&exchange.send(&sealing("ninth"), now(), "nine"), 5);
    let names = exchange.names();
    assert_eq!(names.len(), 8, "{names:?}");
    assert!(names.iter().all(|name| !name.starts_with(".taking-")));
}

#[test]
fn an_archive_over_the_limit_is_refused() {
    let exchange = Exchange::new();
    let mut input = io::repeat(0).take(MAX_BYTES + 1);
    assert_refused(&send(&exchange.root, &mut input, CLOCK, "big"), 6);
    assert!(exchange.names().is_empty());
}

#[test]
fn an_archive_with_a_symbolic_link_is_refused() {
    let exchange = Exchange::new();
    let bytes = special(EntryType::Symlink, &format!("{FOLDER}/link"), "/etc/passwd");
    assert_refused(&exchange.send(&bytes, CLOCK, "link"), 7);
    assert!(exchange.names().is_empty());
}

#[test]
fn an_archive_with_a_hard_link_is_refused() {
    let exchange = Exchange::new();
    let bytes = special(EntryType::Link, &format!("{FOLDER}/link"), "/etc/passwd");
    assert_refused(&exchange.send(&bytes, CLOCK, "link"), 7);
}

#[test]
fn an_archive_with_a_device_file_is_refused() {
    let exchange = Exchange::new();
    let bytes = special(EntryType::Char, &format!("{FOLDER}/null"), "");
    assert_refused(&exchange.send(&bytes, CLOCK, "device"), 7);
}

#[test]
fn an_archive_with_an_absolute_path_is_refused() {
    let exchange = Exchange::new();
    assert_refused(&exchange.send(&raw("/etc/x", b"x"), CLOCK, "absolute"), 7);
}

#[test]
fn an_archive_that_climbs_is_refused() {
    let exchange = Exchange::new();
    // The header written by hand is read as any tar's: the same header with
    // a name in form is taken.
    let fine = raw(&format!("{FOLDER}/x"), b"x");
    assert_eq!(exchange.send(&fine, CLOCK, "fine").status, 0);
    let climbs = raw(&format!("{FOLDER}/../x"), b"x");
    assert_refused(&exchange.send(&climbs, CLOCK, "climbs"), 7);
    assert_eq!(exchange.names().len(), 1);
}

#[test]
fn an_archive_of_two_folders_is_refused() {
    let exchange = Exchange::new();
    let bytes = archive(&[
        (&format!("{FOLDER}/log.txt"), b"log"),
        ("sitting-20261127T150801Z/log.txt", b"log"),
    ]);
    assert_refused(&exchange.send(&bytes, CLOCK, "two"), 7);
}

#[test]
fn a_folder_not_a_sittings_is_refused() {
    let exchange = Exchange::new();
    let bytes = archive(&[("other/log.txt", b"log")]);
    assert_refused(&exchange.send(&bytes, CLOCK, "other"), 7);
}

#[test]
fn input_that_is_no_archive_is_refused() {
    let exchange = Exchange::new();
    assert_refused(&exchange.send(b"hello", CLOCK, "hello"), 7);
    assert_refused(&exchange.send(b"", CLOCK, "empty"), 7);
    assert!(exchange.names().is_empty());
}

#[test]
fn an_archive_with_a_pax_header_is_refused() {
    let exchange = Exchange::new();
    let record = "20 path=/etc/passwd\n";
    let mut builder = Builder::new(Vec::new());
    let mut pax = Header::new_ustar();
    pax.set_entry_type(EntryType::XHeader);
    pax.set_size(record.len() as u64);
    pax.set_mode(0o644);
    builder
        .append_data(&mut pax, format!("{FOLDER}/PaxHeader"), record.as_bytes())
        .unwrap();
    let mut file = Header::new_ustar();
    file.set_size(3);
    file.set_mode(0o644);
    builder
        .append_data(&mut file, format!("{FOLDER}/log.txt"), &b"log"[..])
        .unwrap();
    let bytes = builder.into_inner().unwrap();
    assert_refused(&exchange.send(&bytes, CLOCK, "pax"), 7);
}

#[test]
fn an_archive_with_a_gnu_long_name_is_refused() {
    let exchange = Exchange::new();
    // A GNU header takes 100 bytes of name; the `Builder` writes a longer
    // one as a long-name entry before the file's own.
    let long = format!("{FOLDER}/{}", "a".repeat(120));
    let bytes = archive(&[(&long, b"log")]);
    assert_refused(&exchange.send(&bytes, CLOCK, "long"), 7);
}

#[test]
fn an_archive_cut_short_is_refused() {
    let exchange = Exchange::new();
    let big = vec![7u8; 4096];
    let mut bytes = archive(&[
        (&format!("{FOLDER}/log.txt"), b"log"),
        (&format!("{FOLDER}/big"), &big),
    ]);
    // The last file's bytes end where the two closing blocks begin.
    let end = bytes.len() - 1024;
    bytes.truncate(end - 2048);
    assert_refused(&exchange.send(&bytes, CLOCK, "cut"), 7);
    assert!(exchange.names().is_empty());
}

#[test]
fn an_archive_cut_at_an_entry_boundary_is_refused() {
    let whole = sealing("a log");
    // Without its two closing blocks, or with one of them, the archive
    // may be one whose last entries never arrived.
    for cut in [1024, 512] {
        let exchange = Exchange::new();
        let bytes = &whole[..whole.len() - cut];
        assert_refused(&exchange.send(bytes, CLOCK, "cut"), 7);
        assert!(exchange.names().is_empty());
    }
}

#[test]
fn an_archive_with_bytes_after_its_end_is_refused() {
    let exchange = Exchange::new();
    let mut bytes = sealing("a log");
    bytes.extend_from_slice(b"more");
    assert_refused(&exchange.send(&bytes, CLOCK, "more"), 7);
    assert!(exchange.names().is_empty());
}

#[test]
fn an_archive_padded_with_zeros_to_its_record_is_taken() {
    // GNU tar pads an archive with zeros to a record of 10240 bytes.
    let exchange = Exchange::new();
    let mut bytes = sealing("a log");
    bytes.resize(bytes.len().div_ceil(10240) * 10240, 0);
    assert_eq!(exchange.send(&bytes, CLOCK, "padded").status, 0);
}

#[test]
fn a_file_being_taken_counts_toward_the_eight() {
    let exchange = Exchange::new();
    for n in 0..7 {
        fs::write(exchange.inward().join(format!("sealing-{n}.tar")), b"").unwrap();
    }
    fs::write(exchange.inward().join(".taking-x"), b"").unwrap();
    assert_refused(&exchange.send(&sealing("eighth"), now(), "eight"), 5);
}

#[test]
fn a_taking_file_left_over_an_hour_is_removed() {
    let exchange = Exchange::new();
    let left = exchange.inward().join(".taking-x");
    fs::write(&left, b"").unwrap();
    let changed = modified(&left);
    let bytes = sealing("after a cut");
    let answer = exchange.send(&bytes, changed + 7200, "later");
    assert_eq!(answer.status, 0, "{answer:?}");
    assert!(!left.exists());
    assert_eq!(exchange.names().len(), 1);
}

fn modified(path: &Path) -> u64 {
    fs::metadata(path)
        .unwrap()
        .modified()
        .unwrap()
        .duration_since(UNIX_EPOCH)
        .unwrap()
        .as_secs()
}
