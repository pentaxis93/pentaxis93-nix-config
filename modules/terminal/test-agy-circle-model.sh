#!/usr/bin/env bash
set -euo pipefail

script=$1
export circle_model=gemini-test-model

# The arguments agy would be run with, one to a line, for a command line.
run() {
    (
        set -- "$@"
        # shellcheck source=/dev/null
        . "$script"
        printf '%s\n' "$@"
    )
}

expect() {
    local want=$1
    shift
    local got
    got=$(run "$@")
    if [ "$got" != "$want" ]; then
        echo "agy $*: wanted [$want], got [$got]" >&2
        exit 1
    fi
}

nl=$'\n'
m="--model${nl}gemini-test-model"

expect "$m${nl}--project${nl}sigil-workings" --project sigil-workings
expect "$m${nl}--project=sigil-workings" --project=sigil-workings
expect "$m${nl}-project${nl}sigil-workings${nl}--remote-control" -project sigil-workings --remote-control
expect "$m${nl}--print${nl}hi${nl}--project${nl}sigil-workings" --print hi --project sigil-workings
expect "--project${nl}sigil-workings${nl}--model${nl}other" --project sigil-workings --model other
expect "--project${nl}sigil-workings${nl}--model=other" --project sigil-workings --model=other
expect "--project${nl}sigil-workings${nl}--effort${nl}low" --project sigil-workings --effort low
expect "--settings${nl}{}${nl}--project${nl}sigil-workings" --settings '{}' --project sigil-workings
expect "--project${nl}default${nl}--continue" --project default --continue
expect "--project${nl}sigil-workings-two" --project sigil-workings-two
expect "--print${nl}--project${nl}sigil-workings${nl}--model${nl}x" --print --project sigil-workings --model x
expect "-p${nl}sigil-workings${nl}is a word" -p sigil-workings 'is a word'
expect "conversations${nl}list${nl}--project${nl}sigil-workings" conversations list --project sigil-workings
expect "remote-control${nl}serve" remote-control serve
expect "--" --
