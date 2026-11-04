use serde_json::{Value, json};
use std::fs;
use std::io::Read;
use std::os::unix::fs::PermissionsExt;
use std::path::PathBuf;
use std::process::{Command, Output};

struct Fixture {
    _temp: tempfile::TempDir,
    declared: PathBuf,
    config: PathBuf,
}

fn declared() -> Value {
    json!({
        "check_for_update_on_startup": false,
        "tui": {"status_line": ["model-with-reasoning", "current-dir", "context-used"]},
    })
}

impl Fixture {
    fn new() -> Self {
        let temp = tempfile::tempdir().unwrap();
        let declared_path = temp.path().join("declared.json");
        fs::write(&declared_path, declared().to_string()).unwrap();
        let config = temp.path().join(".codex").join("config.toml");
        Fixture {
            _temp: temp,
            declared: declared_path,
            config,
        }
    }

    fn existing(&self, content: impl AsRef<[u8]>) {
        fs::create_dir(self.config.parent().unwrap()).unwrap();
        fs::write(&self.config, content).unwrap();
    }

    fn merge(&self) -> Output {
        Command::new(env!("CARGO_BIN_EXE_codex-merge"))
            .arg("settings")
            .arg(&self.declared)
            .arg(&self.config)
            .output()
            .unwrap()
    }

    fn text(&self) -> String {
        fs::read_to_string(&self.config).unwrap()
    }

    fn read(&self) -> toml::Table {
        self.text().parse().unwrap()
    }
}

fn stderr(output: &Output) -> String {
    String::from_utf8_lossy(&output.stderr).into_owned()
}

fn ok(output: &Output) {
    assert_eq!(output.status.code(), Some(0), "{}", stderr(output));
}

fn as_json(table: &toml::Table) -> Value {
    serde_json::to_value(table).unwrap()
}

#[test]
fn absent_file_is_created_with_declared_keys() {
    let fixture = Fixture::new();
    ok(&fixture.merge());
    assert_eq!(as_json(&fixture.read()), declared());
    assert!(!fs::symlink_metadata(&fixture.config).unwrap().is_symlink());
    assert_eq!(
        fs::metadata(&fixture.config).unwrap().permissions().mode() & 0o7777,
        0o600
    );
}

#[test]
fn operator_keys_survive() {
    let fixture = Fixture::new();
    fixture.existing(
        "model = \"gpt-6.1-sol\"\n[projects.\"/x\"]\ntrust_level = \"trusted\"\n\
         [tui]\nnotifications = false\nstatus_line = [\"old\"]\n",
    );
    ok(&fixture.merge());
    let settings = as_json(&fixture.read());
    assert_eq!(settings["model"], "gpt-6.1-sol");
    assert_eq!(settings["projects"]["/x"]["trust_level"], "trusted");
    assert_eq!(settings["tui"]["notifications"], false);
    assert_eq!(
        settings["tui"]["status_line"],
        declared()["tui"]["status_line"]
    );
}

#[test]
fn declared_key_is_restored() {
    let fixture = Fixture::new();
    fixture.existing("check_for_update_on_startup = true\n");
    ok(&fixture.merge());
    assert_eq!(
        as_json(&fixture.read())["check_for_update_on_startup"],
        false
    );
}

#[test]
fn replace_keeps_existing_readers_and_file_mode() {
    let fixture = Fixture::new();
    let original = "check_for_update_on_startup = true\n";
    fixture.existing(original);
    fs::set_permissions(&fixture.config, fs::Permissions::from_mode(0o640)).unwrap();
    let mut reader = fs::File::open(&fixture.config).unwrap();
    ok(&fixture.merge());
    let mut seen = String::new();
    reader.read_to_string(&mut seen).unwrap();
    assert_eq!(seen, original);
    assert_eq!(
        as_json(&fixture.read())["check_for_update_on_startup"],
        false
    );
    assert_eq!(
        fs::metadata(&fixture.config).unwrap().permissions().mode() & 0o7777,
        0o640
    );
}

#[test]
fn comments_survive() {
    let fixture = Fixture::new();
    fixture.existing(
        "# Operator choices\nmodel = \"gpt-6.1-sol\" # selected model\n\
         check_for_update_on_startup = true # managed\n\
         [tui] # interface\nnotifications = false # quiet\n",
    );
    ok(&fixture.merge());
    let content = fixture.text();
    for comment in [
        "# Operator choices",
        "# selected model",
        "# managed",
        "# interface",
        "# quiet",
    ] {
        assert!(content.contains(comment), "{comment} lost from:\n{content}");
    }
    assert_eq!(
        as_json(&fixture.read())["check_for_update_on_startup"],
        false
    );
}

#[test]
fn comments_above_declared_keys_survive() {
    let fixture = Fixture::new();
    fixture.existing(
        "# do not check for updates\ncheck_for_update_on_startup = true\n\
         [tui]\n# my status line\n  status_line   = [\"a\"]\n",
    );
    ok(&fixture.merge());
    let content = fixture.text();
    for comment in [
        "# do not check for updates\ncheck_for",
        "# my status line\n  status_line   =",
    ] {
        assert!(
            content.contains(comment),
            "{comment:?} lost from:\n{content}"
        );
    }
    assert_eq!(
        as_json(&fixture.read())["check_for_update_on_startup"],
        false
    );
}

#[test]
fn invalid_toml_is_left_alone() {
    let fixture = Fixture::new();
    fixture.existing("model = [not valid TOML\n");
    let original = fs::read(&fixture.config).unwrap();
    let result = fixture.merge();
    ok(&result);
    assert_eq!(fs::read(&fixture.config).unwrap(), original);
    assert_eq!(
        stderr(&result),
        format!(
            "codex settings: {} is not valid TOML; declared keys not set\n",
            fixture.config.display()
        )
    );
}

#[test]
fn non_utf8_file_is_left_alone() {
    let fixture = Fixture::new();
    let original = b"model = \"\xff\"\n".to_vec();
    fixture.existing(&original);
    let result = fixture.merge();
    assert_eq!(fs::read(&fixture.config).unwrap(), original);
    ok(&result);
    assert_eq!(
        stderr(&result),
        format!(
            "codex settings: {} is not valid TOML; declared keys not set\n",
            fixture.config.display()
        )
    );
}

#[test]
fn merge_is_idempotent() {
    let fixture = Fixture::new();
    fixture.existing("# Keep this\nmodel = \"gpt-6.1-sol\"\n[tui]\nnotifications = false\n");
    ok(&fixture.merge());
    let once = fs::read(&fixture.config).unwrap();
    ok(&fixture.merge());
    assert_eq!(fs::read(&fixture.config).unwrap(), once);
}
