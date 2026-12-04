---
state: implemented
touches: []
---

# GitHub repository declaration

## Observed state

The `nhooey/onepassword-approval-alert` repository is live on GitHub with public visibility, default branch `master`, and all six topics (`1password`, `launchd`, `macos`, `nix-darwin`, `nix-flake`, and `swift`).

## Desired state

- **Account configuration:** the account's configuration repository declares `onepassword-approval-alert` with a description and topics `1password`, `launchd`, `macos`, `nix-darwin`, `nix-flake`, and `swift`.
- **GitHub settings:** the repository uses public visibility, default branch `master`, and the standard public-repository default-branch ruleset.
- **Verification:** `gh repo view nhooey/onepassword-approval-alert` prints the configured description and topics.

## Transition

1. Add the `onepassword-approval-alert` entry (name, description, and the six topics) to the account's configuration repository.
2. Merge the configuration repository change and apply it.
3. Verify the remote metadata with `gh repo view nhooey/onepassword-approval-alert`.
