//! Merge declared settings and Beads hooks into Codex's configuration.

mod files;
mod hooks;
mod settings;

use std::path::Path;
use std::process::ExitCode;

const USAGE: &str = "usage: codex-merge settings <declared.json> <config.toml>\n       \
                     codex-merge hooks <bd executable> <hooks.json>";

fn main() -> ExitCode {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let result = match args.iter().map(String::as_str).collect::<Vec<_>>()[..] {
        ["settings", declared, config] => settings::run(Path::new(declared), Path::new(config)),
        ["hooks", bd, hooks] => hooks::run(Path::new(bd), Path::new(hooks)),
        _ => Err(USAGE.to_string()),
    };
    match result {
        Ok(()) => ExitCode::SUCCESS,
        Err(message) => {
            eprintln!("{message}");
            ExitCode::FAILURE
        }
    }
}
