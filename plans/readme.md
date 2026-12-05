# Approval alert plans

Plans divide along two independent streams so packaging and migration never block audio or outcome work.

- **[Own repository](own-repository/readme.md):** migrates the Swift package out of `nhooey/shell-skills`, renames it to `onepassword-approval-alert`, adds the `nix-darwin` `launchd` user-agent module, and retires the upstream copy.
- **[Outcome alerts](outcome-alerts/readme.md):** replaces the two-sound timer with configurable prompt, tick, and outcome sounds backed by empirical observations, persistent history, per-version timeout estimation, and multi-signal classification.

## Scope and external boundaries

`onepassword-approval-alert` monitors only `1Password`-owned macOS approval prompt windows and 1Password logs, providing audible cues regardless of which caller triggered 1Password (`op-ssh-agent`, `op`, `secretspec`, desktop apps, or 1Password desktop-app integrations).
Local credential-injecting proxies or wrappers that issue their own non-1Password confirmation dialogs and suppress per-command 1Password prompts via cached short-lived tokens sit outside this scope: `onepassword-approval-alert` stays quiet on cached proxy requests and alerts only when 1Password itself opens a prompt.
