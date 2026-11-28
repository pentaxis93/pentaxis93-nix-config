use std::fs;
use std::os::unix::fs::{PermissionsExt, symlink};
use std::path::{Path, PathBuf};
use std::process::{Command, Output};

struct Fixture {
    _temp: tempfile::TempDir,
    root: PathBuf,
    capture: PathBuf,
    path: String,
}

impl Fixture {
    fn new() -> Self {
        let temp = tempfile::Builder::new()
            .prefix("agent shortcuts ")
            .tempdir()
            .unwrap();
        let root = temp.path().to_path_buf();
        let fake_bin = root.join("fake-bin");
        fs::create_dir(&fake_bin).unwrap();
        let native = fake_bin.join("fake-native");
        fs::write(
            &native,
            "#!/bin/sh\njq -nc '$ARGS.positional' --args -- \"$@\" >> \"$AGENT_CAPTURE\"\nexit \"${AGENT_EXIT:-0}\"\n",
        )
        .unwrap();
        fs::set_permissions(&native, fs::Permissions::from_mode(0o755)).unwrap();
        for command in ["codex", "claude", "agy"] {
            symlink(&native, fake_bin.join(command)).unwrap();
        }
        let path = format!(
            "{}:{}",
            fake_bin.display(),
            std::env::var("PATH").unwrap_or_default()
        );
        Fixture {
            capture: root.join("capture.jsonl"),
            root,
            path,
            _temp: temp,
        }
    }

    fn bin(command: &str) -> &'static str {
        match command {
            "cx" => env!("CARGO_BIN_EXE_cx"),
            "cl" => env!("CARGO_BIN_EXE_cl"),
            "gm" => env!("CARGO_BIN_EXE_gm"),
            other => panic!("unknown command {other}"),
        }
    }

    fn command(&self, command: &str, args: &[&str]) -> Command {
        let mut c = Command::new(Self::bin(command));
        c.args(args)
            .env("PATH", &self.path)
            .env("AGENT_CAPTURE", &self.capture)
            .env_remove("AGENT_EXIT");
        c
    }

    fn run(&self, command: &str, args: &[&str]) -> Output {
        self.command(command, args).output().unwrap()
    }

    fn captured(&self) -> Vec<Vec<String>> {
        fs::read_to_string(&self.capture)
            .unwrap()
            .lines()
            .map(|l| serde_json::from_str(l).unwrap())
            .collect()
    }

    fn last(&self) -> Vec<String> {
        self.captured().pop().unwrap()
    }
}

fn strs(v: &[&str]) -> Vec<String> {
    v.iter().map(|s| s.to_string()).collect()
}

fn ok(o: &Output) {
    assert_eq!(
        o.status.code(),
        Some(0),
        "stderr: {}",
        String::from_utf8_lossy(&o.stderr)
    );
}

#[test]
fn default_argv_for_all_harnesses() {
    let f = Fixture::new();
    ok(&f.run("cx", &[]));
    assert_eq!(
        f.last(),
        strs(&[
            "--model",
            "gpt-5.6-sol",
            "-c",
            "model_reasoning_effort=\"medium\"",
            "--dangerously-bypass-approvals-and-sandbox",
        ])
    );
    ok(&f.run("cl", &[]));
    assert_eq!(
        f.last(),
        strs(&[
            "--model",
            "opus",
            "--effort",
            "medium",
            "--dangerously-skip-permissions"
        ])
    );
    ok(&f.run("gm", &[]));
    assert_eq!(
        f.last(),
        strs(&["--model", "gemini-3.1-pro", "--dangerously-skip-permissions"])
    );
}

