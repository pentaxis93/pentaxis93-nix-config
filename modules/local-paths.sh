# Usage: pentaxis93-local-paths ROOT PATH... [-- PATH EARLIER...]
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
#
# After --, each PATH is given with EARLIER, an earlier path of the same
# directory, both also among the PATHs before --. Its owner may rename a
# directory above it, which carries the path's mount and its held original
# along, so the next boot finds the held original beside the path that now
# exists and the copy under the other path's name. Since a held directory is
# never copied anew, the copy is renamed to follow, in either direction,
# before any copy starts. Found at both paths, the directory is held at
# neither, since which of the two is the record cannot be told.
root=$1
shift
declared=()
while [ "$#" -gt 0 ] && [ "$1" != -- ]; do
  declared+=("$1")
  shift
done
declare -A partner=()
if [ "$#" -gt 0 ]; then
  shift
  while [ "$#" -ge 2 ]; do
    partner[$1]=$2
    partner[$2]=$1
    shift 2
  done
  if [ "$#" -ne 0 ]; then
    echo "$1 is given without its earlier path" >&2
    exit 2
  fi
fi
install -d -m 0755 "$root"

present() {
  [ -e "$1" ] || [ -L "$1" ]
}

# The copy moved, its emptied directories beneath ROOT go, so that none is
# left to look like a copy under the earlier name.
follow() {
  local path=$1 other=$2
  local target=$root$path source=$root$other dir
  install -d -m 0755 "$(dirname "$target")"
  mv "$source" "$target"
  sync -f "$target"
  dir=$(dirname "$source")
  while [ "$dir" != "$root" ] && rmdir "$dir" 2>/dev/null; do
    dir=$(dirname "$dir")
  done
  echo "$path: its copy followed it from $source"
}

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
  local other=${partner[$path]-}
  if [ -n "$other" ] && present "$path" && present "$other"; then
    echo "$path and $other are one directory, and both exist; refusing to hold either" >&2
    return 1
  fi
  # A copy left under each name, as one whose first copy was cut short may
  # leave, gives no way to tell which is current.
  if [ -n "$other" ] && present "$target" && present "$root$other"; then
    echo "$path has a copy under $target and under $root$other; refusing to hold it" >&2
    return 1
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

# A follow removes the directories beneath ROOT that it empties, which a
# copy of another path may be making at the same moment, so every pair's
# copy follows its directory first, one at a time.
# A path is checked as copy checks a fresh one, spelled as it resolves,
# before its copy is moved to the place that spelling names.
for path in "${!partner[@]}"; do
  other=${partner[$path]}
  if ! mountpoint -q "$path" && [ -e "$path.held-locally" ] && [ ! -e "$root$path" ] &&
    ! present "$other" && [ -d "$root$other" ]; then
    if [ "$(realpath -e "$path")" != "$path" ]; then
      echo "$path resolves to $(realpath -e "$path"); declare it as that" >&2
      continue
    fi
    follow "$path" "$other"
  fi
done

pids=()
for path in "${declared[@]}"; do
  copy "$path" &
  pids+=("$!")
done
failed=0
for pid in "${pids[@]}"; do
  wait "$pid" || failed=1
done
exit "$failed"
