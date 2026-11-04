//! Merge the planning store's Codex hooks into hooks.json, keeping every other entry.
//!
//! The entries are the ones `bd setup codex --global` writes, running `bd codex-hook` at each
//! event. Codex runs a hook only once the operator has trusted it.

use serde_json::{Map, Value, json};
use std::path::Path;

use crate::files;

const EVENTS: [(&str, Option<&str>, &str); 4] = [
    (
        "SessionStart",
        Some("startup|resume|clear"),
        "Loading Beads context",
    ),
    ("UserPromptSubmit", None, "Refreshing Beads context"),
    ("PreCompact", Some("manual|auto"), "Checking Beads context"),
    (
        "PostCompact",
        Some("manual|auto"),
        "Scheduling Beads context refresh",
    ),
];

/// bd's own hook commands, `<path>/bd codex-hook <Event>`; Orca's codex-hook.sh is not one.
fn ours(command: &str) -> bool {
    ["bd codex-hook ", "bd\" codex-hook "].iter().any(|needle| {
        command
            .match_indices(needle)
            .any(|(at, _)| at == 0 || command.as_bytes()[at - 1] == b'/')
    })
}

fn hooks_of(group: &Value) -> Option<&Vec<Value>> {
    match group.as_object()?.get("hooks") {
        None => Some(&EMPTY),
        Some(Value::Array(hooks)) => Some(hooks),
        Some(_) => None,
    }
}

static EMPTY: Vec<Value> = Vec::new();

fn well_formed(hooks: &Value) -> bool {
    let Some(events) = hooks.as_object() else {
        return false;
    };
    events.values().all(|groups| {
        groups.as_array().is_some_and(|groups| {
            groups.iter().all(|group| {
                hooks_of(group).is_some_and(|hooks| hooks.iter().all(Value::is_object))
            })
        })
    })
}

fn without_ours(groups: &[Value]) -> Vec<Value> {
    let mut kept = Vec::new();
    for group in groups {
        let hooks: Vec<Value> = hooks_of(group)
            .into_iter()
            .flatten()
            .filter(|hook| {
                !hook
                    .get("command")
                    .and_then(Value::as_str)
                    .is_some_and(ours)
            })
            .cloned()
            .collect();
        if !hooks.is_empty() {
            let mut group = group.as_object().cloned().unwrap_or_default();
            group.insert("hooks".to_string(), Value::Array(hooks));
            kept.push(Value::Object(group));
        }
    }
    kept
}

pub fn run(bd: &Path, hooks_path: &Path) -> Result<(), String> {
    let (content, mode) = files::read_with_mode(hooks_path)?.unwrap_or((Vec::new(), 0o644));
    let document = String::from_utf8(content).ok().and_then(|text| {
        if text.trim().is_empty() {
            return Some(Map::new());
        }
        match serde_json::from_str(&text) {
            Ok(Value::Object(document)) => Some(document),
            _ => None,
        }
    });
    let Some(mut document) = document else {
        eprintln!(
            "codex hooks: {} is not valid JSON; Beads hooks not set",
            hooks_path.display()
        );
        return Ok(());
    };
    let hooks = document.entry("hooks").or_insert_with(|| json!({}));
    if !well_formed(hooks) {
        eprintln!(
            "codex hooks: {} has an unexpected shape; Beads hooks not set",
            hooks_path.display()
        );
        return Ok(());
    }
    let hooks = hooks
        .as_object_mut()
        .expect("well formed hooks are an object");
    for (event, matcher, status) in EVENTS {
        let mut entry = Map::new();
        entry.insert(
            "hooks".to_string(),
            json!([{
                "command": format!("{} codex-hook {event}", bd.display()),
                "statusMessage": status,
                "type": "command",
            }]),
        );
        if let Some(matcher) = matcher {
            entry.insert("matcher".to_string(), json!(matcher));
        }
        let existing = hooks
            .get(event)
            .and_then(Value::as_array)
            .map(|g| without_ours(g));
        let mut groups = existing.unwrap_or_default();
        groups.push(Value::Object(entry));
        hooks.insert(event.to_string(), Value::Array(groups));
    }
    let mut out =
        serde_json::to_string_pretty(&Value::Object(document)).map_err(|e| e.to_string())?;
    out.push('\n');
    files::replace(hooks_path, out.as_bytes(), mode)
}
