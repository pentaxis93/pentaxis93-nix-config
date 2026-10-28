#!/bin/sh
# Claude Code status line: the current model with its reasoning effort, how much
# of the context window is used, and the current git branch, as
# `Sonnet 5.5 (high) | 42% (84k) | main`.
#
# Claude Code writes one JSON document to stdin and prints the first line this
# script writes. The source is pentaxis93-nix-config,
# modules/home/claude/statusline-command.sh; edits made to an installed
# copy are replaced.

# Read the payload once. It is a stream, and every reader after the first
# would see it empty.
input=$(cat)

# A blank line would look the same as a dead one, so say what is missing.
if ! command -v jq >/dev/null 2>&1; then
  printf 'statusline: jq not found\n'
  exit 0
fi

model=$(printf '%s' "$input" | jq -r '.model.display_name // .model.id // empty' 2>/dev/null)
dir=$(printf '%s' "$input" | jq -r '.workspace.current_dir // .cwd // empty' 2>/dev/null)
[ -n "$model" ] || model=Claude

# The payload omits effort altogether for a model that has no such setting, and
# then the model stands alone.
effort=$(printf '%s' "$input" | jq -r '.effort.level // empty' 2>/dev/null)
[ -z "$effort" ] || model="$model ($effort)"

# The share of the context window in use, and the tokens that make it up. Claude
# Code counts input, cache-written and cache-read tokens toward the share and
# not output, and the count here follows it so the two agree. Both are null
# until the first API call and after /compact, and then the segment is left out.
context=$(printf '%s' "$input" | jq -r '
  def compact: if . >= 1000000 then "\((. / 100000 | floor) / 10)M"
    elif . >= 999500 then "1M"
    elif . >= 1000 then "\(. / 1000 | round)k"
    else "\(.)" end;
  .context_window as $c
  | if ($c.used_percentage // null) == null then empty
    else "\($c.used_percentage | round)%"
      + (if ($c.current_usage // null) == null then ""
         else " (" + (($c.current_usage | (.input_tokens // 0) + (.cache_creation_input_tokens // 0)
                                            + (.cache_read_input_tokens // 0)) | compact) + ")"
         end)
    end' 2>/dev/null)

# Skip optional locks: this runs on every refresh and must never contend with
# the git command the agent is running. A detached HEAD shows its short commit.
branch=
if [ -n "$dir" ] && [ -d "$dir" ]; then
  branch=$(git -C "$dir" --no-optional-locks symbolic-ref --quiet --short HEAD 2>/dev/null) ||
    branch=$(git -C "$dir" --no-optional-locks rev-parse --short HEAD 2>/dev/null) ||
    branch=
fi

line=$model
[ -z "$context" ] || line="$line | $context"
[ -z "$branch" ] || line="$line | $branch"
printf '%s\n' "$line"
