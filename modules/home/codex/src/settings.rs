//! Restore declared Codex keys while preserving the operator's settings.

use serde_json::{Map, Value as Json};
use std::path::Path;
use toml_edit::{Array, DocumentMut, InlineTable, Item, Table, TableLike, Value};

use crate::files;

/// Set every declared key in `settings`. A JSON object merges into the table at its key, which is
/// created when the key is absent or holds anything but a table; any other value replaces the
/// key's, keeping the comment and spacing around the old one.
pub fn merge(settings: &mut Table, declared: &Map<String, Json>) -> Result<(), String> {
    merge_into(settings, declared)
}

fn merge_into(settings: &mut dyn TableLike, declared: &Map<String, Json>) -> Result<(), String> {
    for (key, value) in declared {
        if let Json::Object(nested) = value {
            if settings.get(key).and_then(Item::as_table_like).is_none() {
                let mut table = Table::new();
                table.set_implicit(true);
                settings.insert(key, Item::Table(table));
            }
            let table = settings.get_mut(key).and_then(Item::as_table_like_mut);
            merge_into(table.expect("a table is there"), nested)?;
        } else {
            let mut new = to_value(value).map_err(|error| format!("{key}: {error}"))?;
            // Assign through the existing item: `insert` on an existing key clears the key's
            // decor, which holds the comment lines above it.
            if let Some(item) = settings.get_mut(key) {
                if let Some(old) = item.as_value() {
                    *new.decor_mut() = old.decor().clone();
                }
                *item = Item::Value(new);
            } else {
                settings.insert(key, Item::Value(new));
            }
        }
    }
    Ok(())
}

fn to_value(value: &Json) -> Result<Value, String> {
    Ok(match value {
        Json::Null => return Err("TOML has no null".to_string()),
        Json::Bool(b) => Value::from(*b),
        Json::Number(n) => match (n.as_i64(), n.as_f64()) {
            (Some(i), _) => Value::from(i),
            (None, Some(f)) if !n.is_u64() => Value::from(f),
            _ => return Err(format!("{n} does not fit a TOML number")),
        },
        Json::String(s) => Value::from(s.as_str()),
        Json::Array(items) => {
            let mut array = Array::new();
            for item in items {
                array.push(to_value(item)?);
            }
            Value::Array(array)
        }
        Json::Object(map) => {
            let mut table = InlineTable::new();
            for (key, item) in map {
                table.insert(key, to_value(item)?);
            }
            Value::InlineTable(table)
        }
    })
}

pub fn run(declared: &Path, config: &Path) -> Result<(), String> {
    let text =
        std::fs::read_to_string(declared).map_err(|e| format!("{}: {e}", declared.display()))?;
    let declared: Json =
        serde_json::from_str(&text).map_err(|e| format!("{}: {e}", declared.display()))?;
    let Json::Object(declared) = declared else {
        return Err("declared settings must be a JSON object".to_string());
    };
    let (content, mode) = files::read_with_mode(config)?.unwrap_or((Vec::new(), 0o600));
    let parsed = String::from_utf8(content)
        .ok()
        .and_then(|s| s.parse::<DocumentMut>().ok());
    let Some(mut settings) = parsed else {
        eprintln!(
            "codex settings: {} is not valid TOML; declared keys not set",
            config.display()
        );
        return Ok(());
    };
    merge(settings.as_table_mut(), &declared)?;
    files::replace(config, settings.to_string().as_bytes(), mode)
}
