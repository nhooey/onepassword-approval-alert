---
state: proposed
needs:
  - launchd-agent-module
touches:
  - nhooey/shell-skills:commands/onepassword-dialog-watcher
  - nhooey/shell-skills:flake.nix
  - nhooey/shell-skills:README.md
---

# Upstream watcher removal from shell-skills

## Observed state

`nhooey/shell-skills` hosts `commands/onepassword-dialog-watcher/`, builds `onepassword-dialog-watcher`, runs `onepassword-dialog-watcher-native-arm64` in `flake.nix`, lists the command in `README.md`, and may be referenced by skills as `nix run .#onepassword-dialog-watcher`.

## Desired state

- **Source and flake removal:** `nhooey/shell-skills` omits `commands/onepassword-dialog-watcher/`, the `onepassword-dialog-watcher` package, the `onepassword-dialog-watcher-native-arm64` check, and corresponding `README.md` entries.
- **Traceable commit:** the removal commit in `nhooey/shell-skills` names `nhooey/onepassword-approval-alert` as the destination repository and cites the final `nhooey/shell-skills` commit that held the package.
- **Updated skill references:** skills across skill repositories refer to `onepassword-approval-alert` rather than `nix run .#onepassword-dialog-watcher`.
- **Verification:** `nix flake check` passes in `nhooey/shell-skills`, and `git grep -i onepassword-dialog-watcher` finds zero matches there.

## Transition

1. Wait until `launchd-agent-module` is active on Neil's Mac so alert coverage has zero gap.
2. Open a pull request in `nhooey/shell-skills` deleting `commands/onepassword-dialog-watcher/`, the package and `native-arm64` check from `flake.nix`, and its lines in `README.md`, noting `nhooey/onepassword-approval-alert` and the last `shell-skills` commit holding it in the commit message.
3. Run `git grep` across skill repositories for `onepassword-dialog-watcher` and update any skill references to `onepassword-approval-alert`.
4. Verify `nix flake check` and `git grep -i onepassword-dialog-watcher` in `nhooey/shell-skills`.
