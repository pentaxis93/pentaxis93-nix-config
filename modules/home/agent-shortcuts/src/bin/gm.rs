use agent_shortcuts::{Harness, run};

fn main() {
    let argv = std::env::args_os()
        .skip(1)
        .map(|a| a.to_string_lossy().into_owned())
        .collect();
    std::process::exit(run(Harness::Gemini, argv));
}
