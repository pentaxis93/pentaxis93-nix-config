//! Shared implementation for the cx, cl and gm agent shortcuts.

use std::os::unix::process::CommandExt;
use std::process::Command;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Harness {
    Codex,
    Claude,
    Gemini,
}

struct Spec {
    native: &'static str,
    shortcut: &'static str,
    model: &'static str,
    /// The default effort, or none for a harness without a reasoning-effort setting.
    effort: Option<&'static str>,
    aliases: &'static [(&'static str, &'static str)],
}

const CODEX: Spec = Spec {
    native: "codex",
    shortcut: "cx",
    model: "sol",
    effort: Some("medium"),
    aliases: &[
        ("sol", "gpt-5.6-sol"),
        ("luna", "gpt-5.6-luna"),
        ("terra", "gpt-5.6-terra"),
        ("astra", "gpt-6-astra"),
    ],
};

const CLAUDE: Spec = Spec {
    native: "claude",
    shortcut: "cl",
    model: "opus",
    effort: Some("medium"),
    aliases: &[("opus", "opus"), ("sonnet", "sonnet"), ("fable", "fable")],
};

const GEMINI: Spec = Spec {
    native: "gemini",
    shortcut: "gm",
    model: "pro",
    effort: None,
    aliases: &[
        ("pro", "gemini-3.1-pro-preview"),
        ("flash", "gemini-3.5-flash"),
    ],
};

const EFFORTS: &[(&str, &str)] = &[
    ("low", "low"),
    ("l", "low"),
    ("medium", "medium"),
    ("m", "medium"),
    ("high", "high"),
    ("h", "high"),
    ("xhigh", "xhigh"),
    ("xh", "xhigh"),
    ("max", "max"),
    ("ultra", "ultra"),
];

impl Harness {
    fn spec(self) -> &'static Spec {
        match self {
            Harness::Codex => &CODEX,
            Harness::Claude => &CLAUDE,
            Harness::Gemini => &GEMINI,
        }
    }
}

/// A launcher error; `code` is the exit status for it.
#[derive(Debug, PartialEq, Eq)]
pub struct ShortcutError {
    pub code: i32,
    pub message: String,
}

fn usage_error(message: String) -> ShortcutError {
    ShortcutError { code: 2, message }
}

fn effort_of(token: &str) -> Option<&'static str> {
    EFFORTS.iter().find(|(k, _)| *k == token).map(|(_, v)| *v)
}

/// Python-style repr of a string, as the launcher's messages quote tokens.
fn quote(s: &str) -> String {
    let q = if s.contains('\'') && !s.contains('"') {
        '"'
    } else {
        '\''
    };
    let mut out = String::from(q);
    for c in s.chars() {
        match c {
            '\\' => out.push_str("\\\\"),
            '\n' => out.push_str("\\n"),
            '\r' => out.push_str("\\r"),
            '\t' => out.push_str("\\t"),
            c if c == q => {
                out.push('\\');
                out.push(c);
            }
            c => out.push(c),
        }
    }
    out.push(q);
    out
}

/// Parse launcher arguments into (model, effort, native arguments).
pub fn parse(
    harness: Harness,
    argv: &[String],
) -> Result<(String, String, Vec<String>), ShortcutError> {
    let (launcher_args, native_args) = match argv.iter().position(|a| a == "--") {
        Some(i) => (&argv[..i], argv[i + 1..].to_vec()),
        None => (argv, Vec::new()),
    };

    if launcher_args.len() > 2 {
        return Err(usage_error(
            "too many launcher arguments; use --help".into(),
        ));
    }
    for argument in launcher_args {
        if argument.is_empty() {
            return Err(usage_error("model must be nonempty; use --help".into()));
        }
        if argument.starts_with('-') {
            return Err(usage_error(format!(
                "unknown launcher option {}; use --help",
                quote(argument)
            )));
        }
    }

    let spec = harness.spec();
    let Some(default_effort) = spec.effort else {
        // Gemini CLI has no reasoning-effort setting: a launcher effort token
        // would be silently dropped, so it is refused.
        if launcher_args.len() > 1 || launcher_args.first().is_some_and(|a| effort_of(a).is_some())
        {
            return Err(usage_error(format!(
                "{} takes no effort: Gemini CLI has no reasoning-effort option; use --help",
                spec.shortcut
            )));
        }
        let model = launcher_args.first().map_or(spec.model, |m| m.as_str());
        let model = spec
            .aliases
            .iter()
            .find(|(k, _)| *k == model)
            .map_or(model, |(_, v)| v)
            .to_string();
        return Ok((model, String::new(), native_args));
    };
    let mut model = spec.model.to_string();
    let mut effort = default_effort.to_string();
    if launcher_args.len() == 1 && effort_of(&launcher_args[0]).is_some() {
        effort = effort_of(&launcher_args[0]).unwrap().to_string();
    } else if !launcher_args.is_empty() {
        model = launcher_args[0].clone();
        if launcher_args.len() == 2 {
            match effort_of(&launcher_args[1]) {
                Some(e) => effort = e.to_string(),
                None => {
                    return Err(usage_error(format!(
                        "unknown effort {}; use --help",
                        quote(&launcher_args[1])
                    )));
                }
            }
        }
    }
    let model = spec
        .aliases
        .iter()
        .find(|(k, _)| *k == model)
        .map(|(_, v)| v.to_string())
        .unwrap_or(model);
    Ok((model, effort, native_args))
}

