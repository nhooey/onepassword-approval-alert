# Outcome alerts plan

This plan expands alert playback from two timer-driven sounds to six configurable sounds (prompt, success, failure, second consecutive failure, per-second tick, and timeout) paired with empirical window observations, persistent prompt history, per-version timeout estimation, and multi-signal outcome classification.

Nodes group into three domains:

- **Sounds:** system sound defaults and CLI flags.
- **Timeout:** persistent prompt records and ceiling duration estimation.
- **Outcomes:** live window-and-log observations and classification rules.

Repository migration, renaming, and packaging live independently in [the own-repository plan](../own-repository/readme.md).
Paths in `touches` reflect the pre-rename `OnePasswordDialogWatcherCore` and `onepassword-dialog-watcher` layout and map to `OnePasswordApprovalAlertCore` and `onepassword-approval-alert` once the rename lands.
Detection and audio alerts scope strictly to `1Password`-owned prompt windows and 1Password logs across any caller (`op-ssh-agent`, `op`, `secretspec`, or 1Password desktop-app integrations), leaving non-1Password confirmation dialogs outside this plan.