#[test]
fn gemini_models_efforts_and_native_arguments() {
    let f = Fixture::new();
    for (alias, expected) in [
        ("pro", "gemini-3.1-pro"),
        ("flash", "gemini-3.6-flash"),
        ("gemini-3.5-flash", "gemini-3.5-flash"),
    ] {
        ok(&f.run("gm", &[alias]));
        assert_eq!(
            f.last(),
            strs(&["--model", expected, "--dangerously-skip-permissions"])
        );
    }

    // An effort is passed only when it is asked for, alone or after a model.
    ok(&f.run("gm", &["h"]));
    assert_eq!(
        f.last(),
        strs(&[
            "--model",
            "gemini-3.1-pro",
            "--effort",
            "high",
            "--dangerously-skip-permissions",
        ])
    );
    ok(&f.run("gm", &["flash", "low", "--", "--conversation", ""]));
    assert_eq!(
        f.last(),
        strs(&[
            "--model",
            "gemini-3.6-flash",
            "--effort",
            "low",
            "--dangerously-skip-permissions",
            "--conversation",
            "",
        ])
    );

    let before = f.captured().len();
    let o = f.run("gm", &["flash", "bad"]);
    assert_eq!(o.status.code(), Some(2));
    assert!(String::from_utf8_lossy(&o.stderr).contains("unknown effort"));
    assert_eq!(f.captured().len(), before);
    let o = f.run("gm", &["--help"]);
    assert_eq!(o.status.code(), Some(0));
    let out = String::from_utf8_lossy(&o.stdout).into_owned();
    assert!(
        out.contains("Usage: gm [model] [effort]") && out.contains("pro at the model's own effort"),
        "{out}"
    );
}

#[test]
fn model_effort_aliases_and_native_arguments() {
    let f = Fixture::new();
    for (command, alias, expected) in [
        ("cx", "sol", "gpt-5.6-sol"),
        ("cx", "luna", "gpt-5.6-luna"),
        ("cx", "terra", "gpt-5.6-terra"),
        ("cx", "astra", "gpt-6-astra"),
        ("cl", "opus", "opus"),
        ("cl", "sonnet", "sonnet"),
        ("cl", "fable", "fable"),
    ] {
        ok(&f.run(command, &[alias]));
        assert_eq!(f.last()[1], expected);
    }

    let o = f.run(
        "cx",
        &["luna", "xh", "--", "--model", "native-model", "", "--"],
    );
    ok(&o);
    assert_eq!(
        f.last(),
        strs(&[
            "--model",
            "gpt-5.6-luna",
            "-c",
            "model_reasoning_effort=\"xhigh\"",
            "--dangerously-bypass-approvals-and-sandbox",
            "--model",
            "native-model",
            "",
            "--",
        ])
    );

    let o = f.run("cl", &["vendor-model", "h", "--", "--continue"]);
    ok(&o);
    assert_eq!(
        f.last(),
        strs(&[
            "--model",
            "vendor-model",
            "--effort",
            "high",
            "--dangerously-skip-permissions",
            "--continue",
        ])
    );
}

#[test]
fn effort_spellings_and_defaults_model_token() {
    let f = Fixture::new();
    for (spelling, expected) in [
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
    ] {
        ok(&f.run("cx", &[spelling]));
        assert_eq!(
            f.last()[3],
            format!("model_reasoning_effort=\"{expected}\"")
        );
    }

    ok(&f.run("cx", &["defaults"]));
    assert_eq!(
        f.last()[1..4],
        strs(&["defaults", "-c", "model_reasoning_effort=\"medium\""])[..]
    );
}

#[test]
fn help_and_parse_errors_do_not_launch() {
    let f = Fixture::new();
    for command in ["cx", "cl", "gm"] {
        let o = f.run(command, &["--help"]);
        assert_eq!(o.status.code(), Some(0));
        let out = String::from_utf8_lossy(&o.stdout).into_owned();
        assert!(out.contains("Usage:"), "{out}");
        assert!(!out.to_lowercase().contains("config"), "{out}");
    }
    assert!(!Path::new(&f.capture).exists());

    for args in [
        &["one", "two", "three"][..],
        &["--unknown"],
        &["model", "bad"],
        &[""],
    ] {
        let o = f.run("cx", args);
        assert_eq!(o.status.code(), Some(2), "{args:?}");
        assert!(String::from_utf8_lossy(&o.stderr).contains("--help"));
    }
    assert!(!f.capture.exists());
}

#[test]
fn native_status_and_missing_executable_are_preserved() {
    let f = Fixture::new();
    let o = f
        .command("cl", &[])
        .env("AGENT_EXIT", "23")
        .output()
        .unwrap();
    assert_eq!(o.status.code(), Some(23));

    let empty = f.root.join("empty-path");
    fs::create_dir(&empty).unwrap();
    let o = f.command("cx", &[]).env("PATH", &empty).output().unwrap();
    assert_eq!(o.status.code(), Some(127));
    assert!(String::from_utf8_lossy(&o.stderr).contains("codex"));
}
