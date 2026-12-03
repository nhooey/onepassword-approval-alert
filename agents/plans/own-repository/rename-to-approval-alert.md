---
state: proposed
needs: [move-with-history]
touches: [Package.swift, Sources, Tests, package.nix, check-native-arm64.sh, README.md]
---

# The program is named onepassword-approval-alert throughout

## Observed state

After moving from `shell-skills`, the package, executable, Swift module, test target, CLI help, stderr prefix, README, and `Compromise:` comments still carry the `onepassword-dialog-watcher` name and "dialog" wording.

## Desired state

One commit renames everything that carries the old name using `git mv` for folders so `git log --follow` crosses the rename:

| Today                                                           | Becomes                                             |
| --------------------------------------------------------------- | --------------------------------------------------- |
| the package and executable `onepassword-dialog-watcher`         | `onepassword-approval-alert`                        |
| the module `OnePasswordDialogWatcherCore`                       | `OnePasswordApprovalAlertCore`                      |
| `Sources/onepassword-dialog-watcher/`                           | `Sources/onepassword-approval-alert/`               |
| the tests target `onepassword-dialog-watcher-tests`             | `onepassword-approval-alert-tests`                  |
| `pname` and `mainProgram` in `package.nix`                      | `onepassword-approval-alert`                        |
| the usage lines and examples in `helpText`                      | the new name                                        |
| the error prefix `onepassword-dialog-watcher:` on stderr        | `onepassword-approval-alert:`                       |
| the README's title, commands, and layout section                | the new name                                        |
| "dialog" in the help, the README, and the output lines          | "prompt", the word 1Password and this plan use      |
| the comments `Compromise: plan node onepassword-dialog-watcher` | the id of the node here that records the compromise |

- The notification group `1password-approval` and its notification text keep their existing values.
- An implemented plan node here records the polling and Quick Access width compromises referenced by the four `Compromise:` comments.
- `git grep -i -e dialog-watcher -e DialogWatcher` finds nothing outside `agents/`.
- `onepassword-approval-alert --help` names only the new program, and option parser tests pass.

## Transition

- Rename the folders with `git mv`, update package/module/target/CLI/README strings, and add the implemented compromise plan node that the `Compromise:` comments point to.
- Verify with `git grep`, `onepassword-approval-alert --help`, and the test suite.
