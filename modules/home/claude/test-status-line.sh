#!/usr/bin/env bash
# Tests the status line: bash test-status-line.sh STATUSLINE-COMMAND.SH
set -euo pipefail

script=$(realpath "${1:?usage: test-status-line.sh STATUSLINE-COMMAND}")
shell=${STATUS_LINE_SHELL:-/bin/sh}
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
export HOME="$scratch/home"
mkdir "$HOME" "$scratch/outside"
repo=$scratch/repo
mkdir "$repo"

# The fixture repository must not depend on the machine's git configuration.
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null
git -C "$repo" init -q -b feature
git -C "$repo" -c user.name=t -c user.email=t@example.invalid \
    commit -q --allow-empty -m first

# run_line: the status line's output for what is on stdin; a non-zero exit fails the
# test, which `"$(...)"` as an argument would hide from `set -e`.
run_line() {
    local out
    out=$("$shell" "$script") || {
        printf 'FAIL: the status line exited %s\n' "$?" >&2
        exit 1
    }
    printf '%s' "$out"
}

# show EXTRA-JSON [DIRECTORY]: the line printed for a payload.
show() {
    local payload
    payload=$(jq -nc --arg dir "${2:-$repo}" --argjson extra "$1" \
        '{model: {display_name: "Sonnet 5.5"}, workspace: {current_dir: $dir}} + $extra')
    run_line <<<"$payload"
}

# expect NAME WANT GOT
expect() {
    if [ "$3" != "$2" ]; then
        printf 'FAIL: %s\n  want: %s\n  got:  %s\n' "$1" "$2" "$3" >&2
        exit 1
    fi
    printf 'PASS: %s\n' "$1"
}

expect 'the model, its effort and the branch are shown' \
    'Sonnet 5.5 (high) | feature' "$(show '{"effort":{"level":"high"}}')"
expect 'a model without effort is shown alone' \
    'Sonnet 5.5 | feature' "$(show '{}')"
expect 'outside a repository only the model and effort are shown' \
    'Sonnet 5.5 (max)' "$(show '{"effort":{"level":"max"}}' "$scratch/outside")"

git -C "$repo" checkout -q --detach
commit=$(git -C "$repo" rev-parse --short HEAD)
expect 'a detached head shows its short commit' \
    "Sonnet 5.5 | $commit" "$(show '{}')"
git -C "$repo" checkout -q feature

expect 'context use sits between the model and the branch' \
    'Sonnet 5.5 (high) | 42% (84k) | feature' \
    "$(show '{"effort":{"level":"high"},"context_window":{"used_percentage":42.4,"current_usage":{"input_tokens":4000,"cache_creation_input_tokens":30000,"cache_read_input_tokens":50000,"output_tokens":9000}}}')"

tokens() {
    show "{\"context_window\":{\"used_percentage\":1,\"current_usage\":{\"input_tokens\":$1}}}"
}
while read -r count shown; do
    expect "token count $count is compacted to $shown" "Sonnet 5.5 | 1% ($shown) | feature" "$(tokens "$count")"
done <<'COUNTS'
0 0
999 999
1500 2k
1000000 1M
1250000 1.2M
999499 999k
999500 1M
COUNTS

expect 'context before the first call is left out' \
    'Sonnet 5.5 | feature' "$(show '{"context_window":{"used_percentage":null,"current_usage":null}}')"
expect 'context after compaction is left out' \
    'Sonnet 5.5 | feature' "$(show '{"context_window":{"context_window_size":200000}}')"
expect 'a percentage without a token breakdown stands alone' \
    'Sonnet 5.5 | 7% | feature' "$(show '{"context_window":{"used_percentage":7,"current_usage":null}}')"
expect 'context shows outside a repository' \
    'Sonnet 5.5 | 10% (20k)' \
    "$(show '{"context_window":{"used_percentage":10,"current_usage":{"input_tokens":20000}}}' "$scratch/outside")"

expect 'an empty payload still prints a line' 'Claude' "$(run_line </dev/null)"
expect 'a payload that is not json still prints a line' 'Claude' "$(printf 'not json\n' | run_line)"

expect 'a missing model name falls back to the model id' \
    'claude-x | feature' \
    "$(jq -nc --arg dir "$repo" '{model: {id: "claude-x"}, workspace: {current_dir: $dir}}' | run_line)"
