# Usage: pentaxis93-local-paths ROOT PATH...
# Copies each PATH to ROOT/PATH once, in parallel. Only a complete copy
# moves the original aside to PATH.held-locally, on PATH's own filesystem,
# and leaves at PATH an empty directory that only root may enter, for the
# mount to cover. The held original is the record of the move: its mount runs
# only where it exists, a moved path whose copy is missing fails, and without
# the mount nobody else can use the path, so nothing ever runs on a stale
# copy. A path already mounted is left alone, and so is one that does not
# exist. A path is never copied while its owner, if not root, runs any
# process, nor when it is the directory a move left behind, and a failed
# copy leaves the original whole for the next boot.
root=$1
shift
install -d -m 0755 "$root"

copy() {
  local path=$1
  local target=$root$path
  local held=$path.held-locally
  if mountpoint -q "$path"; then
    return 0
  fi
  if [ -e "$held" ]; then
    if [ ! -d "$target" ]; then
      echo "$path was moved to $target, which is missing" >&2
      return 1
    fi
    return 0
  fi
  if [ -L "$path" ]; then
    echo "$path is a symbolic link; refusing to hold it locally" >&2
    return 1
  fi
  if [ ! -e "$path" ]; then
    echo "$path does not exist; left where it is"
    return 0
  fi
  # Root's empty directory is what a move leaves; without its held original
  # the local copy is the only record left, so it is never copied over.
  if [ "$(stat -c %u:%a "$path")" = 0:0 ]; then
    echo "$path was moved, but its held original $held is gone; repair by hand" >&2
    return 1
  fi
  local owner
  owner=$(stat -c %u "$path")
  if [ "$owner" != 0 ] && pgrep -U "$owner" >/dev/null; then
    echo "$path: its owner is running processes; refusing to copy under them" >&2
    return 1
  fi
  install -d -m 0755 "$(dirname "$target")"
  rm -rf "$target" "$target.partial"
  local started=$SECONDS
  cp -a "$path" "$target.partial"
  sync -f "$target.partial"
  mv "$target.partial" "$target"
  sync -f "$target"
  mv "$path" "$held"
  install -d -m 0000 -o root -g root "$path"
  sync -f "$held"
  echo "$path: copied in $((SECONDS - started)) s"
}

pids=()
for path in "$@"; do
  copy "$path" &
  pids+=("$!")
done
failed=0
for pid in "${pids[@]}"; do
  wait "$pid" || failed=1
done
exit "$failed"
