#!/usr/bin/env bash
set -euo pipefail

cleaner=$(realpath "${1:?usage: lf-cleaner.sh CLEANER}")
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
cd "$scratch"

# lf passes pane coordinates, not cache paths, as arguments 4 and 5.
printf 'keep this file\n' > 40
FIFO_UEBERZUG= bash "$cleaner" current.txt 80 24 40 0 next.txt
if ! [ -f 40 ] || ! grep -qx 'keep this file' 40; then
    echo 'FAIL: cleaner deleted or changed the file named like pane coordinate 40' >&2
    exit 1
fi
echo 'PASS: cleaner preserves a file named like argument 4'

# Image removal still works when an image-preview transport is supplied.
FIFO_UEBERZUG="$scratch/image-commands" bash "$cleaner" current.txt 80 24 40 0 next.txt
grep -qx '{"action":"remove","identifier":"preview"}' image-commands
grep -qx 'keep this file' 40
echo 'PASS: cleaner clears the image preview and preserves the coordinate-named file'
