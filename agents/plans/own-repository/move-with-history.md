---
state: proposed
needs: [repository-declared]
touches: [Package.swift, Sources, Tests, package.nix, check-native-arm64.sh, README.md]
---

# The program's files and history move from shell-skills

## Observed state

The Swift program currently lives under `commands/onepassword-dialog-watcher/` in `nhooey/shell-skills`, while this repository holds only the plans and reports.

## Desired state

- The files of `commands/onepassword-dialog-watcher/` live at this repository's root with their full commit history joined by merge (not rebase, preserving existing plan commit hashes).
- The original names stay unchanged in this step so history separates the move from the rename.
- `git log --oneline -- Package.swift` reaches `0babd60`'s split counterpart with author, date, and message unchanged.
- `git diff <scratch clone's master>:commands/onepassword-dialog-watcher HEAD -- . ':!agents'` is empty.
- `swift build` and the test executable pass from the repository root.

## Transition

1. Clone `nhooey/shell-skills` to a temporary scratch folder and run `git subtree split --prefix=commands/onepassword-dialog-watcher --branch approval-alert-history` on its `master`.
2. Fetch `approval-alert-history` into this repository and merge it with `git merge --allow-unrelated-histories FETCH_HEAD`, recording the source repository, path, and split commit in the merge commit message.
3. Push `master` to `nhooey/onepassword-approval-alert` over SSH and verify `swift build` and tests pass.
