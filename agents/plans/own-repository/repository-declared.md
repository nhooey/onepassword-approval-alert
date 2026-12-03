---
state: proposed
touches: []
---

# The account's configuration repository declares the onepassword-approval-alert repository

## Observed state

The `onepassword-approval-alert` repository declaration in the account's configuration repository has not yet been merged and applied.

## Desired state

- The account's configuration repository declares `onepassword-approval-alert` with a description and the topics `1password`, `launchd`, `macos`, `nix-darwin`, `nix-flake`, and `swift`.
- It is public, on `master`, with the default-branch ruleset of every public repository.
- `gh repo view nhooey/onepassword-approval-alert` shows the description and topics.

## Transition

- Merge the repository entry in the account's configuration repository and apply the configuration.
- Verify the repository description and topics with `gh repo view nhooey/onepassword-approval-alert`.
