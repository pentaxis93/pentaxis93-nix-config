#!/usr/bin/env zsh
# Exercise the installed helpers without a vault, credentials or network access.
emulate -LR zsh

functions_dir=${1:-${0:A:h:h}/modules/home/zsh/functions}
fpath=("$functions_dir" $fpath)
autoload -Uz bw-generate bw-lock

scratch=$(mktemp -d) || exit 1
trap 'rm -rf -- "$scratch"' EXIT
mkdir "$scratch/bin" || exit 1
export BW_TEST_ARGS="$scratch/args" BW_TEST_LOCK_STATUS=0
cat > "$scratch/bin/bw" <<'STUB' || exit 1
#!/bin/sh
printf '%s\n' "$@" > "$BW_TEST_ARGS"
case "$1" in
    generate) printf 'stub-password\n' ;;
    lock) exit "$BW_TEST_LOCK_STATUS" ;;
    *) exit 99 ;;
esac
STUB
chmod +x "$scratch/bin/bw" || exit 1
export PATH="$scratch/bin:$PATH"

integer failures=0
check() {
    local label=$1
    shift
    if "$@"; then
        print -r -- "PASS: $label"
    else
        print -ru2 -- "FAIL: $label"
        (( failures += 1 ))
    fi
}

bw-generate > "$scratch/stdout" 2> "$scratch/stderr"
result=$?
args=(${(f)"$(<"$BW_TEST_ARGS")"})
print -r -- "default arguments: ${(j: :)args}"
check 'default generation succeeds' test "$result" -eq 0
check 'default includes all declared classes' test "${(j: :)args}" = 'generate --length 32 --uppercase --lowercase --number --special'

bw-generate --pin > "$scratch/stdout" 2> "$scratch/stderr"
result=$?
args=(${(f)"$(<"$BW_TEST_ARGS")"})
print -r -- "PIN arguments: ${(j: :)args}"
check 'PIN generation succeeds' test "$result" -eq 0
check 'PIN includes only numbers' test "${(j: :)args}" = 'generate --length 6 --number'

bw-generate --simple > "$scratch/stdout" 2> "$scratch/stderr"
args=(${(f)"$(<"$BW_TEST_ARGS")"})
check 'simple excludes special characters' test "${(j: :)args}" = 'generate --length 20 --uppercase --lowercase --number'

export BW_SESSION=stub-session BW_TEST_LOCK_STATUS=37
bw-lock > "$scratch/stdout" 2> "$scratch/stderr"
result=$?
print -r -- "failing lock: status=$result BW_SESSION=${BW_SESSION-unset}"
print -r -- "failing lock stderr: $(<"$scratch/stderr")"
check 'failed lock preserves exit status' test "$result" -eq 37
check 'failed lock preserves the session' test "${BW_SESSION-unset}" = stub-session
check 'failed lock reports an error on stderr' test -s "$scratch/stderr"
check 'failed lock does not claim success' test ! -s "$scratch/stdout"

export BW_SESSION=stub-session BW_TEST_LOCK_STATUS=0
bw-lock > "$scratch/stdout" 2> "$scratch/stderr"
result=$?
check 'successful lock succeeds' test "$result" -eq 0
check 'successful lock clears the session' test "${BW_SESSION-unset}" = unset
check 'successful lock reports success' test -s "$scratch/stdout"
check 'successful lock has no error' test ! -s "$scratch/stderr"

exit $(( failures > 0 ))
