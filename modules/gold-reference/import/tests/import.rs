use gold_reference_import::{Paths, Report, Source, run};
use sha2::{Digest, Sha256};
use std::fs::{self, File};
use std::io::{self, Read};
use std::os::unix::fs::{MetadataExt, PermissionsExt};
use std::path::{Path, PathBuf};

/// Opens a path itself, as root never does on the machine.
struct DirectSource;

impl Source for DirectSource {
    fn open(&self, path: &Path) -> io::Result<Box<dyn Read>> {
        Ok(Box::new(File::open(path)?))
    }
}

/// A temporary home, download and archive.
struct Host {
    _temp: tempfile::TempDir,
    paths: Paths,
}

const ORIGINAL: &[u8] = b"%PDF-1.4 a fixture original\n";
const TEXT: &[u8] = b"0001\ta fixture line\n";

impl Host {
    fn new() -> Self {
        let temp = tempfile::tempdir().unwrap();
        let root = temp.path().to_path_buf();
        let paths = Paths {
            originals: root.join("archive/originals"),
            text: root.join("archive/text"),
            staging: root.join("archive/.staging"),
            incoming: root.join("archive/incoming"),
            home: root.join("home"),
        };
        for dir in [
            &paths.originals,
            &paths.text,
            &paths.staging,
            &paths.incoming,
            &paths.home.join("download/Books"),
        ] {
            fs::create_dir_all(dir).unwrap();
        }
        Host { _temp: temp, paths }
    }

    fn download(&self) -> PathBuf {
        self.paths.home.join("download")
    }

    /// Puts an original in the download and its text in incoming.
    fn arrive(&self, name: &str, original: &[u8], text: &[u8]) {
        fs::write(self.download().join("Books").join(name), original).unwrap();
        let slug = &name[..name.len() - 4];
        fs::write(self.paths.incoming.join(format!("{slug}.txt")), text).unwrap();
    }

    fn run(&self, inventory: &str) -> Report {
        run(&self.paths, inventory, &DirectSource, None)
    }