/// The native command line: the executable name, then its arguments.
pub fn native_argv(
    harness: Harness,
    model: &str,
    effort: &str,
    native_args: &[String],
) -> Vec<String> {
    let mut v = vec![
        harness.spec().native.to_string(),
        "--model".into(),
        model.into(),
    ];
    match harness {
        Harness::Codex => v.extend([
            "-c".into(),
            format!("model_reasoning_effort=\"{effort}\""),
            "--dangerously-bypass-approvals-and-sandbox".into(),
        ]),
        Harness::Claude => v.extend([
            "--effort".into(),
            effort.into(),
            "--dangerously-skip-permissions".into(),
        ]),
        Harness::Gemini => v.extend(["--approval-mode".into(), "yolo".into()]),
    }
    v.extend(native_args.iter().cloned());
    v
}

pub fn help(harness: Harness) -> String {
    let s = harness.spec();
    let aliases = s
        .aliases
        .iter()
        .map(|(k, v)| format!("{k}={v}"))
        .collect::<Vec<_>>()
        .join(", ");
    let Some(effort) = s.effort else {
        return format!(
            "Usage: {} [model] [-- native-arguments...]\n\
             Default: {}\n\
             Gemini CLI has no reasoning-effort option, so none is accepted.\n\
             Model aliases: {}\n\
             Every launch enables the native approval bypass (--approval-mode yolo).\n\
             Arguments after -- pass through unchanged.\n",
            s.shortcut, s.model, aliases
        );
    };
    format!(
        "Usage: {} [model] [effort] [-- native-arguments...]\n\
         Default: {} at {} effort\n\
         Efforts: low/l, medium/m, high/h, xhigh/xh, max, ultra\n\
         Model aliases: {}\n\
         Every launch enables the native permission and sandbox bypass.\n\
         Arguments after -- pass through unchanged.\n",
        s.shortcut, s.model, effort, aliases
    )
}

/// Run the shortcut: print help, or `exec` the native command. Returns the
/// exit status only when the launcher does not replace itself: 0 for help, 2
/// for a launcher error, 127 when the native executable is missing or cannot run.
pub fn run(harness: Harness, argv: Vec<String>) -> i32 {
    let launcher_args = match argv.iter().position(|a| a == "--") {
        Some(i) => &argv[..i],
        None => &argv[..],
    };
    if launcher_args == ["--help"] || launcher_args == ["-h"] {
        print!("{}", help(harness));
        return 0;
    }
    let (model, effort, native_args) = match parse(harness, &argv) {
        Ok(parsed) => parsed,
        Err(e) => {
            eprintln!("{}", e.message);
            return e.code;
        }
    };
    let native = native_argv(harness, &model, &effort, &native_args);
    let name = &native[0];
    let err = Command::new(name).args(&native[1..]).exec();
    use std::io::ErrorKind::{NotFound, PermissionDenied};
    if matches!(err.kind(), NotFound | PermissionDenied) {
        eprintln!("native {name} executable was not found or could not run");
    } else {
        eprintln!("native {name} executable failed to start ({err})");
    }
    127
}
