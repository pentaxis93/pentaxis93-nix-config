# Usage: pentaxis93-local-paths ROOT PATH... [--found UNIT PATTERN...] [-- PATH EARLIER...]
#        pentaxis93-local-paths --release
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
#
# After --found, each PATTERN is a path with * in it, matched at each run,
# and UNIT the unit its mounts stop after, the user manager. Every directory
# it matches, or whose held original it matches, is held as a declared PATH
# is, unless it is declared, nests with a declared PATH or resolves
# elsewhere, and is bound over its path here by a transient mount, the empty
# directory only root may enter made first where a move was cut short before
# it. A found path is never copied over a copy already there, which may be
# another directory's only one, nor held where a directory other than that
# empty one stands beside its held original. A found path that cannot be held
# is reported and left as it is, on its own filesystem or, once moved,
# unusable, and fails nothing else: what a pattern finds is never a reason to
# keep the user manager down. Run with a runtime directory, the copier lists
# such paths in its file unheld, empty when every found path is held, for a
# health check to read, and those it bound in its file bound, which
# --release, the service's stop, unmounts.
if [ "${1-}" = --release ]; then
  bound=${RUNTIME_DIRECTORY:?--release runs as the service stops}/bound
  failed=0
  if [ -e "$bound" ]; then
    while IFS= read -r path; do
      if mountpoint -q "$path"; then
        umount "$path" || failed=1
      fi
    done <"$bound"
  fi
  exit "$failed"
fi
root=$1
shift
declared=()
while [ "$#" -gt 0 ] && [ "$1" != -- ] && [ "$1" != --found ]; do
  declared+=("$1")
  shift
done
patterns=()
before=
if [ "${1-}" = --found ]; then
  shift
  before=${1:?--found names the unit its mounts stop after}
  shift
  while [ "$#" -gt 0 ] && [ "$1" != -- ]; do
    patterns+=("$1")
    shift
  done
fi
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

# The empty directory only root may enter that a move leaves at its path.
placeholder() {
  [ -d "$1" ] && [ ! -L "$1" ] && [ "$(stat -c %u:%a "$1")" = 0:0 ] && [ -z "$(ls -A "$1")" ]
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
  for other in "${declared[@]}" "${found[@]}"; do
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

# A found path, marked by a second argument, is refused where another directory
# would be lost or hidden, as a declared one is not, since nobody named it.
copy() {
  local path=$1 by_pattern=${2-}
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
    if [ -n "$by_pattern" ] && present "$path" && ! placeholder "$path"; then
      echo "$path stands beside its held original but is not the empty directory a move leaves; refusing to cover it" >&2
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
  if [ -n "$by_pattern" ] && present "$target"; then
    echo "$path has no held original, but $target is already there and may be another directory's only copy; refusing to copy over it" >&2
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

# A pattern's matches, as they resolve, with the paths whose held originals it
# matches, so that a move cut short before its empty directory was made is
# still found; but for those a declared path covers: one declared is held by
# its own mount, and one that nests with a declared path would copy into that
# one's copy, which the declared path's own check must never be failed for.
# Nothing inside a held original or a half-made copy is a match.
find_paths() {
  local pattern=$1 match path matches spelled
  local IFS=
  shopt -s nullglob
  # shellcheck disable=SC2206 # the pattern is matched, never split
  matches=($pattern $pattern.held-locally)
  shopt -u nullglob
  for match in "${matches[@]}"; do
    match=${match%.held-locally}
    case $match/ in
    *.held-locally/* | *.partial/*) continue ;;
    esac
    spelled=$match
    if ! present "$match"; then
      spelled=$match.held-locally
    fi
    if [ ! -d "$spelled" ] || [ "$(realpath -e "$spelled")" != "$spelled" ]; then
      echo "$spelled, found by $pattern, is not a directory as spelled; not held" >&2
      continue
    fi
    for path in "${declared[@]}" "${found[@]}"; do
      if [ "$path" = "$match" ]; then
        continue 2
      fi
    done
    for path in "${declared[@]}"; do
      if [[ $path == "$match"/* || $match == "$path"/* ]]; then
        echo "$match, found by $pattern, nests with $path, which is declared; not held" >&2
        continue 2
      fi
    done
    found+=("$match")
  done
}

found=()
for pattern in "${patterns[@]}"; do
  find_paths "$pattern"
done
unheld=${RUNTIME_DIRECTORY:+$RUNTIME_DIRECTORY/unheld}
bound=${RUNTIME_DIRECTORY:+$RUNTIME_DIRECTORY/bound}
for list in "$unheld" "$bound"; do
  if [ -n "$list" ]; then
    : >"$list"
  fi
done

# A found path held aside but not yet bound is bound here, ordered to stop
# only after the user manager and the sessions, as a declared path's mount is.
bind() {
  local path=$1
  local target=$root$path
  if ! mountpoint -q "$path"; then
    if [ ! -e "$path.held-locally" ] || [ ! -d "$target" ]; then
      echo "$path: not held aside, so left unbound" >&2
      return 1
    fi
    if ! present "$path"; then
      install -d -m 0000 -o root -g root "$path" || return 1
      echo "$path: made the empty directory its cut-short move had not"
    fi
    systemd-mount --quiet --no-ask-password --collect --type=none --options=bind \
      --property=DefaultDependencies=no \
      --property=Before=systemd-user-sessions.service \
      --property=Before="$before" \
      --property=Before=umount.target \
      --property=Conflicts=umount.target \
      "$target" "$path" || return 1
    echo "$path: bound from $target"
  fi
  if [ -n "$bound" ]; then
    printf '%s\n' "$path" >>"$bound"
  fi
}

pids=()
for path in "${declared[@]}"; do
  copy "$path" &
  pids+=("$!")
done
found_pids=()
for path in "${found[@]}"; do
  copy "$path" found &
  found_pids+=("$!")
done
failed=0
for pid in "${pids[@]}"; do
  wait "$pid" || failed=1
done
# Where a declared path failed, the user manager stays down and the service
# fails, so its stop, which unmounts what it bound, never runs: nothing found
# is bound then, and the next boot that succeeds binds what this one held.
for i in "${!found[@]}"; do
  path=${found[$i]}
  if ! wait "${found_pids[$i]}" || [ "$failed" != 0 ] || ! bind "$path"; then
    echo "$path, a found path, is not held locally this run; it stays where it is, unusable if it was moved" >&2
    if [ -n "$unheld" ]; then
      printf '%s\n' "$path" >>"$unheld"
    fi
  fi
done
exit "$failed"
