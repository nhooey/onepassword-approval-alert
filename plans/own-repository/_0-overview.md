---
state: proposed
needs:
  - repository-declared
  - move-with-history
  - rename-to-approval-alert
  - launchd-agent-module
  - shell-skills-drops-watcher
observed-commit: 3c5f69e
---

# Dedicated repository and package name

Move `onepassword-dialog-watcher` out of `nhooey/shell-skills` into its own repository (`nhooey/onepassword-approval-alert`) with preserved history and a `launchd` user agent module.

## Observed state

This repository is live on GitHub and holds the root Nix flake (`flake.nix`, `skills-devshell/`), `AGENTS.md`, tracked skill preferences under `.agents/skills/`, plans under `plans/`, and the baseline research report, [Alert sounds, prompt outcomes and the prompt timeout, measured on one Mac](../../docs/research/2026-11-20-sounds-outcomes-and-timeout.md#the-program-today).
The Swift program, `package.nix`, and `check-native-arm64.sh` reside in `nhooey/shell-skills` under `commands/onepassword-dialog-watcher/`, and coding agents run a manual copy or pre-command alert sounds.

## Desired state

- **Repository and history:** `nhooey/onepassword-approval-alert` on GitHub hosts the Swift program at its root with the commit history of `commands/onepassword-dialog-watcher/` from `nhooey/shell-skills`, so `git log --follow Package.swift` reaches `0babd60` "Sound an alert only while a 1Password approval dialog is up".
- **Consistent naming:** the package, executable, Swift module, `package.nix`, `--help` output, stderr prefix, and `README.md` use `onepassword-approval-alert` (`OnePasswordApprovalAlertCore` in Swift) and refer to the dialog as a `prompt`, leaving zero matches from `git grep -i -e dialog-watcher -e DialogWatcher -- ':!plans' ':!agents/reports'`.
- **Managed user agent:** the flake's `darwinModules.default` configures the program as a `launchd` user agent, and `launchctl print gui/$(id -u)/org.nixos.onepassword-approval-alert` reports it running after graphical login.
- **Upstream retired:** `nhooey/shell-skills` omits the watcher package, its source directory, and its check, and its removal commit references `nhooey/onepassword-approval-alert`.

### Check

- `git log --follow Package.swift` reaches `0babd60`, `nix flake check` passes, and `launchctl print gui/$(id -u)/org.nixos.onepassword-approval-alert` reports the agent running.

## Scope boundaries

- **Non-Goals:** changing alert sound selection or prompt outcome detection (tracked in `outcome-alerts/`).
