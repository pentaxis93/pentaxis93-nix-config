# Project instructions

This public repository holds the Nix configuration of the operator's machines.
`hosts/<name>` holds a machine's own facts; `modules/` holds what hosts share,
with `modules/common.nix` as what every host gets.

Decisions that bind more than one WeForge repository are recorded in weforge-ecosystem (`rad:z4AwmzGV2fgzyck7sCvy8cwNqeJpY`), a private repository; a change that touches such a decision cites the record there or proposes one.

Checks: tests/run

The checks build on whatever Nix the machine has. On a controller without Nix,
`NIX`, `WEFORGE_INFRA_EXTRA_CHECKOUT` and `NIX_CHECK_STORE` point them at
weforge-infra's `bin/nix`, as the README shows.

Delivery: Radicle patches to main. A change is done once its patch is merged to main; weforge-infra deploys it by bumping its input.

Nothing private is committed here; anything only the deploying side knows is a
`pentaxis93.*` option with no default.

## WeForge Method

This project works under WeForge Method. Before acting on a request, use the
`weforge:method` skill (`/weforge:method` in Claude Code, `$weforge:method` in
Codex) and follow what it gives you.
