#!/usr/bin/env bash
set -euo pipefail

create=$1
remove=$2
root=$3
sandbox=$(mktemp -d)
trap 'rm -rf "$sandbox"' EXIT
export HOME="$sandbox/home"
export GIT_CONFIG_NOSYSTEM=1
mkdir -p "$HOME" "$root" "$sandbox/demo" "$sandbox/outside"
git -C "$sandbox/demo" init -q
git -C "$sandbox/demo" config user.name Test
git -C "$sandbox/demo" config user.email test@example.invalid
git -C "$sandbox/demo" commit -q --allow-empty -m initial
repo=$sandbox/demo
target=$root/demo/bold-oak

create_tree() {
    jq -n --arg name "$1" --arg cwd "$2" '{name: $name, cwd: $cwd}' | "$create"
}

remove_tree() {
    jq -n --arg path "$1" '{worktree_path: $path}' | "$remove"
}

creates_under_repository_name() {
    create_tree bold-oak "$repo" > "$sandbox/stdout"
    printf '%s\n' "$target" > "$sandbox/expected"
    cmp "$sandbox/expected" "$sandbox/stdout"
    test "$(git -C "$target" branch --show-current)" = worktree-bold-oak
    test "$(git -C "$target" rev-parse HEAD)" = "$(git -C "$repo" rev-parse HEAD)"
}

names_the_main_repository_from_a_worktree() {
    mkdir -p "$target/nested"
    test "$(create_tree second "$target/nested")" = "$root/demo/second"
    test "$(git -C "$root/demo/second" branch --show-current)" = worktree-second
}

refuses_unsafe_names() {
    local name
    find "$root" -print | sort > "$sandbox/before"
    git -C "$repo" for-each-ref > "$sandbox/refs-before"
    for name in '' . a/b .. a..b ../escape 'with space' $'with\nnewline' $'trailing\n'; do
        if create_tree "$name" "$repo" > "$sandbox/stdout"; then
            echo "accepted unsafe name: $name" >&2
            return 1
        fi
        test ! -s "$sandbox/stdout"
        find "$root" -print | sort > "$sandbox/after"
        cmp "$sandbox/before" "$sandbox/after"
        git -C "$repo" for-each-ref > "$sandbox/refs-after"
        cmp "$sandbox/refs-before" "$sandbox/refs-after"
    done
}

refuses_existing_target() {
    printf 'keep me\n' > "$target/marker"
    git -C "$repo" worktree list --porcelain > "$sandbox/before"
    if create_tree bold-oak "$repo" > "$sandbox/stdout"; then return 1; fi
    test ! -s "$sandbox/stdout"
    test "$(cat "$target/marker")" = 'keep me'
    git -C "$repo" worktree list --porcelain > "$sandbox/after"
    cmp "$sandbox/before" "$sandbox/after"
    mkdir "$root/demo/occupied"
    if create_tree occupied "$repo"; then return 1; fi
    test -z "$(git -C "$repo" branch --list worktree-occupied)"
}

refuses_outside_git() {
    if create_tree outside "$sandbox/outside" > "$sandbox/stdout"; then return 1; fi
    test ! -s "$sandbox/stdout"
    test ! -e "$root/outside"
}

stdout_is_only_the_path() {
    create_tree quiet "$repo" > "$sandbox/stdout"
    printf '%s\n' "$root/demo/quiet" > "$sandbox/expected"
    cmp "$sandbox/expected" "$sandbox/stdout"
}

starts_from_the_requesting_worktree() {
    create_tree parent "$repo" > /dev/null
    git -C "$root/demo/parent" commit -q --allow-empty -m 'work in progress'
    test "$(create_tree child "$root/demo/parent")" = "$root/demo/child"
    test "$(git -C "$root/demo/child" rev-parse HEAD)" = "$(git -C "$root/demo/parent" rev-parse HEAD)"
}

removes_inside_root() {
    # The marker is untracked: removal must use --force.
    remove_tree "$target"
    test ! -e "$target"
    if git -C "$repo" worktree list --porcelain | grep -Fx "worktree $target"; then return 1; fi
    # The branch has no commits of its own, so main already holds its work.
    test -z "$(git -C "$repo" branch --list worktree-bold-oak)"
}

keeps_branch_holding_the_only_copy() {
    create_tree unsaved "$repo" > /dev/null
    git -C "$root/demo/unsaved" commit -q --allow-empty -m 'unsaved work'
    remove_tree "$root/demo/unsaved"
    test ! -e "$root/demo/unsaved"
    git -C "$repo" show-ref --verify --quiet refs/heads/worktree-unsaved
}

removes_branch_once_a_patch_holds_its_work() {
    create_tree proposed "$repo" > /dev/null
    git -C "$root/demo/proposed" commit -q --allow-empty -m 'proposed work'
    git -C "$repo" update-ref refs/remotes/rad/patches/0123 "$(git -C "$root/demo/proposed" rev-parse HEAD)"
    remove_tree "$root/demo/proposed"
    test -z "$(git -C "$repo" branch --list worktree-proposed)"
}

reuses_a_name_after_removal() {
    create_tree again "$repo" > /dev/null
    remove_tree "$root/demo/again"
    test "$(create_tree again "$repo")" = "$root/demo/again"
    remove_tree "$root/demo/again"
}

