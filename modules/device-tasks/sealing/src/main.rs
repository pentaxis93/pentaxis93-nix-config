use sealing::{Answer, due, refused, send};
use std::io;
use std::path::Path;
use std::process::exit;
use std::time::{SystemTime, UNIX_EPOCH};

fn main() {
    let mut args = std::env::args_os().skip(1);
    let (Some(exchange), None) = (args.next(), args.next()) else {
        eprintln!("usage: sealing <exchange directory>");
        exit(2);
    };
    let exchange = Path::new(&exchange);
    // sshd puts what the device asked for here; the forced command is
    // this program whatever it asked.
    let word = std::env::var("SSH_ORIGINAL_COMMAND").unwrap_or_default();
    let now = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap_or_default();
    let Answer { status, out, err } = match word.as_str() {
        "due" => due(exchange),
        "send" => send(
            exchange,
            &mut io::stdin().lock(),
            now.as_secs(),
            &format!("{}-{}", std::process::id(), now.subsec_nanos()),
        ),
        _ => refused(2, "the words are due and send"),
    };
    print!("{out}");
    if !err.is_empty() {
        eprintln!("sealing: {err}");
    }
    exit(status.into());
}
