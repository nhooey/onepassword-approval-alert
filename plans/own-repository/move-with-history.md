---
state: proposed
needs:
  - repository-declared
touches:
  - Package.swift
  - Sources
  - Tests
  - package.nix
  - check-native-arm64.sh
  - README.md
observed-commit: 3c5f69e
---

# Program history import from shell-skills

## Observed state

The Swift sources, tests, `Package.swift`, `package.nix`, `check-native-arm64.sh`, and `README.md` live at `commands/onepassword-dialog-watcher/` in `nhooey/shell-skills`, while this repository holds the root Nix flake, `skills-devshell/`, `AGENTS.md`, tracked skill preferences under `.agents/skills/`, plans, and reports.

## Desired state

- **Root layout:** all files from `commands/onepassword-dialog-watcher/` sit at the root of `nhooey/onepassword-approval-alert` with their pre-rename identifiers intact, keeping the file move separate from the rename commit.
- **Preserved commit lineage:** `git log --oneline -- Package.swift` reaches the split counterpart of `0babd60` "Sound an alert only while a 1Password approval dialog is up" with original author, date, and message preserved, joined to the repository's plan history via merge rather than history rewrite.
- **Exact content match:** `git diff <scratch-master>:commands/onepassword-dialog-watcher HEAD -- Package.swift Sources Tests package.nix check-native-arm64.sh README.md` is empty.
- **Local build and tests:** `swift build` and the Swift test executable pass from the repository root.

## Transition

1. Clone `nhooey/shell-skills` into a temporary scratch folder and run `git subtree split --prefix=commands/onepassword-dialog-watcher --branch approval-alert-history` on `master`.
2. In this repository, run `git fetch <scratch-clone> approval-alert-history` followed by `git merge --allow-unrelated-histories FETCH_HEAD`, recording the source repository (`nhooey/shell-skills`), source prefix (`commands/onepassword-dialog-watcher`), and split base commit in the merge commit message.
3. Push a feature branch to `nhooey/onepassword-approval-alert` over an SSH remote and open a pull request merged without squashing so the merge commit and lineage into `master` stay intact.
4. Confirm `git log --oneline -- Package.swift`, the empty diff against the scratch clone, and a passing `swift build` and test run.