keeps_branches_it_did_not_create() {
    git -C "$repo" worktree add -q -b feature "$root/demo/feature" HEAD
    remove_tree "$root/demo/feature"
    git -C "$repo" show-ref --verify --quiet refs/heads/feature
}

removes_detached_tree() {
    git -C "$repo" worktree add -q --detach "$root/demo/detached" HEAD
    remove_tree "$root/demo/detached"
    test ! -e "$root/demo/detached"
}

refuses_removal_outside_root() {
    local path status
    # Real Git worktrees outside the root make a missing guard destructive.
    git -C "$repo" worktree add -q -b outside "$sandbox/x" HEAD
    git -C "$repo" worktree add -q -b sibling "${root}-sibling" HEAD
    ln -s "$sandbox/x" "$root/escape"
    for path in "$sandbox/x" "$root/../$(basename "$sandbox")/x" "$root" "$root/../$(basename "$root")-sibling" "$root/escape" "$root/escape/../x"; do
        status=0
        remove_tree "$path" || status=$?
        test "$status" -eq 1
        test -d "$sandbox/x"
        test -d "${root}-sibling"
        test -d "$root"
    done
    git -C "$repo" worktree remove --force "${root}-sibling"
}

cleans_up_after_obstructed_parent() {
    git clone -q "$repo" "$sandbox/obstructed"
    printf 'keep this obstruction\n' > "$root/obstructed"
    if create_tree retry "$sandbox/obstructed" > "$sandbox/stdout"; then return 1; fi
    test ! -s "$sandbox/stdout"
    test -z "$(git -C "$sandbox/obstructed" branch --list worktree-retry)"
    test ! -d "$root/obstructed/retry"
    test "$(cat "$root/obstructed")" = 'keep this obstruction'
    rm "$root/obstructed"
    # A retry must succeed after the external obstruction is removed.
    test "$(create_tree retry "$sandbox/obstructed")" = "$root/obstructed/retry"
    remove_tree "$root/obstructed/retry"
}

cleans_up_after_checkout_failure() {
    git clone -q "$repo" "$sandbox/checkout-failure"
    mkdir "$sandbox/failing-hooks"
    printf '#!/bin/sh\nexit 1\n' > "$sandbox/failing-hooks/post-checkout"
    chmod +x "$sandbox/failing-hooks/post-checkout"
    git -C "$sandbox/checkout-failure" config core.hooksPath "$sandbox/failing-hooks"
    git -C "$sandbox/checkout-failure" worktree list --porcelain > "$sandbox/before"
    if create_tree retry "$sandbox/checkout-failure" > "$sandbox/stdout"; then return 1; fi
    test ! -s "$sandbox/stdout"
    test -z "$(git -C "$sandbox/checkout-failure" branch --list worktree-retry)"
    test ! -e "$root/checkout-failure"
    git -C "$sandbox/checkout-failure" worktree list --porcelain > "$sandbox/after"
    cmp "$sandbox/before" "$sandbox/after"
    git -C "$sandbox/checkout-failure" config --unset core.hooksPath
    test "$(create_tree retry "$sandbox/checkout-failure")" = "$root/checkout-failure/retry"
    remove_tree "$root/checkout-failure/retry"
}

refuses_existing_branch_without_changes() {
    git -C "$repo" branch worktree-reserved HEAD
    git -C "$repo" for-each-ref > "$sandbox/refs-before"
    find "$root" -print | sort > "$sandbox/before"
    if create_tree reserved "$repo" > "$sandbox/stdout"; then return 1; fi
    test ! -s "$sandbox/stdout"
    git -C "$repo" for-each-ref > "$sandbox/refs-after"
    cmp "$sandbox/refs-before" "$sandbox/refs-after"
    find "$root" -print | sort > "$sandbox/after"
    cmp "$sandbox/before" "$sandbox/after"
}

accepts_leading_hyphen_literally() {
    test "$(create_tree -x "$repo")" = "$root/demo/-x"
    test "$(git -C "$root/demo/-x" branch --show-current)" = worktree--x
    remove_tree "$root/demo/-x"
}

accepts_unknown_json_fields() {
    jq -n --arg cwd "$repo" '{name: "extra", cwd: $cwd, unknown: {future: true}}' | "$create" > "$sandbox/stdout"
    printf '%s\n' "$root/demo/extra" > "$sandbox/expected"
    cmp "$sandbox/expected" "$sandbox/stdout"
    jq -n --arg path "$root/demo/extra" '{worktree_path: $path, unknown: ["future"]}' | "$remove"
    test ! -e "$root/demo/extra"
}

for case in cleans_up_after_obstructed_parent cleans_up_after_checkout_failure refuses_existing_branch_without_changes creates_under_repository_name names_the_main_repository_from_a_worktree refuses_unsafe_names accepts_leading_hyphen_literally accepts_unknown_json_fields refuses_existing_target refuses_outside_git stdout_is_only_the_path starts_from_the_requesting_worktree removes_inside_root keeps_branch_holding_the_only_copy removes_branch_once_a_patch_holds_its_work reuses_a_name_after_removal keeps_branches_it_did_not_create removes_detached_tree refuses_removal_outside_root; do
    echo "== $case"
    "$case"
done
