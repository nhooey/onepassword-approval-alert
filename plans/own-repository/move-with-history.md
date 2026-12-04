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
observed-commit: cf9deb0
---

# Program history import from shell-skills

## Observed state

The Swift sources, tests, `Package.swift`, `package.nix`, `check-native-arm64.sh`, and `README.md` live at `commands/onepassword-dialog-watcher/` in `nhooey/shell-skills`, while this repository holds the root Nix flake, `AGENTS.md`, skills, plans, and reports.

## Desired state

- **Root layout:** all files from `commands/onepassword-dialog-watcher/` sit at the root of `nhooey/onepassword-approval-alert` with their pre-rename identifiers intact, keeping the file move separate from the rename commit.
- **Preserved commit lineage:** `git log --oneline -- Package.swift` reaches the split counterpart of `0babd60` "Sound an alert only while a 1Password approval dialog is up" with original author, date, and message preserved, joined to the plan commits already in this repository via merge rather than history rewrite.
- **Exact content match:** `git diff <scratch-master>:commands/onepassword-dialog-watcher HEAD -- . ':!agents' ':!plans'` is empty.
- **Local build and tests:** `swift build` and the Swift test executable pass from the repository root.

## Transition

1. Clone `nhooey/shell-skills` into a temporary scratch folder and run `git subtree split --prefix=commands/onepassword-dialog-watcher --branch approval-alert-history` on `master`.
2. In this repository, run `git fetch <scratch-clone> approval-alert-history` followed by `git merge --allow-unrelated-histories FETCH_HEAD`, recording the source repository (`nhooey/shell-skills`), source prefix (`commands/onepassword-dialog-watcher`), and split base commit in the merge commit message.
3. Push `master` to `nhooey/onepassword-approval-alert` over an SSH remote.
4. Confirm `git log --oneline -- Package.swift`, the empty diff against the scratch clone, and a passing `swift build` and test run.
