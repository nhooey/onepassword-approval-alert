# Working on this repository

This repository holds the plans and Nix dev-shell setup for `onepassword-approval-alert`, a macOS Swift program that plays a sound when a 1Password approval prompt appears and another when it ends.
Plans live under `plans/`, and research reports live under `agents/reports/`.

## Layout

- **`plans/`:** declarative plan graph for moving the Swift program here, adding outcome alerts, and exposing a `nix-darwin` `launchd` user-agent module.
- **`agents/reports/`:** research notes on prompt sounds, outcome detection, and timeout estimation.
- **`flake.nix`:** root Nix flake exposing `packages.default`, `packages.onepassword-dialog-watcher`, and `packages.ssh-signing-wait` on Darwin, with dev-only outputs partitioned into `dev/`.
- **`ssh-signing-wait/`:** `ssh` wrapper script, shared approval-wait library, Nix package, and bats test suite.
- **`skills-devshell/`:** isolated sub-flake invoked at runtime by the root dev shell to reconcile `.agents/skills/` without adding skill source inputs to the root `flake.lock`.

## Hygiene

- Keep public files, commits, and pull requests free of private repository names and local home-directory paths.
- Write one sentence per line in Markdown files.
- Stage new files before running Nix checks, because Nix evaluates only tracked files.

## Checks

There is no hosted CI.

- `nix fmt`: formats Nix files with `nixfmt` via `treefmt-nix`.
- `nix flake check`: verifies formatting and flake outputs.

## Dev shell

Enter the dev shell with `nix develop` (or `direnv`).
It provides `git` and reconciles the repository's skills into `.agents/skills/` from `skills-devshell/`.
