# Working on this repository

This repository holds the plans and Nix dev-shell setup for `onepassword-approval-alert`, a macOS Swift program that plays a sound when a 1Password approval prompt appears and another when it ends.
Plans live under `plans/`, and research reports live under `docs/research/`.

## Layout

- **`plans/`:** declarative plan graph for moving the Swift program here, adding outcome alerts, and exposing a `nix-darwin` `launchd` user-agent module.
- **`docs/research/`:** research notes on prompt sounds, outcome detection, and timeout estimation.
- **`nix/packages/`:** Nix package definitions (`default.nix` and `ssh-signing-wait.nix`).
- **`scripts/`:** helper scripts (`check-native-arm64.sh`).
- **`flake.nix`:** root Nix flake exposing `packages.default`, `packages.onepassword-dialog-watcher`, and `packages.ssh-signing-wait` on Darwin, with dev-only outputs partitioned into `dev/`.
- **`Sources/` and `Tests/`:** Swift packages for `onepassword-dialog-watcher` and `ssh-signing-wait` (`Package.swift`) with pure-core library targets and executable test suites.
- **`ssh-signing-wait/README.md`:** usage and behaviour reference for `packages.ssh-signing-wait`.
- **`.agents/skills.yaml`:** project skill manifest reconciled via `nix run github:nhooey/agent-skills-nix#reconcile` (or automatically by `direnv`).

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
It provides `git`, `babashka`, `plans`, and `markdown-sentence-per-line`.
