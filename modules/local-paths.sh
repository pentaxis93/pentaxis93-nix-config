# Usage: pentaxis93-local-paths ROOT PATH...
# Copies each PATH to ROOT/PATH once, in parallel. Only a complete copy
# moves the original aside to PATH.held-locally, on PATH's own filesystem,
# and leaves at PATH an empty directory that only root may enter, for the
# mount to cover. The held original is the record of the move: its mount runs
# only where it exists, a moved path whose copy is missing fails, and without
# the mount nobody else can use the path, so nothing ever runs on a stale
# copy. A path already mounted is left alone, and so is one that does not
# exist. A path is never copied while its owner, if not root, runs any
# process, nor when it is the directory a move left behind, nor when it nests
# with another path's copy, and a failed copy leaves the original whole for
# the next boot.
root=$1
shift
install -d -m 0755 "$root"
declared=("$@")

# The copy removes its local target before it copies, and a held path's copy
# lies at ROOT/PATH, so a path beneath a held or declared one would erase
# part of that one's copy, and a path above one would erase all of it. Two
# declared paths that nest, or one declared twice, would also copy into one
# another at once. A held path is known by its held original beside it or,
# where that is gone, by the empty directory only root may enter that its
# move left at the path. Every check fails closed: a path whose surroundings
# cannot be read is refused.
nests() {
  local path=$1
  local other ancestor=$path mode below seen=0
  for other in "${declared[@]}"; do
    if [[ $other == "$path"/* || $path == "$other"/* ]]; then
      echo "$path nests with $other, also declared; refusing to hold either locally" >&2
      return 0
    fi
    if [ "$other" = "$path" ]; then
      seen=$((seen + 1))
    fi
  done
  if [ "$seen" -gt 1 ]; then
    echo "$path is declared more than once; refusing to hold it" >&2
    return 0
  fi
  while ancestor=$(dirname "$ancestor") && [ "$ancestor" != / ]; do
    if ! mode=$(stat -c %u:%a "$ancestor"); then
      echo "$path lies beneath $ancestor, which cannot be read; refusing to hold it" >&2
      return 0
    fi
    if [ -e "$ancestor.held-locally" ] || [ "$mode" = 0:0 ]; then
      echo "$path lies beneath $ancestor, which is held locally; refusing to hold it" >&2
      return 0
    fi
  done
  # The scan crosses mounts as the copy does, so it sees what the copy takes.
  if ! below=$(find "$path" -mindepth 1 \( -name '*.held-locally' -o -type d -uid 0 -perm 0000 \) -print -quit); then
    echo "$path could not be searched for held paths; refusing to hold it" >&2
    return 0
  fi
  if [ -n "$below" ]; then
    echo "$path holds $below, a path held locally; refusing to hold it" >&2
    return 0
  fi
  return 1
}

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
  # The nesting checks compare paths as spelled, so a path that resolves
  # elsewhere, through a link or with . or .., could nest with another unseen.
  local resolved
  resolved=$(realpath -e "$path")
  if [ "$resolved" != "$path" ]; then
    echo "$path resolves to $resolved; declare it as that" >&2
    return 1
  fi
  local owner
  owner=$(stat -c %u "$path")
  if [ "$owner" != 0 ] && pgrep -U "$owner" >/dev/null; then
    echo "$path: its owner is running processes; refusing to copy under them" >&2
    return 1
  fi
  if nests "$path"; then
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
