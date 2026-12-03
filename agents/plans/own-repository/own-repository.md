---
state: proposed
needs: [repository-declared, move-with-history, rename-to-approval-alert, launchd-agent-module, shell-skills-drops-watcher]
---

# The approval alert lives in its own repository, under its new name

## Observed state

The move is decided but waiting; the program's current state is documented in [the report](../../reports/2026-11-20-sounds-outcomes-and-timeout.md#the-program-today).

## Desired state

- `nhooey/onepassword-approval-alert` on GitHub holds the Swift program at its root with the history of `commands/onepassword-dialog-watcher/` from `nhooey/shell-skills`, so `git log --follow Package.swift` reaches `0babd60`.
- The program, package, `--help`, error prefix, and README all use `onepassword-approval-alert`, and `git grep -i dialog-watcher` finds nothing outside historical reports and plans.
- The flake's `nix-darwin` module runs the program as a launchd user agent (`launchctl print gui/$(id -u)/org.nixos.onepassword-approval-alert` shows it running after login).
- `nhooey/shell-skills` no longer builds or holds the program, and its removal commit names this repository.
