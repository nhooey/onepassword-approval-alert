---
state: proposed
needs:
  - move-with-history
touches:
  - Package.swift
  - Sources
  - Tests
  - package.nix
  - check-native-arm64.sh
  - README.md
  - plans
observed-commit: 3c5f69e
---

# Package, symbol, and documentation rename

## Observed state

Once imported from `nhooey/shell-skills`, the package, executable, Swift module, test target, Nix derivation, CLI help text, stderr prefix, and `README.md` use `onepassword-dialog-watcher` (`OnePasswordDialogWatcherCore`) and refer to the UI as a `dialog`.
Four source comments in `nhooey/shell-skills` read `Compromise: plan node onepassword-dialog-watcher`, pointing to a node ID absent from `nhooey/shell-skills` and this repository.

## Desired state

- **Identifier and wording consistency:** every target in the rename table uses `onepassword-approval-alert` (`OnePasswordApprovalAlertCore`) and `prompt`, while the notification group `1password-approval` and notification body text stay unchanged.
- **Followable moves:** source directories move via `git mv` so `git log --follow` crosses the rename.
- **Recorded polling compromise:** a `state: proposed` compromise node inside a plan folder under `plans/` (such as `plans/own-repository/`) documents the ideal replacement for polling `CGWindowListCopyWindowInfo` and identifying Quick Access by its 550-point width, and the four source comments carry only `Compromise: plan node <id>` pointing to that node.
- **Verification:** `git grep -i -e dialog-watcher -e DialogWatcher -- ':!plans' ':!agents/reports'` yields no matches, `onepassword-approval-alert --help` names only `onepassword-approval-alert`, option-parser tests pass, and `plans check` passes.

| Pre-rename symbol or string | Target symbol or string |
| --- | --- |
| Package and executable `onepassword-dialog-watcher` | `onepassword-approval-alert` |
| Swift module `OnePasswordDialogWatcherCore` | `OnePasswordApprovalAlertCore` |
| Directory `Sources/onepassword-dialog-watcher/` | `Sources/onepassword-approval-alert/` |
| Test target `onepassword-dialog-watcher-tests` | `onepassword-approval-alert-tests` |
| `pname` and `mainProgram` in `package.nix` | `onepassword-approval-alert` |
| Usage lines and examples in `helpText` | `onepassword-approval-alert` |
| Stderr prefix `onepassword-dialog-watcher:` | `onepassword-approval-alert:` |
| Title, commands, and layout in `README.md` | `onepassword-approval-alert` |
| `dialog` in help text, `README.md`, and output lines | `prompt` |
| Four comments `Compromise: plan node onepassword-dialog-watcher` | `Compromise: plan node <id>` naming the proposed compromise node |

## Transition

1. Move `Sources/onepassword-dialog-watcher/` with `git mv` to `Sources/onepassword-approval-alert/`.
2. Rename the package, targets, module imports, `package.nix` metadata, `check-native-arm64.sh` references, `helpText`, stderr prefix, output lines, and `README.md` entries according to the table, replacing `dialog` with `prompt` while keeping notification group `1password-approval`.
3. Add a `state: proposed` compromise node inside a plan folder under `plans/` (such as `plans/own-repository/`) framed per `design-hygiene-ideal-then-compromise`: name the ideal work in its title and slug, record the `CGWindowListCopyWindowInfo` twice-per-second polling and 550-point Quick Access width heuristic in `## Observed state`, state the ideal API-driven detection in `## Desired state`, and specify removal conditions in `## Transition`.
4. Point the four `Compromise: plan node <id>` comments in the Swift source at the created proposed node ID without embedding rationale or history in the code comments.
5. Verify with `git grep -i -e dialog-watcher -e DialogWatcher -- ':!plans' ':!agents/reports'`, `onepassword-approval-alert --help`, Swift tests, and `plans check`.
