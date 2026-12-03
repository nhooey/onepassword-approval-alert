---
state: proposed
needs: [launchd-agent-module]
touches: [shell-skills commands/onepassword-dialog-watcher, shell-skills flake.nix, shell-skills README.md]
---

# shell-skills no longer holds the program

## Observed state

`nhooey/shell-skills` still contains `commands/onepassword-dialog-watcher/`, its flake package and native-arm64 check, and skill references to `onepassword-dialog-watcher`.

## Desired state

- `commands/onepassword-dialog-watcher/`, its flake package, its `onepassword-dialog-watcher-native-arm64` check, and README references are removed from `nhooey/shell-skills` once the launchd agent from this repository is running.
- The removal commit message records `nhooey/onepassword-approval-alert` and the last `shell-skills` commit that held the program.
- Any skill referencing `nix run .#onepassword-dialog-watcher` is updated to name `onepassword-approval-alert`.
- `nix flake check` passes in `shell-skills` and `git grep -i onepassword-dialog-watcher` finds nothing there.

## Transition

- Open a pull request in `nhooey/shell-skills` removing `commands/onepassword-dialog-watcher/` and its flake and README entries after the launchd module is active.
- Update any skills mentioning `onepassword-dialog-watcher` to reference `onepassword-approval-alert`.
