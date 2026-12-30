{ pkgs, self }:
pkgs.testers.runNixOSTest {
  name = "weforge";
  # The fixture configures the package permit through nixpkgs.config.
  node.pkgsReadOnly = false;
  nodes.weforge = {
    imports = [
      self.nixosModules.weforge
      ./fixture.nix
    ];
    # A stand-in for Tailscale, which records each call: a send's bytes are
    # kept under its name, and the inbox is a directory.
    services.tailscale.package = pkgs.writeShellScriptBin "tailscale" ''
      at=/var/lib/tailscale-stand-in
      printf '%s\n' "$*" >> $at/calls
      case "$1 $2" in
        "file cp")
          name=''${3#--name=}
          case $name in
            fails) echo "stand-in: the phone is away" >&2; exit 1 ;;
            stalls) exec sleep 600 ;;
          esac
          cat > "$at/sent/$name" ;;
        "file get")
          shopt -s nullglob
          for f in $at/inbox/*; do
            if [ "''${f##*/}" = stuck ]; then echo "stand-in: one file is stuck" >&2; exit 1; fi
            mv "$f" "$3/"
          done ;;
        *) exit 2 ;;
      esac
    '';
    virtualisation.memorySize = 6144;
    virtualisation.diskSize = 12288;
    users.users.admin = {
      isNormalUser = true;
      uid = 1001;
    };
    # One declared directory that holds a record before the first boot, as
    # the machine's stores did, and one that does not exist.
    pentaxis93.localPaths = [
      "/var/home/pentaxis93/kept"
      "/var/home/pentaxis93/fresh"
      "/var/home/pentaxis93/named-later/store"
    ];
    # One directory under an earlier and a later path, as the city's store is
    # while the city is renamed (change city-name). The test makes it.
    pentaxis93.localPathsEarlier."/var/home/pentaxis93/named-later/store" =
      "/var/home/pentaxis93/named-earlier/store";
    # Rigs' stores, found at each boot by a pattern: one holds a record
    # before the first boot, and the test adds another later.
    pentaxis93.localPathsFound = [ "/var/home/pentaxis93/rigs/*/.beads/dolt" ];
    systemd.tmpfiles.rules = [
      "d /var/home/pentaxis93/kept 0700 pentaxis93 users -"
      "f /var/home/pentaxis93/kept/record 0600 pentaxis93 users - fixture-record"
    ];
    # Made once, before the first boot's copy, and never again: a later boot
    # finds the empty directory its move left, as a real store's does.
    systemd.services.fixture-first-rig = {
      wantedBy = [ "pentaxis93-local-paths.service" ];
      before = [ "pentaxis93-local-paths.service" ];
      after = [ "systemd-tmpfiles-setup.service" ];
      unitConfig.DefaultDependencies = false;
      serviceConfig.Type = "oneshot";
      script = ''
        store=/var/home/pentaxis93/rigs/first/.beads/dolt
        if [ ! -e "$store" ] && [ ! -e "$store.held-locally" ]; then
          install -d -o pentaxis93 -g users -m 0700 /var/home/pentaxis93/rigs /var/home/pentaxis93/rigs/first /var/home/pentaxis93/rigs/first/.beads "$store"
          echo first-record > "$store/record"
          chown pentaxis93:users "$store/record"
        fi
      '';
    };
  };
  testScript = ''
    import datetime as dt
    import json
    import shlex

    weforge.wait_for_unit("multi-user.target")
    weforge.succeed("test \"$(id -u pentaxis93)\" = 1000")
    weforge.succeed("test \"$(getent passwd pentaxis93 | cut -d: -f6)\" = /var/home/pentaxis93")
    weforge.succeed("getent passwd pentaxis93 | cut -d: -f7 | grep -q '/zsh$'")
    weforge.succeed("id -nG pentaxis93 | tr ' ' '\\n' | grep -qx wheel")
    weforge.succeed("id -nG pentaxis93 | tr ' ' '\\n' | grep -qx kvm")
    weforge.succeed("test \"$(stat -c %U /var/home/pentaxis93)\" = pentaxis93")
    weforge.succeed("test -e /var/lib/systemd/linger/pentaxis93")
    weforge.succeed("su - pentaxis93 -c 'sudo -n true'")
    weforge.succeed("grep -qF 'AAAAC3NzaC1lZDI1NTE5AAAAIHgnjHilbHarvrKmFtsDKBWo6zKY3mNm3sEtZNPHVaOy' /etc/ssh/authorized_keys.d/pentaxis93")
    weforge.succeed("grep -qF 'AAAAC3NzaC1lZDI1NTE5AAAAIDhBMUeIzDqGBMRaz8OP7dnSv1xXZS4145xRLx0a7BCI' /etc/ssh/authorized_keys.d/pentaxis93")
    # NixOS also emits a blank line for the empty authorizedKeys.keyFiles list.
    weforge.succeed("test \"$(grep -cv '^[[:space:]]*$' /etc/ssh/authorized_keys.d/pentaxis93)\" -eq 2")

    # A device task's key opens its one program in an account that holds
    # nothing (change device-keys).
    weforge.copy_from_host("${./fixtures/device-tasks/device}", "/root/device-key")
    weforge.succeed("chmod 600 /root/device-key")
    # A call is given no input but what its line adds. Left the test driver's
    # own shell as its input, it now and then leaves the driver waiting for an
    # answer that never comes.
    call = (
        "</dev/null ssh -T -F /dev/null -i /root/device-key -o IdentitiesOnly=yes"
        " -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null"
    )
    box = "/var/lib/device-tasks/sealing"
    # The driver runs each command under errexit and pipefail, so a
    # refusal's status is read with execute, which returns it.
    def status(command):
        return weforge.execute(command, timeout=dt.timedelta(seconds=60))[0]
    weforge.succeed("test \"$(id -nG sealing)\" = sealing")
    weforge.succeed("test \"$(getent passwd sealing | cut -d: -f6)\" = /var/empty")
    weforge.fail("nix config show trusted-users | grep -qw sealing")
    weforge.succeed("id -nG pentaxis93 | tr ' ' '\\n' | grep -qx sealing")
    weforge.succeed("test \"$(stat -c '%U %G %a' /var/lib/device-tasks)\" = 'root root 755'")
    weforge.succeed(f"test \"$(stat -c '%U %G %a' {box})\" = 'pentaxis93 sealing 750'")
    weforge.succeed(f"test \"$(stat -c '%U %G %a' {box}/out)\" = 'pentaxis93 sealing 2750'")
    weforge.succeed(f"test \"$(stat -c '%U %G %a' {box}/in)\" = 'sealing sealing 2770'")
    weforge.succeed("test \"$(grep -cv '^[[:space:]]*$' /etc/ssh/authorized_keys.d/sealing)\" -eq 1")
    weforge.succeed("grep -q '^restrict,from=\"127.0.0.1,::1\",command=\"/nix/store/[^ ]*/bin/sealing /var/lib/device-tasks/sealing\" ssh-ed25519 ' /etc/ssh/authorized_keys.d/sealing")

    # The two words, and nothing else. The due name is written under a
    # umask that gives others nothing, as a session's may be.
    assert status(f"{call} sealing@127.0.0.1 due") == 3
    weforge.succeed(f"su - pentaxis93 -c \"umask 077; printf 'Salt & Void\\n' > {box}/out/due.next; chmod 640 {box}/out/due.next; mv {box}/out/due.next {box}/out/due\"")
    weforge.succeed(f"test \"$(stat -c '%G %a' {box}/out/due)\" = 'sealing 640'")
    assert weforge.succeed(f"{call} sealing@127.0.0.1 due") == "Salt & Void\n"

    # The task's account writes nowhere but in its inward folder.
    weforge.fail(f"runuser -u sealing -- touch {box}/out/x")
    weforge.fail(f"runuser -u sealing -- touch {box}/x")
    weforge.fail("runuser -u sealing -- touch /var/lib/device-tasks/second-copy/in/x")
    assert status(f"{call} sealing@127.0.0.1 'touch /tmp/escaped; echo asked'") == 2
    weforge.fail("test -e /tmp/escaped")
    assert status(f"{call} sealing@127.0.0.1 sh") == 2
    assert status(f"{call} sealing@127.0.0.1") == 2
    assert status(f"{call} sealing@127.0.0.1 'due extra'") == 2

    # No terminal and no forwarding are given.
    # A forced terminal waits on its input, so each is given none.
    assert "PTY allocation request failed" in weforge.execute(f"{call} -tt sealing@127.0.0.1 due </dev/null 2>&1", timeout=dt.timedelta(seconds=60))[1]
    assert "administratively prohibited" in weforge.execute(f"{call} -W 127.0.0.1:22 sealing@127.0.0.1 </dev/null 2>&1", timeout=dt.timedelta(seconds=60))[1]

    # From another address the key is refused.
    other = weforge.succeed("ip -4 -o addr show scope global | awk '{print $4}' | cut -d/ -f1 | head -n 1").strip()
    weforge.fail(f"{call} sealing@{other} due")
    weforge.succeed("journalctl -u sshd --no-pager | grep -q 'not from a permitted host'")

    # One sealing's archive is taken whole, and one with a link is not.
    weforge.succeed("mkdir -p /root/a/sitting-20261127T150800Z/packages && echo log > /root/a/sitting-20261127T150800Z/log.txt")
    weforge.succeed("tar -C /root/a -cf /root/a.tar sitting-20261127T150800Z")
    want = weforge.succeed("sha256sum /root/a.tar | cut -d' ' -f1").strip()
    assert weforge.succeed(f"{call} sealing@127.0.0.1 send < /root/a.tar") == f"sha256 {want}\n"
    weforge.succeed(f"su - pentaxis93 -c 'sha256sum {box}/in/sealing-*-{want[:12]}.tar' | grep -q {want}")
    weforge.succeed("ln -s /etc/passwd /root/a/sitting-20261127T150800Z/link && tar -C /root/a -cf /root/b.tar sitting-20261127T150800Z")
    assert status(f"{call} sealing@127.0.0.1 send < /root/b.tar") == 7
    weforge.succeed(f"test \"$(ls -A {box}/in | wc -l)\" -eq 1")
    # The archive is the task account's file, which rm would ask about.
    weforge.succeed(f"su - pentaxis93 -c 'rm -f {box}/in/sealing-*.tar {box}/out/due'")
    weforge.succeed(f"test -z \"$(ls -A {box}/in)\"")

    # The second copy's account runs the program the consumer gives it.
    assert weforge.succeed(f"{call} second-copy@127.0.0.1 wants") == "stand-in /var/lib/device-tasks/second-copy wants\n"
    weforge.succeed("test \"$(id -nG second-copy)\" = second-copy")

    # A task with no key admits nobody.
    weforge.fail("grep -qsv '^[[:space:]]*$' /etc/ssh/authorized_keys.d/keyless")
    assert status(f"{call} keyless@127.0.0.1 due") == 255

    # Files to and from the phone, by root's service, with no sudo.
    stand_in = "/var/lib/tailscale-stand-in"
    weforge.succeed(f"mkdir -p {stand_in}/sent {stand_in}/inbox && : > {stand_in}/calls")
    def calls():
        return weforge.succeed(f"cat {stand_in}/calls").splitlines()
    def phone(command):
        return weforge.execute("su - pentaxis93 -c " + shlex.quote(command + " 2>&1"), timeout=dt.timedelta(seconds=180))
    weforge.succeed("test \"$(stat -c '%U %a' /run/phone-file.sock)\" = 'pentaxis93 600'")
    weforge.succeed("head -c 5000000 /dev/urandom > /tmp/to-phone")
    assert phone("phone-file send 'a song.mp3' < /tmp/to-phone") == (0, "")
    weforge.succeed(f"cmp /tmp/to-phone '{stand_in}/sent/a song.mp3'")
    assert calls() == ["file cp --name=a song.mp3 - phone.invalid:"], calls()
    # A send that Tailscale refuses before reading it still gives its message.
    assert phone("phone-file send fails < /tmp/to-phone") == (1, "stand-in: the phone is away\n")
    called = calls()
    for name in ['""', "a/b", "-x", "--verbose", "$'two\\nlines'", "$'bell\\a'", "$'\\u0085'", "n" * 256]:
        code, out = phone(f"zsh -c {shlex.quote(f'echo x | phone-file send {name}')}")
        assert code == 2 and "refused" in out, (name, code, out)
    assert calls() == called, calls()
    code, out = phone("echo x | phone-file send stalls")
    assert code == 124 and "two minutes" in out, (code, out)

    # A take with none waiting says nothing. Two files are delivered, the
    # account's own, and one already there is kept beside them.
    weforge.succeed("su - pentaxis93 -c 'mkdir /tmp/from-phone'")
    assert phone("phone-file take /tmp/from-phone") == (0, "")
    weforge.succeed("test -z \"$(ls -A /tmp/from-phone)\"")
    weforge.succeed("su - pentaxis93 -c 'echo earlier > /tmp/from-phone/note.txt'")
    weforge.succeed(f"echo later > {stand_in}/inbox/note.txt && echo two > '{stand_in}/inbox/-two é.txt'")
    code, out = phone("phone-file take /tmp/from-phone")
    assert code == 0 and sorted(out.splitlines()) == ["-two é.txt", "note.txt"], (code, out)
    weforge.succeed("su - pentaxis93 -c 'grep -qx later /tmp/from-phone/note.txt && grep -qx earlier /tmp/from-phone/note.txt.~1~ && grep -qx two \"/tmp/from-phone/-two é.txt\"'")
    weforge.succeed("test \"$(stat -c '%U %a' /tmp/from-phone)\" = 'pentaxis93 755'")
    weforge.succeed("test \"$(stat -c %U /tmp/from-phone/note.txt)\" = pentaxis93")
    weforge.succeed("test \"$(ls -A /tmp/from-phone | wc -l)\" -eq 3")
    # A take that fails part way still delivers what left the inbox.
    weforge.succeed(f"echo first > {stand_in}/inbox/first && echo s > {stand_in}/inbox/stuck")
    code, out = phone("phone-file take /tmp/from-phone")
    assert code == 1 and sorted(out.splitlines()) == ["first", "stand-in: one file is stuck"], (code, out)
    weforge.succeed("grep -qx first /tmp/from-phone/first")
    weforge.succeed(f"rm {stand_in}/inbox/stuck")
    # A directory that cannot take the files is refused before any leaves
    # the inbox, and another account cannot open the socket.
    called = calls()
    weforge.succeed(f"echo kept > {stand_in}/inbox/kept && su - pentaxis93 -c 'mkdir -m 0600 /tmp/unenterable'")
    for refused in ["/tmp/no-such-directory", "/tmp/unenterable", '""']:
        assert phone(f"phone-file take {refused}")[0] == 2
    weforge.fail("su - admin -c 'echo x | phone-file send x'")
    weforge.fail("su - admin -c 'phone-file take /tmp'")
    assert calls() == called, calls()
    weforge.fail("systemctl list-units --failed --plain --no-legend | grep phone-file")

    # OpenSSH releases differ in option-name capitalization in -T output.
    weforge.succeed("sshd -T | grep -qix 'passwordauthentication no'")
    weforge.succeed("test \"$(hostname)\" = weforge")
    # weforge-infra imports the host's module under the machine's earlier
    # name until it takes the new one, so both outputs are kept until then.
    modules = ${builtins.toJSON (builtins.attrNames self.nixosModules)}
    assert "weforge" in modules and "babbie" in modules, modules
    weforge.succeed("nix config show trusted-users | grep -qw pentaxis93")
    weforge.succeed("nix config show experimental-features | grep -qw flakes")
    weforge.succeed("test \"$(timedatectl show -p Timezone --value)\" = UTC")


    # The operator's login shell and lingering user manager share the home environment.
    weforge.wait_for_unit("home-manager-pentaxis93.service", timeout=dt.timedelta(seconds=60))
    # The operator's own way in is SSH. A login reads .zprofile and a command
    # reads .zshenv alone; both find ~/.local/bin, and the login reaches root.
    # The check's test key joins the operator's two, which are counted above.
    weforge.succeed("cat ${./fixtures/device-tasks/device.pub} >> /etc/ssh/authorized_keys.d/pentaxis93")
    login = f"{call} pentaxis93@127.0.0.1"
    asked = "[[ -o login ]] && echo $PATH | tr : '\\n' | grep -qx /var/home/pentaxis93/.local/bin && sudo -n true"
    weforge.succeed(f"{login} <<< {shlex.quote(asked)}")
    weforge.succeed(f"{login} 'echo $PATH' | tr : '\\n' | grep -qx /var/home/pentaxis93/.local/bin")
    weforge.succeed("su - pentaxis93 -c 'git config user.name' | grep -q .")
    weforge.succeed("su - pentaxis93 -c 'test \"$(git config pull.rebase)\" = true'")
    # A branch made from a remote main tracks nothing.
    weforge.succeed("su - pentaxis93 -c 'cd $(mktemp -d) && git init -q r && git -C r commit -q --allow-empty -m x && git clone -q r c && git -C c switch -q -c other origin/main && ! git -C c config branch.other.merge'")
    weforge.succeed("su - pentaxis93 -c 'test \"$(git config --global beads.role)\" = maintainer'")
    weforge.succeed("su - pentaxis93 -c 'ssh -G weforge' | grep -qx 'user pentaxis93'")
    weforge.succeed("su - pentaxis93 -c 'ssh -G weforge' | grep -qx 'hostname weforge.tailee4ebe.ts.net'")
    weforge.fail("su - pentaxis93 -c 'ssh -G weforge' | grep -q '^remotecommand'")
    weforge.succeed("su - pentaxis93 -c 'ssh -G weforge-seat' | grep -qx 'hostname weforge.tailee4ebe.ts.net'")
    weforge.succeed("su - pentaxis93 -c 'ssh -G weforge-seat' | grep -qx 'remotecommand tmux new-session -A -s main'")
    # OpenSSH 10 normalizes RequestTTY yes to true in -G output.
    weforge.succeed("su - pentaxis93 -c 'ssh -G weforge-seat' | grep -Eqx 'requesttty (yes|true)'")
    # A login to this machine never lends it the operator's agent or display,
    # and each alias says so itself: ssh keeps the first value it reads, so
    # a later block that turns forwarding on changes nothing for an alias
    # that sets it, though it would for one left at the default.
    weforge.succeed("su - pentaxis93 -c \"printf 'Include ~/.ssh/config\\nHost *\\n  ForwardAgent yes\\n  ForwardX11 yes\\n' > /tmp/ssh-forwarding-on\"")
    for alias in ["weforge", "weforge-seat"]:
        for config in ["~/.ssh/config", "/tmp/ssh-forwarding-on"]:
            for option in ["forwardagent", "forwardx11"]:
                weforge.succeed(f"su - pentaxis93 -c 'ssh -G -F {config} {alias}' | grep -qx '{option} no'")
    # The machine's earlier name is no alias: it resolves to itself.
    weforge.succeed("su - pentaxis93 -c 'ssh -G babbie' | grep -qx 'hostname babbie'")
    weforge.succeed("su - pentaxis93 -c 'ssh -G babbie-seat' | grep -qx 'hostname babbie-seat'")
    # No alias reaches the operator's devices: each name resolves to itself.
    weforge.succeed("su - pentaxis93 -c 'ssh -G mani' | grep -qx 'hostname mani'")
    weforge.succeed("su - pentaxis93 -c 'ssh -G oreb' | grep -qx 'hostname oreb'")
    weforge.succeed("su - pentaxis93 -c 'echo $PATH' | tr : '\\n' | grep -qx /var/home/pentaxis93/.local/bin")
    weforge.succeed("su - pentaxis93 -c 'test \"$EDITOR\" = hx && command -v \"$EDITOR\"'")
    weforge.succeed("su - pentaxis93 -c 'zsh -ic \"whence -w compdef\"' | grep -qx 'compdef: function'")
    weforge.succeed("su - pentaxis93 -c 'zsh -ic \"alias lg\"' | grep -q lazygit")
    weforge.succeed("su - pentaxis93 -c 'zsh -ic \"print -r -- \\$PROMPT\"' | grep -q '^%K{#2d4f67}%F{#c8c093} %m %f%k '")
    # machinectl shell kept its PTY open after the remote command exited in this VM.
    # su preserves command status and avoids terminal CRLF in the manager environment.
    def as_user(command):
        return "su - pentaxis93 -c " + shlex.quote("XDG_RUNTIME_DIR=/run/user/1000 " + command)

    weforge.succeed(as_user("systemctl --user show-environment") + " | grep '^PATH=' | tr := '\\n' | grep -qx /var/home/pentaxis93/.local/bin")
    weforge.fail("su - pentaxis93 -c 'zsh -ic \"whence -w claude\"' | grep -q function")

    # The terminal environment, pinned harnesses and managed settings.
    tools = "rg fd fzf jq bat lsd zoxide tree curl git gh ssh rsync lazygit hx lf shellcheck gcc make cmake pkg-config clang gdb lldb node npm bun pandoc 7zz atool unzip zip file less rad radicle-node tmux podman-compose rga direnv claude codex agy"
    weforge.succeed(f"su - pentaxis93 -c 'for t in {tools}; do command -v $t >/dev/null || {{ echo missing $t; exit 1; }}; done'")
    weforge.fail("su - pentaxis93 -c 'command -v python3 || command -v uv'")
    weforge.fail("su - pentaxis93 -c 'command -v cargo || command -v rustc || command -v rustup'")
    weforge.succeed("su - pentaxis93 -c 'cc --version | grep -q GCC'")
    weforge.succeed("su - pentaxis93 -c 'clang --version && clang++ --version'")
    weforge.succeed("su - pentaxis93 -c 'claude --version' | grep -qF '2.1.354 (Claude Code)'")
    weforge.succeed("su - pentaxis93 -c 'codex --version' | grep -qF 0.177.1")
    weforge.succeed("su - pentaxis93 -c 'agy --version' | grep -qF 1.5.20")
    # The remote-control daemon is declared on the package Nix holds, under
    # the account's PATH, and starts with the account's manager.
    daemon = as_user("systemctl --user show -p ExecStart,Environment --value antigravity-cli-daemon")
    weforge.succeed(f"{daemon} | grep -qF \"$(su - pentaxis93 -c 'command -v agy' | xargs readlink -f) --model gemini-4-neon-high remote-control serve\"")
    weforge.succeed(f"! {daemon} | grep -q PATH=")
    weforge.succeed("test -e /etc/systemd/user/default.target.wants/antigravity-cli-daemon.service")
    # This account is not signed in: the daemon exits 3 and stops, not failed.
    weforge.succeed(as_user("systemctl --user start antigravity-cli-daemon"))
    weforge.wait_until_succeeds(as_user("systemctl --user show -P ActiveState antigravity-cli-daemon") + " | grep -qx inactive")
    assert weforge.succeed(as_user("systemctl --user show -P ExecMainStatus antigravity-cli-daemon")).strip() == "3"
    assert weforge.succeed(as_user("systemctl --user show -P Result antigravity-cli-daemon")).strip() == "success"
    weforge.fail(as_user("systemctl --user is-failed --quiet antigravity-cli-daemon"))
    weforge.succeed("grep -q 'AGY_CLI_DISABLE_AUTO_UPDATE.*true' \"$(su - pentaxis93 -c 'command -v agy')\"")
    # Every agy run keeps its sign-in in the token file alone, and a start in
    # the crafting circle's project names the circle's model.
    weforge.succeed("grep -q 'AGY_CLI_FORCE_FILE_TOKEN_STORAGE.*true' \"$(su - pentaxis93 -c 'command -v agy')\"")
    weforge.succeed("grep -qF 'circle_model=gemini-4-neon-high' \"$(su - pentaxis93 -c 'command -v agy')\"")

    # Auto mode's terminal sandbox reads the Nix store, where agy's loader
    # is, and the system profile, through which PATH and SHELL reach the
    # tools: the account's manager merged both reads into the CLI's settings
    # as it started, ahead of the daemon.
    agy_settings = "/var/home/pentaxis93/.gemini/antigravity-cli/settings.json"
    reads = '["read_file(/nix/store)","read_file(/run/current-system)"]'
    weforge.succeed("test -e /etc/systemd/user/default.target.wants/antigravity-sandbox-reads.service")
    weforge.succeed(as_user("systemctl --user show -P Wants antigravity-cli-daemon") + " | grep -qw antigravity-sandbox-reads.service")
    for unit in ["antigravity-cli-daemon.service", "gascity.service", "tmux.service"]:
        weforge.succeed(as_user("systemctl --user show -P Before antigravity-sandbox-reads") + f" | grep -qw {unit}")
    weforge.wait_until_succeeds(f"jq -e --argjson r '{reads}' '($r - .permissions.allow) == []' {agy_settings}")
    # An empty file holds no settings: the merge writes the reads into it.
    weforge.succeed(f"su - pentaxis93 -c {shlex.quote(f': > {agy_settings}')}")
    weforge.succeed(as_user("systemctl --user start antigravity-sandbox-reads"))
    weforge.succeed(f"jq -e --argjson r '{reads}' '.permissions.allow == $r' {agy_settings}")
    # The merge keeps the account's own settings and rules, adds a read that
    # is missing once, and leaves a file that holds both as it is.
    seeded = '{"agentMode":"auto","permissions":{"allow":["command(git status)","read_file(/nix/store)"],"deny":["command(rm)"]}}'
    weforge.succeed(f"su - pentaxis93 -c {shlex.quote(f'printf %s {shlex.quote(seeded)} > {agy_settings}')}")
    weforge.succeed(as_user("systemctl --user start antigravity-sandbox-reads"))
    weforge.succeed(f"jq -e '.agentMode == \"auto\" and .permissions.deny == [\"command(rm)\"] and .permissions.allow == [\"command(git status)\", \"read_file(/nix/store)\", \"read_file(/run/current-system)\"]' {agy_settings}")
    merged = weforge.succeed(f"stat -c %i:%Y {agy_settings}")
    weforge.succeed("sleep 1")
    weforge.succeed(as_user("systemctl --user start antigravity-sandbox-reads"))
    assert weforge.succeed(f"stat -c %i:%Y {agy_settings}") == merged
    # Settings that are not one JSON object are left untouched, and the unit
    # fails without a file left beside them.
    for bad in [chr(123), '{"a":1} {"b":2}']:
        weforge.succeed(f"su - pentaxis93 -c {shlex.quote(f'printf %s {shlex.quote(bad)} > {agy_settings}')}")
        weforge.fail(as_user("systemctl --user start antigravity-sandbox-reads"))
        weforge.succeed(f"test \"$(cat {agy_settings})\" = {shlex.quote(bad)}")
        weforge.succeed(f"test \"$(ls -A $(dirname {agy_settings}) | grep -c '^settings.json')\" = 1")
        weforge.succeed(as_user("systemctl --user reset-failed antigravity-sandbox-reads"))
    weforge.succeed(f"rm {agy_settings}")

    # agy's global skills hold no link into the private sigil-craft clone,
    # and no unit of the account's makes one: a clone's skills reach agy only
    # where a workspace gives them.
    agy_skills = "/var/home/pentaxis93/.gemini/config/skills"
    skill_source = "/var/home/pentaxis93/src/sigil-craft/skills"
    # systemctl fails a pattern that matches no unit file; the manager itself
    # answered show-environment above.
    _, units = weforge.execute(as_user("systemctl --user list-unit-files --no-legend 'agy-skill-links*'"))
    assert units.strip() == "", units
    weforge.succeed(f"su - pentaxis93 -c 'mkdir -p {skill_source}/probe && touch {skill_source}/probe/SKILL.md'")
    weforge.succeed("sleep 5")
    weforge.succeed(f"test -z \"$(find {agy_skills} -lname '/var/home/pentaxis93/src/sigil-craft*' 2>/dev/null)\"")
    weforge.succeed(f"test ! -e {agy_skills}/probe")
    weforge.succeed("su - pentaxis93 -c 'rm -r /var/home/pentaxis93/src/sigil-craft'")
    weforge.succeed("su - pentaxis93 -c 'gh --version'")
    weforge.succeed("jq -e 'type == \"object\"' /etc/claude-code/managed-settings.d/pentaxis93.json")
    weforge.succeed("jq -e '.env.DISABLE_AUTOUPDATER == \"1\" and .statusLine.type == \"command\"' /etc/claude-code/managed-settings.d/pentaxis93.json")
    # No session is offered the accounts' personal services. Claude Code
    # merges the drop-ins in order, so the merged object is read; Codex is
    # asked against the flag that would turn each feature back on.
    weforge.succeed("jq -se 'reduce .[] as $f ({}; . * $f) | .disableClaudeAiConnectors == true and .isolatePeerMachines == true and any(.deniedMcpServers[]; .serverName == \"claude-artifacts\") and ([\"RemoteTrigger\", \"mcp__claude-artifacts\", \"Artifact\"] - .permissions.deny) == []' /etc/claude-code/managed-settings.d/*.json")
    for feature in ["apps", "remote_plugin"]:
        weforge.succeed(f"su - pentaxis93 -c 'codex --enable {feature} features list' | grep -qE '^{feature} .* false$'")
    # A session's plugins and session-start hooks come from whatever starts it,
    # such as Gas City; the machine adds none.
    weforge.succeed("jq -se '[.[] | .enabledPlugins, .extraKnownMarketplaces, .hooks.SessionStart] | all(. == null)' /etc/claude-code/managed-settings.d/*.json")
    weforge.fail("test -e /etc/claude-code/managed-settings.d/weforge-method.json")
    weforge.succeed("nix config show substituters | grep -qF https://cache.numtide.com")
    weforge.succeed("test -e /lib64/ld-linux-x86-64.so.2")

    # The editors' and tools' configurations in the operator's home.
    for f in ["helix/config.toml", "helix/languages.toml", "lazygit/config.yml", "lf/lfrc", "lf/preview", "lf/cleaner", "lf/icons"]:
        weforge.succeed(f"test -s /var/home/pentaxis93/.config/{f}")
    weforge.succeed("test -x /var/home/pentaxis93/.config/lf/preview")
    weforge.succeed("test -x /var/home/pentaxis93/.config/lf/cleaner")
    weforge.succeed("bash ${../tests/lf-cleaner.sh} /var/home/pentaxis93/.config/lf/cleaner")
    weforge.succeed("jq -e '.browser.launchOptions.channel == \"chromium\"' /var/home/pentaxis93/.playwright/cli.config.json")
    weforge.fail("grep -rqi chezmoi /var/home/pentaxis93/.config/lf/lfrc")
    weforge.succeed("su - pentaxis93 -c 'hx --health >/dev/null'")

    # The Claude Code status line and writable Codex settings.
    weforge.succeed("echo '{\"model\":{\"display_name\":\"Opus\"}}' | su - pentaxis93 -c 'sh ~/.claude/statusline-command.sh' | grep -q Opus")
    weforge.succeed("su - pentaxis93 -c 'grep -qx \"check_for_update_on_startup = false\" ~/.codex/config.toml'")
    weforge.succeed("test ! -L /var/home/pentaxis93/.codex/config.toml")

    # The workspace and Claude Code worktree hooks use the bounded datasets.
    for d in ["/var/mnt/scratch", "/var/mnt/worktrees"]:
        weforge.succeed(f"test \"$(stat -c %U {d})\" = pentaxis93")
    weforge.succeed("grep -qx 'worktrees = \"/var/mnt/worktrees\"' /var/home/pentaxis93/.config/weforge/workspace.toml")
    weforge.succeed("grep -qx 'scratch = \"/var/mnt/scratch\"' /var/home/pentaxis93/.config/weforge/workspace.toml")
    weforge.succeed("grep -qx 'format_version = 1' /var/home/pentaxis93/.config/weforge/workspace.toml")
    weforge.succeed("jq -e '.hooks.WorktreeCreate[0].hooks[0].type == \"command\" and .hooks.WorktreeRemove[0].hooks[0].type == \"command\"' /etc/claude-code/managed-settings.d/pentaxis93.json")
    create_hook = weforge.succeed("jq -r '.hooks.WorktreeCreate[0].hooks[0].command' /etc/claude-code/managed-settings.d/pentaxis93.json").strip()
    create_command = "mkdir -p ~/src/demo && cd ~/src/demo && git init -q && git commit -q --allow-empty -m x && " + "jq -n --arg cwd \"$PWD\" '{name: \"vm\", cwd: $cwd}' | " + shlex.quote(create_hook)
    weforge.succeed("su - pentaxis93 -c " + shlex.quote(create_command) + " | grep -qx /var/mnt/worktrees/demo/vm")

    # playwright-cli uses nixpkgs' Playwright browsers.
    weforge.succeed("su - pentaxis93 -c 'cd $(mktemp -d) && env -u PLAYWRIGHT_BROWSERS_PATH playwright-cli -s=vm-check open about:blank'")

    # The Radicle node runs as the account's own service.
    # This snake-oil fixture key is public by design and is never a real identity.
    FIXTURE_DID = "did:key:z6MkjTDLa4SnnqpU9Ajx6MCXJNiz7oFb4Fa1QsBykgWFegQm"
    weforge.succeed(as_user("systemctl --user is-system-running --wait") + " || true")
    weforge.fail(as_user("systemctl --user is-failed radicle-node"))
    weforge.succeed(as_user("systemctl --user show radicle-node -p ConditionResult") + " | grep -qx ConditionResult=no")
    weforge.succeed("install -d -o pentaxis93 -m 0700 /var/home/pentaxis93/.radicle/keys")
    weforge.copy_from_host("${./fixtures/radicle/radicle}", "/var/home/pentaxis93/.radicle/keys/radicle")
    weforge.copy_from_host("${./fixtures/radicle/radicle.pub}", "/var/home/pentaxis93/.radicle/keys/radicle.pub")
    weforge.succeed("chown -R pentaxis93 /var/home/pentaxis93/.radicle && chmod 0600 /var/home/pentaxis93/.radicle/keys/radicle")
    weforge.succeed(as_user("systemctl --user start --no-block radicle-node"))
    weforge.sleep(duration=dt.timedelta(seconds=10))
    weforge.fail(as_user("systemctl --user is-failed radicle-node"))
    weforge.succeed("test \"$(" + as_user("systemctl --user show radicle-node -p NRestarts --value") + " | tr -d '\\r')\" -gt 0")
    weforge.succeed("ip addr add 192.0.2.10/32 dev lo")
    weforge.wait_until_succeeds(as_user("systemctl --user is-active radicle-node"), timeout=dt.timedelta(seconds=60))
    weforge.succeed(f"su - pentaxis93 -c 'rad self --did' | grep -qx {FIXTURE_DID}")
    weforge.succeed("su - pentaxis93 -c 'rad config get node.alias' | grep -qx weforge")
    weforge.succeed("su - pentaxis93 -c 'rad config get node.seedingPolicy.default' | grep -qx block")
    weforge.succeed("test \"$(stat -c %a /var/home/pentaxis93/.radicle/config.json)\" = 644")
    node_pid = weforge.succeed(as_user("systemctl --user show radicle-node -p MainPID --value")).strip()
    assert int(node_pid) > 0
    weforge.succeed(as_user("systemctl --user kill -s KILL radicle-node"))
    weforge.wait_until_succeeds(as_user("sh -c " + shlex.quote(
        f"pid=$(systemctl --user show radicle-node -p MainPID --value); "
        f"test \"$pid\" -gt 0 && test \"$pid\" != {node_pid} && systemctl --user is-active radicle-node"
    )), timeout=dt.timedelta(seconds=60))
    weforge.wait_until_succeeds("su - pentaxis93 -c 'rad node status'", timeout=dt.timedelta(seconds=60))
    weforge.succeed(as_user("systemctl --user cat radicle-node") + " | grep -qx ConditionUser=pentaxis93")

    # The library: the read-only archive, the reading tools and the catalogue's copy.
    weforge.succeed("id -nG pentaxis93 | tr ' ' '\\n' | grep -qx library")
    weforge.succeed("test \"$(stat -c %U:%G:%a /var/lib/library)\" = root:library:750")
    weforge.succeed("test \"$(stat -c %U:%G:%a /var/lib/library/originals)\" = root:library:750")
    weforge.succeed("test \"$(stat -c %U:%G:%a /var/lib/library/.staging)\" = root:root:700")
    weforge.wait_for_unit("library-originals.mount")
    weforge.succeed("findmnt -no OPTIONS /library/originals | tr , '\\n' | grep -qx ro")
    # python3 is on neither root's nor the login's path, so the store's runs the fixture maker.
    weforge.succeed("${pkgs.python3}/bin/python3 ${../modules/library/make-fixture.py} ncx /var/lib/library/originals/fixture.epub")
    weforge.succeed("chown root:library /var/lib/library/originals/fixture.epub && chmod 0440 /var/lib/library/originals/fixture.epub")
    weforge.succeed("su - pentaxis93 -c 'unzip -p /library/originals/fixture.epub OEBPS/ch1.xhtml' | grep -q 'outbox fixture phrase'")
    weforge.succeed("su - pentaxis93 -c 'epub-utils /library/originals/fixture.epub toc --format raw' | grep -q 'ch1.xhtml#fixture'")
    weforge.succeed("su - pentaxis93 -c \"rga --glob '*.epub' -l 'outbox fixture' /library/originals\" | grep -qx /library/originals/fixture.epub")
    # The sessions read through the account's user manager, not a fresh login.
    weforge.succeed(as_user("systemd-run --user --wait --pipe --quiet unzip -p /library/originals/fixture.epub OEBPS/ch1.xhtml") + " | grep -q 'outbox fixture phrase'")
    # Only the group reads a book.
    weforge.fail("su - admin -c 'cat /library/originals/fixture.epub'")
    weforge.fail("su - pentaxis93 -c 'touch /library/originals/new.epub'")
    weforge.fail("su - pentaxis93 -c 'rm -f /library/originals/fixture.epub'")
    weforge.fail("su - pentaxis93 -c 'chmod u+w /library/originals/fixture.epub'")
    weforge.fail("su - pentaxis93 -c 'ls /var/lib/library/.staging'")
    # Even root cannot write through the reading path.
    weforge.fail("touch /library/originals/new.epub")
    weforge.succeed(as_user("systemctl --user is-active library-catalogue.timer"))
    # With no library in the node's storage the refresh is skipped, not failed.
    weforge.succeed(as_user("systemctl --user start library-catalogue.service"))
    weforge.succeed(as_user("systemctl --user show -P ConditionResult library-catalogue.service") + " | grep -qx no")
    weforge.fail("test -e /var/home/pentaxis93/.local/share/library")
    # Storage that holds the library but no main fails, so a broken copy is seen.
    weforge.succeed("su - pentaxis93 -c 'git init -q --bare ~/.radicle/storage/z3CKpnsm2h5Vp9QC15NMWMfdTUVTS'")
    weforge.fail(as_user("systemctl --user start library-catalogue.service"))
    weforge.succeed("su - pentaxis93 -c " + shlex.quote(
        "set -e; s=$HOME/.radicle/storage/z3CKpnsm2h5Vp9QC15NMWMfdTUVTS; "
        + "w=$(mktemp -d); cd \"$w\"; git init -q -b main; echo fixture-catalogue > CATALOGUE.md; "
        + "git add CATALOGUE.md; git -c user.name=fixture -c user.email=fixture@invalid -c commit.gpgsign=false commit -qm fixture; "
        + "git push -q \"$s\" main"))
    weforge.succeed(as_user("systemctl --user reset-failed library-catalogue.service"))
    weforge.succeed(as_user("systemctl --user start library-catalogue.service"))
    weforge.succeed("su - pentaxis93 -c 'grep -qx fixture-catalogue ~/.local/share/library/CATALOGUE.md'")
    weforge.succeed("test \"$(stat -c %a /var/home/pentaxis93/.local/share/library)\" = 700")
    # A second run converges on the same main, and a stray file is cleaned away.
    weforge.succeed("su - pentaxis93 -c 'touch ~/.local/share/library/stray'")
    weforge.succeed(as_user("systemctl --user start library-catalogue.service"))
    weforge.fail("test -e /var/home/pentaxis93/.local/share/library/stray")
    # The copy follows main when it moves, over a tracked file changed in the copy.
    weforge.succeed("su - pentaxis93 -c " + shlex.quote(
        "set -e; s=$HOME/.radicle/storage/z3CKpnsm2h5Vp9QC15NMWMfdTUVTS; "
        + "w=$(mktemp -d); git clone -q \"$s\" \"$w\"; cd \"$w\"; echo fixture-catalogue-2 > CATALOGUE.md; "
        + "git -c user.name=fixture -c user.email=fixture@invalid -c commit.gpgsign=false commit -qam fixture-2; "
        + "git push -q \"$s\" main; echo local-edit > ~/.local/share/library/CATALOGUE.md"))
    weforge.succeed(as_user("systemctl --user start library-catalogue.service"))
    weforge.succeed("su - pentaxis93 -c 'grep -qx fixture-catalogue-2 ~/.local/share/library/CATALOGUE.md'")
    weforge.fail(as_user("systemctl --user is-failed library-catalogue.service"))

    # The reference: the read-only archive, its working directories and the PDF tools.
    weforge.succeed("id -nG pentaxis93 | tr ' ' '\\n' | grep -qx gold-reference")
    for path, want in [
        ("/var/lib/gold-reference", "root:gold-reference:750"),
        ("/var/lib/gold-reference/originals", "root:gold-reference:750"),
        ("/var/lib/gold-reference/text", "root:gold-reference:750"),
        ("/var/lib/gold-reference/.staging", "root:root:700"),
        ("/var/lib/gold-reference/incoming", "pentaxis93:users:700"),
        ("/var/lib/gold-reference/scratch", "pentaxis93:users:700"),
        ("/gold-reference", "root:root:755"),
    ]:
        weforge.succeed(f"test \"$(stat -c %U:%G:%a {path})\" = {want}")
    # systemd-escape -p --suffix=mount /gold-reference/originals names the unit.
    weforge.succeed("test \"$(systemd-escape -p --suffix=mount /gold-reference/originals)\" = 'gold\\x2dreference-originals.mount'")
    for part in ["originals", "text"]:
        weforge.wait_for_unit(f"gold\\x2dreference-{part}.mount")
        weforge.succeed(f"findmnt -no OPTIONS /gold-reference/{part} | tr , '\\n' | grep -qx ro")
    weforge.succeed("${pkgs.python3}/bin/python3 ${../modules/gold-reference/make-fixture.py} /var/lib/gold-reference/originals/fixture.pdf")
    weforge.succeed("chown root:gold-reference /var/lib/gold-reference/originals/fixture.pdf && chmod 0440 /var/lib/gold-reference/originals/fixture.pdf")
    weforge.succeed("su - pentaxis93 -c 'pdftotext -enc UTF-8 /gold-reference/originals/fixture.pdf -' | grep -q 'gold fixture phrase'")
    # The sessions read through the account's user manager, not a fresh login.
    weforge.succeed(as_user("systemd-run --user --wait --pipe --quiet pdftotext -enc UTF-8 /gold-reference/originals/fixture.pdf -") + " | grep -q 'gold fixture phrase'")
    weforge.succeed("su - pentaxis93 -c 'tesseract --list-langs' | grep -qx eng")
    # Only the group reads an original, and nobody writes through the mount.
    weforge.fail("su - admin -c 'cat /gold-reference/originals/fixture.pdf'")
    weforge.fail("su - pentaxis93 -c 'touch /gold-reference/originals/new.pdf'")
    weforge.fail("su - pentaxis93 -c 'touch /gold-reference/text/new.txt'")
    weforge.fail("su - pentaxis93 -c 'rm -f /gold-reference/originals/fixture.pdf'")
    weforge.fail("su - pentaxis93 -c 'chmod u+w /gold-reference/originals/fixture.pdf'")
    weforge.fail("su - pentaxis93 -c 'ls /var/lib/gold-reference/.staging'")
    weforge.fail("touch /gold-reference/originals/new.pdf")
    weforge.fail("touch /gold-reference/text/new.txt")
    weforge.succeed("test -e /gold-reference/originals/fixture.pdf")
    # The account's own working directories, which admin cannot list.
    for d in ["incoming", "scratch"]:
        weforge.succeed(f"su - pentaxis93 -c 'touch /var/lib/gold-reference/{d}/probe && rm /var/lib/gold-reference/{d}/probe'")
        weforge.fail(f"su - admin -c 'ls /var/lib/gold-reference/{d}'")
    # scratch is emptied at every boot.
    weforge.succeed("systemd-tmpfiles --cat-config | grep -Eqx 'D +/var/lib/gold-reference/scratch +0700 +pentaxis93 +users +-'")
    weforge.succeed("rm /var/lib/gold-reference/originals/fixture.pdf")

    # The readers' copy of the reference's main, kept as the library's.
    weforge.succeed(as_user("systemctl --user is-active gold-reference-catalogue.timer"))
    # With no reference in the node's storage the refresh is skipped, not failed.
    weforge.succeed(as_user("systemctl --user start gold-reference-catalogue.service"))
    weforge.succeed(as_user("systemctl --user show -P ConditionResult gold-reference-catalogue.service") + " | grep -qx no")
    weforge.fail("test -e /var/home/pentaxis93/.local/share/gold-reference")
    # Storage that holds the reference but no main fails, so a broken copy is seen.
    weforge.succeed("su - pentaxis93 -c 'git init -q --bare ~/.radicle/storage/z4CFipUnJ4Rro8efS5ypuJMK9Xwrx'")
    weforge.fail(as_user("systemctl --user start gold-reference-catalogue.service"))
    weforge.succeed("su - pentaxis93 -c " + shlex.quote(
        "set -e; s=$HOME/.radicle/storage/z4CFipUnJ4Rro8efS5ypuJMK9Xwrx; "
        + "w=$(mktemp -d); cd \"$w\"; git init -q -b main; echo fixture-reference > CATALOGUE.md; "
        + "git add CATALOGUE.md; git -c user.name=fixture -c user.email=fixture@invalid -c commit.gpgsign=false commit -qm fixture; "
        + "git push -q \"$s\" main"))
    weforge.succeed(as_user("systemctl --user reset-failed gold-reference-catalogue.service"))
    weforge.succeed(as_user("systemctl --user start gold-reference-catalogue.service"))
    weforge.succeed("su - pentaxis93 -c 'grep -qx fixture-reference ~/.local/share/gold-reference/CATALOGUE.md'")
    weforge.succeed("test \"$(stat -c %a /var/home/pentaxis93/.local/share/gold-reference)\" = 700")
    weforge.fail(as_user("systemctl --user is-failed gold-reference-catalogue.service"))

    # The import: root takes the kept files the merged inventory names, and
    # reads the inventory and every source as the account.
    reference = "/var/home/pentaxis93/.radicle/storage/z4CFipUnJ4Rro8efS5ypuJMK9Xwrx"
    download = "/var/home/pentaxis93/fixture-download"
    weforge.succeed(f"su - pentaxis93 -c 'git init -q --bare {reference} && mkdir -p {download}/Books'")
    weforge.succeed(f"su - pentaxis93 -c '${pkgs.python3}/bin/python3 ${../modules/gold-reference/make-fixture.py} \"{download}/Books/0001 Fixture.pdf\"'")
    weforge.succeed("su - pentaxis93 -c " + shlex.quote("printf '0001\\tA fixture page.\\n0002\\tThe gold fixture phrase.\\n' > '/var/lib/gold-reference/incoming/0001 Fixture.txt'"))
    def digest(path):
        return weforge.succeed(f"sha256sum {shlex.quote(path)} | cut -d' ' -f1").strip()
    def size(path):
        return int(weforge.succeed(f"stat -c %s {shlex.quote(path)}").strip())
    def kept_entry(name, sha256, size, text=None):
        return {"path": f"Books/{name}", "name": name, "bytes": size, "sha256": sha256, "md5": "", "verdict": "his", "evidence": "", "kind": "teaching", "collection": "books", "kept": True, "reason": "", "text": None if text is None else {"source": "drawn", "tool": "fixture", "sha256": text, "pages": 2, "chars": 0, "thin": []}, "awaiting": False}
    def publish(entries):
        inventory = json.dumps({"download": "~/fixture-download", "files": entries}, indent=2)
        weforge.succeed("su - pentaxis93 -c " + shlex.quote(
            f"set -e; w=$(mktemp -d); cd \"$w\"; git init -q -b main; git fetch -q {reference} main 2>/dev/null && git reset -q --hard FETCH_HEAD || true; "
            + f"printf '%s\\n' {shlex.quote(inventory)} > inventory.json; git add inventory.json; "
            + "git -c user.name=fixture -c user.email=fixture@invalid -c commit.gpgsign=false commit -qm inventory; "
            + f"git push -q -f {reference} main"))
        return weforge.succeed(f"su - pentaxis93 -c 'git --git-dir={reference} rev-parse refs/heads/main'").strip()
    def run_import():
        return weforge.execute("gold-reference-import", timeout=dt.timedelta(seconds=120))
    original = digest(f"{download}/Books/0001 Fixture.pdf")
    text = digest("/var/lib/gold-reference/incoming/0001 Fixture.txt")
    entries = [kept_entry("0001 Fixture.pdf", original, size(f"{download}/Books/0001 Fixture.pdf"), text)]
    commit = publish(entries)
    code, out = run_import()
    assert code == 0, out
    assert out.splitlines() == [f"inventory: {commit}", "done: 0001 Fixture.pdf", "done: 0001 Fixture.txt", "done: incoming emptied"], out
    weforge.succeed("test \"$(stat -c %U:%G:%a '/var/lib/gold-reference/originals/0001 Fixture.pdf')\" = root:gold-reference:440")
    weforge.succeed("test \"$(stat -c %U:%G:%a '/var/lib/gold-reference/text/0001 Fixture.txt')\" = root:gold-reference:440")
    weforge.succeed(f"test \"$(stat -c %i '/var/lib/gold-reference/originals/0001 Fixture.pdf')\" != \"$(stat -c %i '{download}/Books/0001 Fixture.pdf')\"")
    weforge.succeed("su - pentaxis93 -c \"grep -q 'gold fixture phrase' '/gold-reference/text/0001 Fixture.txt'\"")
    weforge.succeed("test -z \"$(ls -A /var/lib/gold-reference/incoming)\"")
    # A second run finds everything in and changes nothing.
    code, out = run_import()
    assert code == 0, out
    assert out.splitlines()[1:] == ["unchanged: 0001 Fixture.pdf", "unchanged: 0001 Fixture.txt", "done: incoming emptied"], out
    listing = weforge.succeed("ls -lAi --time-style=full-iso /var/lib/gold-reference/originals /var/lib/gold-reference/text")
    # A wrong digest fails and leaves the archive as it was.
    weforge.succeed(f"su - pentaxis93 -c 'printf other > \"{download}/Books/0002 Wrong.pdf\"'")
    publish(entries + [kept_entry("0002 Wrong.pdf", "0" * 64, size(f"{download}/Books/0002 Wrong.pdf"))])
    code, out = run_import()
    assert code == 1 and "failed: 0002 Wrong.pdf digest" in out.splitlines(), out
    # A name the archive holds with other bytes is refused, and kept.
    weforge.succeed(f"su - pentaxis93 -c 'printf new > \"{download}/Books/0003 Present.pdf\"'")
    weforge.succeed("printf old > '/var/lib/gold-reference/originals/0003 Present.pdf'")
    publish(entries + [kept_entry("0003 Present.pdf", digest(f"{download}/Books/0003 Present.pdf"), size(f"{download}/Books/0003 Present.pdf"))])
    code, out = run_import()
    assert code == 3 and "refused: 0003 Present.pdf present and different" in out.splitlines(), out
    weforge.succeed("test \"$(cat '/var/lib/gold-reference/originals/0003 Present.pdf')\" = old")
    weforge.succeed("rm '/var/lib/gold-reference/originals/0003 Present.pdf'")
    assert weforge.succeed("ls -lAi --time-style=full-iso /var/lib/gold-reference/originals /var/lib/gold-reference/text") == listing
    # A link the account plants to a file only root reads opens nothing,
    # though the inventory gives that file's own digest.
    weforge.succeed("printf secret > /root/secret && chmod 0600 /root/secret")
    weforge.succeed(f"su - pentaxis93 -c 'ln -s /root/secret \"{download}/Books/0004 Secret.pdf\"'")
    publish(entries + [kept_entry("0004 Secret.pdf", digest("/root/secret"), size("/root/secret"))])
    code, out = run_import()
    assert code == 1 and "failed: 0004 Secret.pdf unreadable" in out.splitlines(), out
    weforge.succeed("test ! -e '/var/lib/gold-reference/originals/0004 Secret.pdf'")
    weforge.succeed("test -z \"$(ls -A /var/lib/gold-reference/.staging)\"")
    assert weforge.succeed("ls -lAi --time-style=full-iso /var/lib/gold-reference/originals /var/lib/gold-reference/text") == listing
    # Only root runs it.
    assert status("su - pentaxis93 -c gold-reference-import") == 2

    # The account asks for it, and gets its outcome: a success and a failure.
    weforge.succeed("test \"$(stat -c '%U %a' /run/gold-reference-import.sock)\" = 'pentaxis93 600'")
    def ask():
        return weforge.execute("su - pentaxis93 -c 'gold-reference-import-ask 2>&1'", timeout=dt.timedelta(seconds=120))
    commit = publish(entries)
    code, out = ask()
    assert code == 0, out
    assert out.splitlines() == [f"inventory: {commit}", "unchanged: 0001 Fixture.pdf", "unchanged: 0001 Fixture.txt", "done: incoming emptied"], out
    # Asked while a run would succeed, so that a refusal is the socket's.
    weforge.fail("su - admin -c gold-reference-import-ask")
    assert status("su - pentaxis93 -c 'gold-reference-import-ask extra'") == 2
    publish(entries + [kept_entry("0002 Wrong.pdf", "0" * 64, size(f"{download}/Books/0002 Wrong.pdf"))])
    code, out = ask()
    assert code == 1 and "failed: 0002 Wrong.pdf digest" in out.splitlines(), out
    weforge.fail("systemctl list-units --failed --plain --no-legend | grep gold-reference-import")

    # The seat starts at boot with the login environment and survives a pane's death.
    weforge.wait_until_succeeds(as_user("systemctl --user is-active tmux"), timeout=dt.timedelta(seconds=60))
    weforge.succeed(as_user("systemctl --user show tmux -p OOMPolicy") + " | grep -qx OOMPolicy=continue")
    weforge.succeed(as_user("systemctl --user cat tmux") + " | grep -qx X-RestartIfChanged=false")
    weforge.succeed(as_user("systemctl --user cat tmux") + " | grep -qx X-StopIfChanged=false")
    weforge.succeed("su - pentaxis93 -c 'tmux has-session -t main'")
    weforge.succeed("su - pentaxis93 -c 'tmux show-environment -g PATH' | tr := '\\n' | grep -qx /var/home/pentaxis93/.local/bin")
    # With no attached client, run-shell output need not reach the CLI; observe a pane instead.
    weforge.succeed(as_user("tmux new-window -d -t main " + shlex.quote("command -v clip-copy > /tmp/tmux-seat-path")))
    weforge.wait_until_succeeds("grep -qx /var/home/pentaxis93/.local/bin/clip-copy /tmp/tmux-seat-path")
    weforge.succeed("su - pentaxis93 -c 'tmux show -gv destroy-unattached' | grep -qx off")
    weforge.succeed("su - pentaxis93 -c 'tmux show -gv mouse' | grep -qx off")
    weforge.succeed("loginctl enable-linger admin && sleep 3 && ! pgrep -u admin -x tmux")
    tmux_pid = weforge.succeed(as_user("tmux display -p '#{pid}'")).strip()
    weforge.succeed("su - pentaxis93 -c 'tmux new-window -d -t main \"sleep 600\"'")
    weforge.wait_until_succeeds("pgrep -u pentaxis93 -f '^sleep 600$'")
    # Killing one process in the cgroup leaves the server and session up.
    # The OOMPolicy assertion above pins the policy for an actual OOM event.
    weforge.succeed("pkill -KILL -u pentaxis93 -f 'sleep 600'")
    weforge.succeed("su - pentaxis93 -c 'tmux has-session -t main'")
    assert weforge.succeed(as_user("tmux display -p '#{pid}'")).strip() == tmux_pid

    # Gas City: the pinned binary, its tools, the supervisor and the layout.
    weforge.succeed("su - pentaxis93 -c 'gc version' | grep -Fqx ${self.nixosConfigurations.weforge.config.pentaxis93.gascity.package.version}")
    weforge.succeed("su - pentaxis93 -c 'for t in gc tmux jq git flock pgrep lsof bd dolt; do command -v $t >/dev/null || { echo missing $t; exit 1; }; done'")
    weforge.succeed("su - pentaxis93 -c 'test \"$GC_SUPERVISOR_SYSTEMD_UNIT\" = gascity.service && test \"$GC_SUPERVISOR_SYSTEMD_SCOPE\" = user'")
    weforge.wait_until_succeeds(as_user("systemctl --user is-active gascity"), timeout=dt.timedelta(seconds=60))
    weforge.succeed(as_user("gc supervisor status"))
    # A deploy must not take the city's sessions down with the unit.
    weforge.succeed(as_user("systemctl --user cat gascity") + " | grep -qx X-RestartIfChanged=false")
    weforge.succeed(as_user("systemctl --user show gascity -p KillMode") + " | grep -qx KillMode=process")
    # The supervisor signals systemd after each reconcile; one that stops
    # signalling is stopped by the signal it answers by its preserve path
    # (SIGTERM, 15) and started again, as is one that exits cleanly by mistake.
    for prop, value in [("Type", "notify"), ("NotifyAccess", "main"), ("WatchdogUSec", "10min"), ("WatchdogSignal", "15"), ("Restart", "always")]:
        weforge.succeed(as_user(f"systemctl --user show gascity -p {prop}") + f" | grep -qx {prop}={value}")
    # One agent's OOM kill leaves the supervisor up, and a duplicate supervisor
    # that loses the API port (gc's exit code 3) is not restarted in a loop.
    weforge.succeed(as_user("systemctl --user show gascity -p OOMPolicy") + " | grep -qx OOMPolicy=continue")
    weforge.succeed(as_user("systemctl --user show gascity -p RestartPreventExitStatus") + " | grep -qx RestartPreventExitStatus=3")
    # gc keeps the city's runtime state private; boot does not widen it.
    weforge.succeed("test \"$(stat -c %a /var/home/pentaxis93/cities/pentaxis93/.gc)\" = 700")
    # gc drains every session on SIGTERM unless told to preserve them.
    weforge.succeed(as_user("systemctl --user show gascity -p Environment") + " | grep -q 'GC_SUPERVISOR_PRESERVE_SESSIONS_ON_SIGNAL=1'")
    # The supervisor is set to read the lane's file when it exists, and starts
    # without it, as it has here, with the lane off; gc reports no usage, from
    # the unit or from a login.
    weforge.succeed(as_user("systemctl --user show gascity -p EnvironmentFiles") + " | grep -qx 'EnvironmentFiles=/var/home/pentaxis93/.config/gascity/lane.env (ignore_errors=yes)'")
    # The unit carries the opt-outs itself, apart from the login environment
    # its shell would also give the supervisor.
    for var in ["DO_NOT_TRACK=1", "GC_DISABLE_USAGE_METRICS=1"]:
        weforge.succeed(as_user("systemctl --user show gascity -p Environment") + f" | tr ' ' '\\n' | grep -qx {var}")
    weforge.succeed("pid=$(" + as_user("systemctl --user show gascity -p MainPID --value") + "); ! tr '\\0' '\\n' < /proc/$pid/environ | grep -q '^GC_BEADS_PROXIED_NATIVE='")
    weforge.succeed("su - pentaxis93 -c 'test \"$DO_NOT_TRACK\" = 1 && test \"$GC_DISABLE_USAGE_METRICS\" = 1'")
    # The supervisor and its sessions take their store from gc, not from the
    # login environment's settings for the planning store.
    weforge.succeed("pid=$(" + as_user("systemctl --user show gascity -p MainPID --value") + "); test \"$pid\" -gt 0 && tr '\\0' '\\n' < /proc/$pid/environ | grep -q '^GC_SUPERVISOR_LOG_TEE=0$' && ! tr '\\0' '\\n' < /proc/$pid/environ | grep -Eq '^BEADS_(DIR|DOLT_SERVER_MODE|DOLT_SERVER_PORT)='")
    # The planning store's scopes are the city's: nothing machine-wide names one.
    weforge.succeed("su - pentaxis93 -c 'test -z \"''${BEADS_DIR-}''${BEADS_DOLT_SERVER_MODE-}''${BEADS_DOLT_SERVER_PORT-}\"'")
    # Each scope runs its own bd-owned Dolt server; the machine runs none.
    weforge.fail(as_user("systemctl --user cat beads-dolt"))
    weforge.succeed(as_user("systemctl --user cat beads-hub"))
    weforge.succeed(as_user("command -v dolt && command -v bd"))
    for unit in ["beads-sync", "beads-export"]:
        weforge.fail(as_user(f"systemctl --user cat {unit}"))
    weforge.succeed("test \"$(stat -c %U /var/home/pentaxis93/.local/share/weforge/beads/hubs)\" = pentaxis93")
    # The supervisor keeps its PATH.
    weforge.succeed("pid=$(" + as_user("systemctl --user show gascity -p MainPID --value") + "); tr '\\0' '\\n' < /proc/$pid/environ | grep '^PATH=' | tr := '\\n' | grep -qx /run/current-system/sw/bin")
    # Gas City's packs need python3. An exec check gets a whitelist PATH of the
    # directories where the supervisor finds bd, gc, dolt and jq, so each of
    # those directories must hold python3 too.
    sup_path = "pid=$(" + as_user("systemctl --user show gascity -p MainPID --value") + "); PATH=$(tr '\\0' '\\n' < /proc/$pid/environ | grep '^PATH=' | cut -d= -f2-)"
    # The supervisor puts its tools ahead of the profile and song-release
    # sets its own PATH. Check the builds, since two can share a version.
    store_tools = {
        "bd": "${self.inputs.weforge-method.packages.x86_64-linux.bd}/bin",
        "dolt": "${self.inputs.weforge-method.packages.x86_64-linux.dolt}/bin",
        "gc": "${self.inputs.weforge-method.packages.x86_64-linux.gc-unwrapped}/bin",
    }
    for tool, directory in store_tools.items():
        same = f'test "$(command -v {tool})" -ef "{directory}/{tool}"'
        weforge.succeed(as_user(same))
        weforge.succeed(sup_path + "; " + same)
        weforge.succeed(as_user(f'grep -Fq ":{directory}:" "$(command -v song-release)"'))
    weforge.succeed(sup_path + " command -v python3")
    weforge.succeed(sup_path + "; for t in bd gc dolt jq; do d=$(dirname $(command -v $t)) && test -x $d/python3 || { echo no python3 beside $t; exit 1; }; done")
    weforge.succeed(sup_path + "; wl=$(for t in bd gc dolt jq; do dirname $(command -v $t); done | awk '!s[$0]++' | paste -sd:):/usr/bin:/usr/local/bin:/bin; PATH=$wl command -v python3")
    # The publish formula's exec check runs weforge-merged-check, which runs
    # weforge-forge by name, under that whitelist PATH alone.
    whitelist = sup_path + "; wl=$(for t in bd gc dolt jq; do dirname $(command -v $t); done | awk '!s[$0]++' | paste -sd:):/usr/bin:/usr/local/bin:/bin; "
    weforge.succeed(whitelist + "for t in weforge-merged-check weforge-forge; do env -i PATH=$wl /bin/sh -c \"command -v $t\" || { echo missing $t; exit 1; }; done")
    weforge.succeed(whitelist + "st=0; out=$(env -i PATH=$wl HOME=/tmp /bin/sh -c 'exec weforge-merged-check' 2>&1) || st=$?; echo \"$out\"; test $st -eq 1 && test \"$out\" = 'merged-check: GC_BEAD_ID is required'")
    # The gascity pack's artifact gates and task conversion parse YAML with
    # PyYAML, under that whitelist PATH alone.
    weforge.succeed(whitelist + "env -i PATH=$wl /bin/sh -c 'python3 -c \"import yaml\"'")
    # gc reads cached imports with git, and bd and the checks spawn the usual
    # system tools, so the whitelist PATH holds the system profile as well.
    weforge.succeed(whitelist + "env -i PATH=$wl /bin/sh -c 'git --version' | grep -q '^git version'")
    weforge.succeed(whitelist + "for t in git bash grep sed awk find xargs flock tmux; do env -i PATH=$wl /bin/sh -c \"command -v $t\" >/dev/null || { echo missing $t; exit 1; }; done")
    for d in ["/var/home/pentaxis93/cities", "/var/home/pentaxis93/src", "/var/mnt/worktrees/cities/pentaxis93"]:
        weforge.succeed(f"test \"$(stat -c %U {d})\" = pentaxis93")
    weforge.succeed("test \"$(readlink /var/home/pentaxis93/cities/pentaxis93/.gc/worktrees)\" = /var/mnt/worktrees/cities/pentaxis93")
    # No rule makes the city's earlier path again once the city has moved.
    weforge.succeed("test ! -e /var/home/pentaxis93/cities/weforge && test ! -e /var/mnt/worktrees/cities/weforge")
    # The WeForge pack's programs are on the system PATH, which the supervisor keeps.
    weforge.succeed("su - pentaxis93 -c 'for t in weforge-forge weforge-bridge weforge-merged-check; do command -v $t >/dev/null || { echo missing $t; exit 1; }; done'")
    weforge.succeed("su - pentaxis93 -c 'command -v weforge-pin'")
    weforge.succeed("su - pentaxis93 -c 'weforge-forge --help' | grep -q default-branch")
    # Unattended agents run in the unrestricted mode; no managed file forbids it.
    weforge.succeed("jq -se '[.[].permissions.disableBypassPermissionsMode? // empty] | index(\"disable\") == null' /etc/claude-code/managed-settings.d/*.json")
    # Nothing machine-wide names a session in the store or gives Codex hooks.
    weforge.succeed("su - pentaxis93 -c 'env CODEX_THREAD_ID=0190abcd12345678 zsh -c \"[[ -z \\$BEADS_ACTOR ]]\"'")
    weforge.succeed("test ! -e /var/home/pentaxis93/.codex/hooks.json")

    # Rootless Podman runs containers with its storage on the local volume.
    weforge.succeed("su - pentaxis93 -c 'podman load -i ${pkgs.dockerTools.examples.bash}'")
    weforge.succeed("su - pentaxis93 -c 'podman run --rm --network none localhost/bash:latest bash -c true'")
    weforge.succeed("su - pentaxis93 -c \"podman info --format '{{.Store.GraphRoot}}'\" | grep -Fqx /var/lib/pentaxis93-local/containers/pentaxis93")
    weforge.succeed("su - pentaxis93 -c \"podman info --format '{{.Registries.search}}'\" | grep -Fqx '[docker.io quay.io]'")
    weforge.succeed("su - pentaxis93 -c 'docker --version'")

    # A declared directory lives on the local volume, bound over its own path
    # before the user manager starts, which requires the mount.
    local = "/var/lib/pentaxis93-local/paths"
    kept = "var-home-pentaxis93-kept.mount"
    weforge.wait_for_unit("pentaxis93-local-paths.service")
    weforge.wait_for_unit(kept)
    weforge.succeed(f"findmnt -no SOURCE --mountpoint /var/home/pentaxis93/kept | grep -qF '[{local}/var/home/pentaxis93/kept]'")
    weforge.succeed(f"systemctl show -P Requires user@1000.service | tr ' ' '\\n' | grep -qx {kept}")
    weforge.succeed(f"systemctl show -P Before {kept} | tr ' ' '\\n' | grep -qx user@1000.service")
    weforge.succeed(f"test \"$(stat -c %U:%G:%a {local}/var/home/pentaxis93/kept)\" = pentaxis93:users:700")
    # The original is held aside, whole, and the path beneath the mount is an
    # empty directory only root may enter.
    weforge.succeed("grep -qx fixture-record /var/home/pentaxis93/kept.held-locally/record")
    weforge.succeed("mkdir -p /mnt/beneath && mount --bind /var /mnt/beneath")
    weforge.succeed("test \"$(stat -c %U:%G:%a /mnt/beneath/home/pentaxis93/kept)\" = root:root:0")
    weforge.succeed("test -z \"$(ls -A /mnt/beneath/home/pentaxis93/kept)\"")
    weforge.succeed("umount /mnt/beneath")
    # A declared directory that does not exist is left alone, its mount
    # skipped, and the user manager runs regardless.
    weforge.succeed("test ! -e /var/home/pentaxis93/fresh && test ! -e /var/home/pentaxis93/fresh.held-locally")
    weforge.succeed(f"test ! -e {local}/var/home/pentaxis93/fresh")
    weforge.succeed("systemctl show -P ConditionResult var-home-pentaxis93-fresh.mount | grep -qx no")
    weforge.succeed("systemctl is-active --quiet user@1000.service")
    # The record was copied whole, and what the user writes lands on the volume.
    weforge.succeed("su - pentaxis93 -c 'grep -qx fixture-record ~/kept/record'")
    weforge.succeed("su - pentaxis93 -c 'echo after > ~/kept/after'")
    weforge.succeed(f"grep -qx after {local}/var/home/pentaxis93/kept/after")
    weforge.succeed("test ! -e /var/home/pentaxis93/kept.held-locally/after")
    # A second run neither copies again nor changes what is held.
    weforge.succeed("systemctl restart pentaxis93-local-paths.service")
    weforge.succeed("su - pentaxis93 -c 'grep -qx after ~/kept/after'")
    weforge.succeed("test \"$(journalctl -b -u pentaxis93-local-paths.service | grep -c 'kept: copied')\" = 1")
    # The copier refuses a link and a path whose owner runs processes, copies
    # again over a half-made copy, holds the original aside, and fails for a
    # moved path whose copy is gone.
    move = "$(systemctl show -P ExecStart pentaxis93-local-paths.service | grep -o '/nix/store/[^ ]*/bin/pentaxis93-local-paths' | head -1)"
    weforge.succeed("mkdir -p /tmp/src/a && echo one > /tmp/src/a/f && ln -s /tmp/src/a /tmp/src/link")
    weforge.fail(f"{move} /tmp/held /tmp/src/link")
    weforge.succeed("test ! -e /tmp/held/tmp/src/link && test ! -e /tmp/src/link.held-locally")
    weforge.succeed("install -d -o pentaxis93 /tmp/src/busy")
    weforge.fail(f"{move} /tmp/held /tmp/src/busy")
    weforge.succeed("test -d /tmp/src/busy && test ! -e /tmp/src/busy.held-locally && test ! -e /tmp/held/tmp/src/busy")
    weforge.succeed("mkdir -p /tmp/held/tmp/src/a && echo stale > /tmp/held/tmp/src/a/g")
    weforge.succeed(f"{move} /tmp/held /tmp/src/a")
    weforge.succeed("grep -qx one /tmp/held/tmp/src/a/f && test ! -e /tmp/held/tmp/src/a/g")
    weforge.succeed("grep -qx one /tmp/src/a.held-locally/f && test \"$(stat -c %a /tmp/src/a)\" = 0")
    weforge.succeed("mv /tmp/held/tmp/src/a /tmp/held/tmp/src/a.kept")
    weforge.fail(f"{move} /tmp/held /tmp/src/a")
    weforge.succeed("test ! -e /tmp/held/tmp/src/a && mv /tmp/held/tmp/src/a.kept /tmp/held/tmp/src/a")
    # Without its held original, a moved path is never copied over its copy.
    weforge.succeed("rm -rf /tmp/src/a.held-locally")
    weforge.fail(f"{move} /tmp/held /tmp/src/a")
    weforge.succeed("grep -qx one /tmp/held/tmp/src/a/f")
    # The copy removes its local target first, so a path nested in another
    # path's copy, in either direction, is refused and both copies kept.
    weforge.succeed("mkdir -p /tmp/nest/outer/inner && echo outer > /tmp/nest/outer/inner/f")
    weforge.succeed(f"{move} /tmp/held /tmp/nest/outer")
    weforge.succeed("install -d -m 0755 /tmp/nest/outer/inner")
    weforge.fail(f"{move} /tmp/held /tmp/nest/outer/inner")
    weforge.succeed("grep -qx outer /tmp/held/tmp/nest/outer/inner/f && test ! -e /tmp/nest/outer/inner.held-locally")
    weforge.succeed("mkdir -p /tmp/nest/upper/lower && echo lower > /tmp/nest/upper/lower/f")
    weforge.succeed(f"{move} /tmp/held /tmp/nest/upper/lower")
    weforge.fail(f"{move} /tmp/held /tmp/nest/upper")
    weforge.succeed("grep -qx lower /tmp/held/tmp/nest/upper/lower/f && test ! -e /tmp/nest/upper.held-locally")
    # A move whose held original is gone is still known by the directory it left.
    weforge.succeed("mkdir -p /tmp/nest/mark/lost && echo mark > /tmp/nest/mark/lost/f")
    weforge.succeed(f"{move} /tmp/held /tmp/nest/mark/lost")
    weforge.succeed("rm -rf /tmp/nest/mark/lost.held-locally")
    weforge.fail(f"{move} /tmp/held /tmp/nest/mark")
    weforge.succeed("grep -qx mark /tmp/held/tmp/nest/mark/lost/f && test ! -e /tmp/nest/mark.held-locally")
    # A found directory is held as a declared one is and bound by the copier,
    # its mount stopping only after the unit named. What it cannot hold it
    # reports and leaves as it is, failing nothing: a match declared too,
    # which its own mount binds; one beneath a declared path; one through a
    # link; nothing inside a held original.
    found = "--found user@1000.service '/tmp/f/*/s'"
    weforge.succeed("mkdir -p /tmp/f/a/s /tmp/f/c/s /tmp/f/d/s && echo a > /tmp/f/a/s/f && echo c > /tmp/f/c/s/f && echo d > /tmp/f/d/s/f")
    weforge.succeed("ln -s /tmp/f/a /tmp/f/l")
    weforge.succeed(f"{move} /tmp/held /tmp/f/c /tmp/f/d/s {found}")
    weforge.succeed("mountpoint -q /tmp/f/a/s && grep -qx a /tmp/f/a/s/f && grep -qx a /tmp/f/a/s.held-locally/f")
    weforge.succeed("findmnt -no SOURCE --mountpoint /tmp/f/a/s | grep -qF '[/tmp/held/tmp/f/a/s]'")
    weforge.succeed("systemctl show -P Transient tmp-f-a-s.mount | grep -qx yes")
    for unit in ["user@1000.service", "systemd-user-sessions.service", "umount.target"]:
        weforge.succeed(f"systemctl show -P Before tmp-f-a-s.mount | tr ' ' '\\n' | grep -qx {unit}")
    weforge.succeed("systemctl show -P Conflicts tmp-f-a-s.mount | tr ' ' '\\n' | grep -qx umount.target")
    weforge.succeed("test -e /tmp/f/d/s.held-locally && ! mountpoint -q /tmp/f/d/s && grep -qx d /tmp/held/tmp/f/d/s/f")
    weforge.succeed("test -e /tmp/f/c.held-locally && test ! -e /tmp/f/c/s.held-locally && grep -qx c /tmp/held/tmp/f/c/s/f")
    weforge.succeed("test ! -e /tmp/held/tmp/f/l && test \"$(grep -cF ' /tmp/f/l/' /proc/self/mountinfo)\" = 0")
    # A second run binds what the first held for a declared path no longer
    # declared, and passes over what lies inside the held original of c.
    weforge.succeed(f"{move} /tmp/held {found}")
    weforge.succeed("mountpoint -q /tmp/f/d/s && test ! -e /tmp/f/c.held-locally/s.held-locally && test ! -e /tmp/held/tmp/f/c.held-locally")
    # One whose copy is gone stays unusable and unbound, listed as unheld,
    # and the run still succeeds; the bound ones are listed for release.
    weforge.succeed("mkdir -p /tmp/f/b/s && echo b > /tmp/f/b/s/f")
    weforge.succeed(f"{move} /tmp/held {found}")
    weforge.succeed("mountpoint -q /tmp/f/b/s && umount /tmp/f/b/s && mv /tmp/held/tmp/f/b/s /tmp/held/tmp/f/b/s.kept")
    weforge.succeed(f"mkdir -p /tmp/rt && RUNTIME_DIRECTORY=/tmp/rt {move} /tmp/held {found} > /tmp/f.log 2>&1")
    weforge.succeed("grep -F /tmp/f/b/s /tmp/f.log | grep -qF missing")
    weforge.succeed("test \"$(cat /tmp/rt/unheld)\" = /tmp/f/b/s")
    weforge.succeed("! mountpoint -q /tmp/f/b/s && test \"$(stat -c %a /tmp/f/b/s)\" = 0 && grep -qx a /tmp/f/a/s/f")
    weforge.succeed("grep -qx /tmp/f/a/s /tmp/rt/bound && grep -qx /tmp/f/d/s /tmp/rt/bound && ! grep -qx /tmp/f/b/s /tmp/rt/bound")
    weforge.succeed("mv /tmp/held/tmp/f/b/s.kept /tmp/held/tmp/f/b/s")
    # A move cut short after its original was held aside but before the empty
    # directory was made is found by its held original, given that directory
    # and bound, so nothing is ever made at the bare path.
    weforge.succeed("umount /tmp/f/d/s && rmdir /tmp/f/d/s")
    weforge.succeed(f"{move} /tmp/held {found}")
    weforge.succeed("mountpoint -q /tmp/f/d/s && grep -qx d /tmp/f/d/s/f")
    weforge.succeed("umount /tmp/f/d/s && test \"$(stat -c %u:%a /tmp/f/d/s)\" = 0:0")
    # A directory made beside a held original is never covered, and a fresh
    # one is never copied over a copy already there, which may be another
    # directory's only one, as a renamed checkout's is when its name is used
    # again: both are reported and left whole.
    weforge.succeed("rmdir /tmp/f/d/s && mkdir /tmp/f/d/s && echo beside > /tmp/f/d/s/g")
    weforge.succeed("mkdir -p /tmp/f/e/s /tmp/held/tmp/f/e/s && echo fresh > /tmp/f/e/s/f && echo only > /tmp/held/tmp/f/e/s/f")
    weforge.succeed(f"RUNTIME_DIRECTORY=/tmp/rt {move} /tmp/held {found} > /tmp/f.log 2>&1")
    weforge.succeed("! mountpoint -q /tmp/f/d/s && grep -qx beside /tmp/f/d/s/g && grep -qx d /tmp/held/tmp/f/d/s/f")
    weforge.succeed("test ! -e /tmp/f/e/s.held-locally && grep -qx fresh /tmp/f/e/s/f && grep -qx only /tmp/held/tmp/f/e/s/f")
    weforge.succeed("grep -qx /tmp/f/d/s /tmp/rt/unheld && grep -qx /tmp/f/e/s /tmp/rt/unheld")
    # The release, the service's stop, unmounts what the run bound.
    weforge.succeed(f"RUNTIME_DIRECTORY=/tmp/rt {move} --release")
    weforge.succeed("! mountpoint -q /tmp/f/a/s && ! mountpoint -q /tmp/f/b/s")
    weforge.succeed("systemctl show -P ExecStop pentaxis93-local-paths.service | grep -qF -- '--release'")
    # The rig found at the first boot was held before the user manager
    # started, which requires the copier, and what the user writes lands on
    # the volume.
    first = "/var/home/pentaxis93/rigs/first/.beads/dolt"
    weforge.succeed(f"findmnt -no SOURCE --mountpoint {first} | grep -qF '[{local}{first}]'")
    weforge.succeed(f"grep -qx first-record {first}.held-locally/record")
    weforge.succeed("systemctl show -P Requires user@1000.service | tr ' ' '\\n' | grep -qx pentaxis93-local-paths.service")
    # The service's list of what it could not hold is there to read, and empty.
    weforge.succeed("test -e /run/pentaxis93-local-paths/unheld && test ! -s /run/pentaxis93-local-paths/unheld")
    weforge.succeed("su - pentaxis93 -c 'cat /run/pentaxis93-local-paths/unheld'")
    weforge.succeed(f"su - pentaxis93 -c 'grep -qx first-record {first}/record && echo after > {first}/after'")
    weforge.succeed(f"grep -qx after {local}{first}/after && test ! -e {first}.held-locally/after")
    # Two declared paths that nest would copy into one another at once.
    weforge.succeed("mkdir -p /tmp/nest/both/one && echo both > /tmp/nest/both/one/f")
    weforge.fail(f"{move} /tmp/held /tmp/nest/both /tmp/nest/both/one")
    weforge.succeed("test ! -e /tmp/nest/both.held-locally && test ! -e /tmp/nest/both/one.held-locally && test ! -e /tmp/held/tmp/nest/both")
    weforge.succeed("mkdir -p /tmp/nest/twice && echo twice > /tmp/nest/twice/f")
    weforge.fail(f"{move} /tmp/held /tmp/nest/twice /tmp/nest/twice")
    weforge.succeed("test ! -e /tmp/nest/twice.held-locally && test ! -e /tmp/held/tmp/nest/twice")
    # Paths are compared as spelled, so one that resolves elsewhere is refused.
    weforge.succeed("mkdir -p /tmp/nest/real/x && ln -s /tmp/nest/real /tmp/nest/alias")
    weforge.fail(f"{move} /tmp/held /tmp/nest/alias/x")
    weforge.fail(f"{move} /tmp/held /tmp/nest/real/./x")
    weforge.succeed("test ! -e /tmp/nest/real/x.held-locally && test ! -e /tmp/held/tmp/nest/alias && test ! -e /tmp/held/tmp/nest/real")
    # One directory under two paths with a copy under each name is refused,
    # both copies kept, since which is current cannot be told.
    weforge.succeed("mkdir -p /tmp/pair/b.held-locally /tmp/pair/b /tmp/held/tmp/pair/b /tmp/held/tmp/pair/a")
    weforge.succeed("echo old > /tmp/held/tmp/pair/b/f && echo new > /tmp/held/tmp/pair/a/f")
    weforge.fail(f"{move} /tmp/held /tmp/pair/b /tmp/pair/a -- /tmp/pair/b /tmp/pair/a")
    weforge.succeed("grep -qx old /tmp/held/tmp/pair/b/f && grep -qx new /tmp/held/tmp/pair/a/f")
    # A pair's path is checked as it resolves before its copy follows it.
    weforge.succeed("mkdir -p /tmp/pair2/real/new/s.held-locally /tmp/pair2/real/new/s /tmp/held/tmp/pair2/old/s && ln -s /tmp/pair2/real /tmp/pair2/alias")
    weforge.fail(f"{move} /tmp/held /tmp/pair2/alias/new/s /tmp/pair2/old/s -- /tmp/pair2/alias/new/s /tmp/pair2/old/s")
    weforge.succeed("test -d /tmp/held/tmp/pair2/old/s && test ! -e /tmp/held/tmp/pair2/alias")

    # The Nix daemon evaluates in the guest and builds on the remote builder.
    weforge.succeed("test \"$(nix config show max-jobs)\" = 0")
    weforge.succeed("nix config show sandbox | grep -qx true")
    weforge.succeed("nix config show build-dir | grep -qx /var/lib/pentaxis93-local/nix-build")
    weforge.succeed("test -d /var/lib/pentaxis93-local/nix-build")
    weforge.succeed("grep -q '^ssh-ng://admin@builder.invalid x86_64-linux /etc/nix/fixture-builder-key ' /etc/nix/machines")
    weforge.succeed("grep -q nixos-test /etc/nix/machines && grep -q kvm /etc/nix/machines")
    weforge.succeed("nix config show builders-use-substitutes | grep -qx true")

    # song-release: its command is on the system PATH, and its timer runs its
    # service every ten minutes. With no settings file the service is skipped,
    # not failed, and the timer stays active with a next elapse.
    weforge.succeed("su - pentaxis93 -c 'command -v song-release' | grep -q /bin/song-release")
    weforge.succeed(as_user("systemctl --user is-active song-release.timer"))
    weforge.wait_until_succeeds(as_user("systemctl --user show -P NextElapseUSecRealtime song-release.timer") + " | grep -Eq '^[A-Z][a-z]{2} [0-9]{4}-'")
    weforge.fail("test -e /var/home/pentaxis93/.config/song-release/config.toml")
    weforge.succeed("su - pentaxis93 -c 'mkdir -p ~/.local/state/song-release'")
    weforge.succeed(as_user("systemctl --user start song-release.service"))
    weforge.succeed(as_user("systemctl --user show -P ConditionResult song-release.service") + " | grep -qx no")
    weforge.fail(as_user("systemctl --user is-failed --quiet song-release.service"))
    # A run that was skipped leaves no mark of one, though its folder is there.
    weforge.fail("test -e /var/home/pentaxis93/.local/state/song-release/last-run")
    # A bare invocation prints its usage and ends with status 2; it is never a run.
    assert weforge.execute("su - pentaxis93 -c 'song-release > /dev/null 2>&1'", timeout=dt.timedelta(seconds=60))[0] == 2

    # A held directory whose owner renames a directory above it (change
    # city-name). It is declared under an earlier and a later path and held
    # at whichever exists; carried under its mount by the rename it stays in
    # use, and at the next boot its copy follows it. These steps reboot the
    # machine, so they come last.
    earlier = "/var/home/pentaxis93/named-earlier/store"
    later = "/var/home/pentaxis93/named-later/store"
    def mount_unit(path):
        return weforge.succeed(f"systemd-escape -p --suffix=mount {path}").strip()
    # The escaped name holds a backslash, so a shell gets it quoted.
    def unit_arg(path):
        return shlex.quote(mount_unit(path))
    def reboot():
        weforge.shutdown()
        weforge.start()
    def held_at(here, there):
        weforge.wait_for_unit("pentaxis93-local-paths.service")
        weforge.wait_for_unit(mount_unit(here))
        weforge.succeed(f"findmnt -no SOURCE --mountpoint {here} | grep -qF '[{local}{here}]'")
        weforge.succeed(f"su - pentaxis93 -c 'grep -qx marker {here}/marker'")
        weforge.succeed(f"grep -qx marker {here}.held-locally/marker")
        # No copy is left under the other path, nor the directories that held it.
        weforge.succeed(f"test ! -e {there} && test ! -e {local}{there} && test ! -e $(dirname {local}{there})")
        weforge.succeed(f"systemctl show -P LoadState {unit_arg(there)} | grep -qx loaded")
        weforge.succeed(f"systemctl show -P ConditionResult {unit_arg(there)} | grep -qx no")
        # After a boot the user manager starts once its mounts are up: it
        # requires and follows both paths' mounts.
        for path in [here, there]:
            weforge.succeed(f"systemctl show -P RequiredBy {unit_arg(path)} | tr ' ' '\\n' | grep -qx user@1000.service")
            weforge.succeed(f"systemctl show -P Before {unit_arg(path)} | tr ' ' '\\n' | grep -qx user@1000.service")
        weforge.wait_for_unit("user@1000.service")
    # The owner makes it at the earlier path, and the next boot holds it there.
    weforge.succeed(f"su - pentaxis93 -c 'mkdir -p {earlier} && echo marker > {earlier}/marker'")
    # A rig added while the machine runs keeps its store where it is made
    # until the next boot finds it.
    second = "/var/home/pentaxis93/rigs/second/.beads/dolt"
    weforge.succeed(f"su - pentaxis93 -c 'mkdir -p {second} && echo second-record > {second}/record'")
    weforge.succeed(f"! mountpoint -q {second} && test ! -e {second}.held-locally")
    reboot()
    held_at(earlier, later)
    for path, record in [(first, "after"), (second, "record")]:
        weforge.succeed(f"findmnt -no SOURCE --mountpoint {path} | grep -qF '[{local}{path}]'")
        weforge.succeed(f"su - pentaxis93 -c 'test -s {path}/{record}'")
    weforge.succeed(f"grep -qx second-record {second}.held-locally/record")
    weforge.succeed("test \"$(journalctl -b -u pentaxis93-local-paths.service | grep -c 'second/.beads/dolt: copied')\" = 1")
    # Renamed with the mount in place, it is in use at the new path at once,
    # and nothing has failed. The user manager runs on: the same run of it,
    # not one stopped and started again.
    def rename(source, target, here, there):
        failed = "systemctl list-units --failed --plain --no-legend | sort"
        manager = "systemctl show -P InvocationID user@1000.service"
        before = (weforge.succeed(failed), weforge.succeed(manager))
        weforge.succeed(f"su - pentaxis93 -c 'mv ~/{source} ~/{target}'")
        weforge.succeed(f"findmnt -no SOURCE --mountpoint {here} | grep -qF '[{local}'")
        weforge.succeed(f"su - pentaxis93 -c 'grep -qx marker {here}/marker'")
        # Time for systemd to take in the moved mount, and for anything it
        # would stop to stop.
        weforge.succeed("sleep 5")
        print(weforge.succeed(f"systemctl show -p Id -p ActiveState -p SubState {unit_arg(there)} {unit_arg(here)} user@1000.service; grep -F /store /proc/self/mountinfo"))
        weforge.succeed("systemctl is-active --quiet user@1000.service")
        assert (weforge.succeed(failed), weforge.succeed(manager)) == before
        # A start of either path's mount, as a unit that needs the path makes,
        # leaves the one moved mount in place: systemd holds the moved mount
        # as the new path's, and neither path has both its held original and
        # its copy until the next boot.
        weforge.succeed(f"systemctl start {unit_arg(here)} {unit_arg(there)}")
        weforge.succeed(f"test \"$(grep -cF ' {here} ' /proc/self/mountinfo)\" = 1")
        weforge.succeed(f"findmnt -no SOURCE --mountpoint {here} | grep -qF '[{local}{there}]'")
        weforge.succeed(f"su - pentaxis93 -c 'grep -qx marker {here}/marker'")
    rename("named-earlier", "named-later", later, earlier)
    # Its writes still land in its copy, under the earlier name until the boot.
    weforge.succeed(f"su - pentaxis93 -c 'echo moved > {later}/moved'")
    weforge.succeed(f"grep -qx moved {local}{earlier}/moved")
    # The next boot finds its copy under the later path, and holds it there.
    reboot()
    held_at(later, earlier)
    weforge.succeed(f"su - pentaxis93 -c 'grep -qx moved {later}/moved'")
    # Renamed back, the inverse holds.
    rename("named-later", "named-earlier", earlier, later)
    reboot()
    held_at(earlier, later)
    weforge.succeed(f"su - pentaxis93 -c 'grep -qx moved {earlier}/moved'")
    # Stopping the copier with the user manager, as a restore of the home
    # does with the declared mounts too, leaves no mount beneath the home:
    # its stop unmounts the rig stores it bound.
    weforge.succeed("systemctl stop user@1000.service pentaxis93-local-paths.service")
    weforge.succeed(f"! mountpoint -q {first} && ! mountpoint -q {second}")
    weforge.succeed("! findmnt -rn -o TARGET | grep -q '^/var/home/pentaxis93/'")
    # Found at both paths, it is held at neither: the unit fails, names both,
    # and copies nothing. Nothing found is bound on that boot either, since
    # the failed unit's stop would never unmount it.
    weforge.succeed(f"su - pentaxis93 -c 'mkdir -p {later}'")
    reboot()
    weforge.wait_until_succeeds("systemctl is-failed --quiet pentaxis93-local-paths.service")
    # Read until it is there: the clock set early in a boot can step back and
    # have the journal rotate, and a read at that moment misses the line.
    weforge.wait_until_succeeds(f"journalctl -b -u pentaxis93-local-paths.service | grep -F '{later}' | grep -qF '{earlier}'")
    weforge.succeed(f"! mountpoint -q {earlier} && ! mountpoint -q {later}")
    weforge.succeed(f"test ! -e {later}.held-locally && test ! -e $(dirname {local}{later})")
    weforge.succeed(f"grep -qx moved {local}{earlier}/moved && grep -qx marker {local}{earlier}/marker")
    weforge.succeed(f"! mountpoint -q {first} && ! mountpoint -q {second}")
  '';
}
