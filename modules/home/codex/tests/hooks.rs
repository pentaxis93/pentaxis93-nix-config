use serde_json::{Value, json};
use std::fs;
use std::path::PathBuf;
use std::process::{Command, Output};

const BD: &str = "/nix/store/example-beads/bin/bd";
// Orca's own Codex hook, as Orca writes it into ~/.codex/hooks.json.
const ORCA: &str = "if [ -f '/home/u/.orca/agent-hooks/codex-hook.sh' ]; then /bin/sh \
                    '/home/u/.orca/agent-hooks/codex-hook.sh'; fi";
const EVENTS: [(&str, Option<&str>); 4] = [
    ("SessionStart", Some("startup|resume|clear")),
    ("UserPromptSubmit", None),
    ("PreCompact", Some("manual|auto")),
    ("PostCompact", Some("manual|auto")),
];

struct Fixture {
    _temp: tempfile::TempDir,
    hooks: PathBuf,
}

impl Fixture {
    fn new() -> Self {
        let temp = tempfile::tempdir().unwrap();
        let hooks = temp.path().join(".codex").join("hooks.json");
        Fixture { _temp: temp, hooks }
    }

    fn write(&self, content: &str) {
        fs::create_dir_all(self.hooks.parent().unwrap()).unwrap();
        fs::write(&self.hooks, content).unwrap();
    }

    fn merge(&self) -> Output {
        Command::new(env!("CARGO_BIN_EXE_codex-merge"))
            .arg("hooks")
            .arg(BD)
            .arg(&self.hooks)
            .output()
            .unwrap()
    }

    fn text(&self) -> String {
        fs::read_to_string(&self.hooks).unwrap()
    }

    fn read(&self) -> Value {
        serde_json::from_str::<Value>(&self.text()).unwrap()["hooks"].clone()
    }
}

fn stderr(output: &Output) -> String {
    String::from_utf8_lossy(&output.stderr).into_owned()
}

#[test]
fn absent_file_gains_one_bd_codex_hook_per_event() {
    let fixture = Fixture::new();
    assert_eq!(fixture.merge().status.code(), Some(0));
    let hooks = fixture.read();
    let mut keys: Vec<_> = hooks.as_object().unwrap().keys().cloned().collect();
    keys.sort();
    let mut expected: Vec<_> = EVENTS.iter().map(|(event, _)| event.to_string()).collect();
    expected.sort();
    assert_eq!(keys, expected);
    for (event, matcher) in EVENTS {
        let groups = hooks[event].as_array().unwrap();
        assert_eq!(groups.len(), 1);
        assert_eq!(groups[0].get("matcher").and_then(Value::as_str), matcher);
        assert_eq!(
            groups[0]["hooks"][0]["command"],
            format!("{BD} codex-hook {event}")
        );
    }
}

#[test]
fn other_entries_are_kept_and_stale_beads_entries_replaced() {
    let fixture = Fixture::new();
    let orca = json!({"hooks": [{"type": "command", "command": ORCA, "timeout": 10}]});
    let stale =
        json!({"hooks": [{"type": "command", "command": "/old/bd codex-hook SessionStart"}]});
    fixture.write(
        &json!({"hooks": {"SessionStart": [orca, stale], "UserPromptSubmit": [orca], "Stop": [orca]}})
            .to_string(),
    );
    assert_eq!(fixture.merge().status.code(), Some(0));
    let hooks = fixture.read();
    assert_eq!(hooks["SessionStart"][0], orca);
    assert_eq!(hooks["SessionStart"].as_array().unwrap().len(), 2);
    assert_eq!(
        hooks["SessionStart"][1]["hooks"][0]["command"],
        format!("{BD} codex-hook SessionStart")
    );
    assert_eq!(hooks["UserPromptSubmit"][0], orca);
    assert_eq!(hooks["Stop"], json!([orca]));
}

#[test]
fn only_beads_hooks_leave_a_shared_group() {
    let fixture = Fixture::new();
    let other = json!({"type": "command", "command": "other-hook"});
    let stale = json!({"type": "command", "command": "/old/bd codex-hook SessionStart"});
    fixture.write(&json!({"hooks": {"SessionStart": [{"hooks": [other, stale]}]}}).to_string());
    assert_eq!(fixture.merge().status.code(), Some(0));
    assert_eq!(fixture.read()["SessionStart"][0], json!({"hooks": [other]}));
}

#[test]
fn an_unexpected_shape_is_left_alone_and_reported() {
    let fixture = Fixture::new();
    for document in [
        json!({"hooks": []}),
        json!({"hooks": {"SessionStart": {}}}),
        json!({"hooks": {"SessionStart": ["text"]}}),
    ] {
        fixture.write(&document.to_string());
        let result = fixture.merge();
        assert_eq!(result.status.code(), Some(0), "{}", stderr(&result));
        assert_eq!(
            serde_json::from_str::<Value>(&fixture.text()).unwrap(),
            document
        );
        assert!(stderr(&result).contains("unexpected"), "{document}");
    }
}

#[test]
fn a_second_merge_changes_nothing() {
    let fixture = Fixture::new();
    fixture.merge();
    let once = fixture.text();
    fixture.merge();
    assert_eq!(fixture.text(), once);
}

#[test]
fn invalid_json_is_left_alone_and_reported() {
    let fixture = Fixture::new();
    fixture.write("{not json");
    let result = fixture.merge();
    assert_eq!(result.status.code(), Some(0));
    assert_eq!(fixture.text(), "{not json");
    assert!(stderr(&result).contains("not valid JSON"));
}