    fn names(dir: &Path) -> Vec<String> {
        let mut names: Vec<String> = fs::read_dir(dir)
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

/// One inventory entry, kept or not, with its text's digest when it has one.
fn entry(path: &str, original: &[u8], kept: bool, text: Option<&[u8]>) -> String {
    let name = path.rsplit('/').next().unwrap();
    let text = match text {
        Some(text) => format!(
            r#"{{"source": "drawn", "tool": "pdftotext 26.06.0", "sha256": "{}", "pages": 1, "chars": 16, "thin": []}}"#,
            hex(text)
        ),
        None => "null".to_string(),
    };
    format!(
        r#"{{"path": {path:?}, "name": {name:?}, "bytes": {}, "sha256": "{}", "md5": "", "verdict": {}, "evidence": "", "kind": null, "collection": {}, "kept": {kept}, "reason": "", "text": {text}, "awaiting": false}}"#,
        original.len(),
        hex(original),
        if kept { r#""his""# } else { r#""other""# },
        if kept { r#""books""# } else { "null" },
    )
}

fn inventory(download: &str, entries: &[String]) -> String {
    format!(
        r#"{{"download": {download:?}, "files": [{}]}}"#,
        entries.join(", ")
    )
}

fn one_kept() -> String {
    inventory(
        "~/download",
        &[entry("Books/0123 Example.pdf", ORIGINAL, true, Some(TEXT))],
    )
}

#[test]
fn imports_a_verified_original_and_its_text() {
    let host = Host::new();
    host.arrive("0123 Example.pdf", ORIGINAL, TEXT);
    let report = host.run(&one_kept());
    assert_eq!(report.status, 0, "{:?}", report.lines);
    assert_eq!(
        report.lines,
        [
            "done: 0123 Example.pdf",
            "done: 0123 Example.txt",
            "done: incoming emptied"
        ]
    );
    assert_eq!(
        fs::read(host.paths.originals.join("0123 Example.pdf")).unwrap(),
        ORIGINAL
    );
    assert_eq!(
        fs::read(host.paths.text.join("0123 Example.txt")).unwrap(),
        TEXT
    );
    assert!(Host::names(&host.paths.staging).is_empty());
}

#[test]
fn a_wrong_digest_is_refused_and_leaves_nothing() {
    let host = Host::new();
    host.arrive("0123 Example.pdf", b"other bytes", TEXT);
    let report = host.run(&one_kept());
    assert_eq!(report.status, 1, "{:?}", report.lines);
    assert!(
        report
            .lines
            .contains(&"failed: 0123 Example.pdf digest".to_string())
    );
    assert!(Host::names(&host.paths.originals).is_empty());
    assert!(Host::names(&host.paths.staging).is_empty());
    // Not every file is in, so incoming is left as it was.
    assert_eq!(Host::names(&host.paths.incoming), ["0123 Example.txt"]);
}

#[test]
fn an_existing_name_with_another_digest_is_refused() {
    let host = Host::new();
    host.arrive("0123 Example.pdf", ORIGINAL, TEXT);
    fs::write(
        host.paths.originals.join("0123 Example.pdf"),
        b"already here",
    )
    .unwrap();
    let report = host.run(&one_kept());
    assert_eq!(report.status, 3, "{:?}", report.lines);
    assert!(
        report
            .lines
            .contains(&"refused: 0123 Example.pdf present and different".to_string())
    );
    assert_eq!(
        fs::read(host.paths.originals.join("0123 Example.pdf")).unwrap(),
        b"already here"
    );
    assert!(Host::names(&host.paths.staging).is_empty());
}

#[test]
fn a_second_run_is_unchanged() {
    let host = Host::new();
    host.arrive("0123 Example.pdf", ORIGINAL, TEXT);
    assert_eq!(host.run(&one_kept()).status, 0);
    // incoming was emptied by the first run; the archive answers alone.
    let report = host.run(&one_kept());
    assert_eq!(report.status, 0, "{:?}", report.lines);
    assert_eq!(
        report.lines,
        [
            "unchanged: 0123 Example.pdf",
            "unchanged: 0123 Example.txt",
            "done: incoming emptied"
        ]
    );
}

fn refused_whole(host: &Host, inventory: &str) {
    let report = host.run(inventory);
    assert_eq!(report.status, 3, "{:?}", report.lines);
    assert!(Host::names(&host.paths.originals).is_empty());
    assert!(Host::names(&host.paths.text).is_empty());
    assert!(Host::names(&host.paths.staging).is_empty());
    assert!(!Host::names(&host.paths.incoming).is_empty());
}

#[test]
fn a_path_with_dotdot_is_refused() {
    let host = Host::new();
    host.arrive("0123 Example.pdf", ORIGINAL, TEXT);
    fs::write(host.paths.home.join("0123 Example.pdf"), ORIGINAL).unwrap();
    refused_whole(
        &host,
        &inventory(
            "~/download",
            &[entry(
                "Books/../../0123 Example.pdf",
                ORIGINAL,
                true,
                Some(TEXT),
            )],
        ),
    );
}

#[test]
fn an_absolute_path_is_refused() {
    let host = Host::new();
    host.arrive("0123 Example.pdf", ORIGINAL, TEXT);
    let absolute = host.download().join("Books/0123 Example.pdf");
    refused_whole(
        &host,
        &inventory(
            "~/download",
            &[entry(
                absolute.to_str().unwrap(),
                ORIGINAL,
                true,
                Some(TEXT),
            )],
        ),
    );
}

#[test]
fn a_name_outside_the_rule_or_a_bad_digest_is_refused() {
    let host = Host::new();
    host.arrive("0123 Example.pdf", ORIGINAL, TEXT);
    for name in [
        "-0123 Example.pdf",
        ".0123 Example.pdf",
        "0123 `Example`.pdf",
        "0123\tExample.pdf",
        "0123 Example.epub",
    ] {
        refused_whole(
            &host,
            &inventory(
                "~/download",
                &[entry(&format!("Books/{name}"), ORIGINAL, true, Some(TEXT))],
            ),
        );
    }
    let short = one_kept().replace(&hex(ORIGINAL), "abc");
    refused_whole(&host, &short);
    // Two kept files of one name would share one archive name.
    refused_whole(
        &host,
        &inventory(
            "~/download",
            &[
                entry("Books/0123 Example.pdf", ORIGINAL, true, Some(TEXT)),
                entry("Talks/0123 Example.pdf", b"another", true, None),
            ],
        ),
    );
}

#[test]
fn files_not_kept_are_not_taken() {
    let host = Host::new();
    host.arrive("0123 Example.pdf", ORIGINAL, TEXT);
    fs::write(host.download().join("Books/Other.pdf"), b"someone else's").unwrap();
    let report = host.run(&inventory(
        "~/download",
        &[
            entry("Books/0123 Example.pdf", ORIGINAL, true, Some(TEXT)),
            entry("Books/Other.pdf", b"someone else's", false, None),
        ],
    ));
    assert_eq!(report.status, 0, "{:?}", report.lines);
    assert_eq!(Host::names(&host.paths.originals), ["0123 Example.pdf"]);
}

#[test]
fn the_download_comes_from_the_inventory() {
    let host = Host::new();
    let elsewhere = host.paths.home.join("elsewhere/Books");
    fs::create_dir_all(&elsewhere).unwrap();
    fs::write(elsewhere.join("0123 Example.pdf"), ORIGINAL).unwrap();
    let report = host.run(&inventory(
        "~/elsewhere",
        &[entry("Books/0123 Example.pdf", ORIGINAL, true, None)],
    ));
    assert_eq!(report.status, 0, "{:?}", report.lines);
    assert_eq!(Host::names(&host.paths.originals), ["0123 Example.pdf"]);
    // An inventory whose download is not the account's or absolute is refused.
    refused_whole_of_download(&host, "elsewhere");
}

fn refused_whole_of_download(host: &Host, download: &str) {
    host.arrive("0456 Another.pdf", ORIGINAL, TEXT);
    let report = host.run(&inventory(
        download,
        &[entry("Books/0456 Another.pdf", ORIGINAL, true, Some(TEXT))],
    ));
    assert_eq!(report.status, 3, "{:?}", report.lines);
    assert!(!host.paths.originals.join("0456 Another.pdf").exists());
}

#[test]
fn incoming_is_emptied_only_when_all_are_in() {
    let host = Host::new();
    host.arrive("0123 Example.pdf", ORIGINAL, TEXT);
    // The second file's original has not arrived.
    let two = inventory(
        "~/download",
        &[
            entry("Books/0123 Example.pdf", ORIGINAL, true, Some(TEXT)),
            entry(
                "Books/0456 Another.pdf",
                b"another",
                true,
                Some(b"0001\tanother\n"),
            ),
        ],
    );
    fs::write(
        host.paths.incoming.join("0456 Another.txt"),
        b"0001\tanother\n",
    )
    .unwrap();
    let report = host.run(&two);
    assert_eq!(report.status, 1, "{:?}", report.lines);
    assert!(
        report
            .lines
            .contains(&"failed: 0456 Another.pdf unreadable".to_string())
    );
    assert!(!report.lines.contains(&"done: incoming emptied".to_string()));
    assert_eq!(
        Host::names(&host.paths.incoming),
        ["0123 Example.txt", "0456 Another.txt"]
    );
    fs::write(host.download().join("Books/0456 Another.pdf"), b"another").unwrap();
    let report = host.run(&two);
    assert_eq!(report.status, 0, "{:?}", report.lines);
    assert!(report.lines.contains(&"done: incoming emptied".to_string()));
    assert!(Host::names(&host.paths.incoming).is_empty());
}

#[test]
fn the_archived_file_is_not_the_source() {
    let host = Host::new();
    host.arrive("0123 Example.pdf", ORIGINAL, TEXT);
    let source = host.download().join("Books/0123 Example.pdf");
    assert_eq!(host.run(&one_kept()).status, 0);
    let archived = fs::metadata(host.paths.originals.join("0123 Example.pdf")).unwrap();
    assert_ne!(archived.ino(), fs::metadata(&source).unwrap().ino());
    assert_eq!(archived.permissions().mode() & 0o7777, 0o440);
    assert_eq!(archived.nlink(), 1);
    let text = fs::metadata(host.paths.text.join("0123 Example.txt")).unwrap();
    assert_eq!(text.permissions().mode() & 0o7777, 0o440);
}

#[test]
fn a_refusal_outranks_a_failure() {
    let host = Host::new();
    host.arrive("0123 Example.pdf", ORIGINAL, TEXT);
    fs::write(
        host.paths.originals.join("0123 Example.pdf"),
        b"already here",
    )
    .unwrap();
    // The second file has not arrived, which is a failure.
    let report = host.run(&inventory(
        "~/download",
        &[
            entry("Books/0123 Example.pdf", ORIGINAL, true, None),
            entry("Books/0456 Another.pdf", b"another", true, None),
        ],
    ));
    assert!(
        report
            .lines
            .contains(&"failed: 0456 Another.pdf unreadable".to_string())
    );
    assert_eq!(report.status, 3, "{:?}", report.lines);
}

#[test]
fn two_kept_files_whose_texts_share_a_name_are_refused() {
    let host = Host::new();
    host.arrive("0123 Example.pdf", ORIGINAL, TEXT);
    refused_whole(
        &host,
        &inventory(
            "~/download",
            &[
                entry("Books/0123 Example.pdf", ORIGINAL, true, Some(TEXT)),
                entry("Books/0123 Example.PDF", b"another", true, Some(TEXT)),
            ],
        ),
    );
}

#[test]
fn a_source_longer_than_the_inventory_says_is_not_read_to_its_end() {
    let host = Host::new();
    host.arrive("0123 Example.pdf", ORIGINAL, TEXT);
    // A source that never ends, as /dev/zero would be. It stops the test
    // itself after a mebibyte, so a regression cannot fill the disk.
    struct Endless(usize);
    impl Read for Endless {
        fn read(&mut self, buffer: &mut [u8]) -> io::Result<usize> {
            self.0 += buffer.len();
            assert!(self.0 < 1 << 20, "read past the inventory's bytes");
            buffer.fill(0);
            Ok(buffer.len())
        }
    }
    struct EndlessSource;
    impl Source for EndlessSource {
        fn open(&self, _: &Path) -> io::Result<Box<dyn Read>> {
            Ok(Box::new(Endless(0)))
        }
    }
    let original_only = inventory(
        "~/download",
        &[entry("Books/0123 Example.pdf", ORIGINAL, true, None)],
    );
    let report = run(&host.paths, &original_only, &EndlessSource, None);
    assert_eq!(report.status, 1, "{:?}", report.lines);
    assert!(
        report
            .lines
            .contains(&"failed: 0123 Example.pdf digest".to_string())
    );
    assert!(Host::names(&host.paths.staging).is_empty());
}

#[test]
fn an_inventory_that_keeps_nothing_leaves_incoming() {
    let host = Host::new();
    host.arrive("0123 Example.pdf", ORIGINAL, TEXT);
    let report = host.run(&inventory("~/download", &[]));
    assert_eq!(report.status, 0, "{:?}", report.lines);
    assert!(report.lines.is_empty(), "{:?}", report.lines);
    assert_eq!(Host::names(&host.paths.incoming), ["0123 Example.txt"]);
}

#[test]
fn a_copy_an_interrupted_run_left_in_staging_is_swept() {
    let host = Host::new();
    host.arrive("0123 Example.pdf", ORIGINAL, TEXT);
    let leftover = host
        .paths
        .staging
        .join(format!("{}-0123 Example.pdf", std::process::id()));
    fs::write(&leftover, b"half a book").unwrap();
    let report = host.run(&one_kept());
    assert_eq!(report.status, 0, "{:?}", report.lines);
    assert!(Host::names(&host.paths.staging).is_empty());
}

#[test]
fn a_second_import_refuses_while_one_runs() {
    let host = Host::new();
    host.arrive("0123 Example.pdf", ORIGINAL, TEXT);
    let held = File::open(&host.paths.staging).unwrap();
    held.try_lock().unwrap();
    let report = host.run(&one_kept());
    assert_eq!(report.status, 1, "{:?}", report.lines);
    assert_eq!(report.lines, ["failed: another import is running"]);
    assert!(Host::names(&host.paths.originals).is_empty());
    drop(held);
    assert_eq!(host.run(&one_kept()).status, 0);
}
