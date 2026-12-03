---
state: proposed
needs: [rename-to-approval-alert]
touches: [flake.nix, flake.lock, package.nix, modules/darwin.nix, README.md, AGENTS.md]
---

# The flake builds the program and offers a nix-darwin launchd agent module

## Observed state

This repository does not yet have its own `flake.nix` or a `nix-darwin` `launchd` user agent module, and coding agents still play manual alert sounds before commands that may trigger 1Password prompts.

## Desired state

- `flake.nix` follows the `nix-flakes` conventions and exports `packages.<system>.default` and `.onepassword-approval-alert` (for `aarch64-darwin` and `x86_64-darwin`), `darwinModules.default`, `checks` (package tests and the native-arm64 check), and a formatter.
- `modules/darwin.nix` is exported as `darwinModules.default` with these options:

| Option                                                                                  | Type            | Default                       |
| --------------------------------------------------------------------------------------- | --------------- | ----------------------------- |
| `services.onepassword-approval-alert.enable`                                            | boolean         | `false`                       |
| `services.onepassword-approval-alert.package`                                           | package         | this flake's package          |
| `services.onepassword-approval-alert.sounds.prompt`, `.success`, `.failure`, `.timeout` | null or path    | `null`, the program's default |
| `services.onepassword-approval-alert.extraArgs`                                         | list of strings | `[ ]`                         |
| `services.onepassword-approval-alert.logFile`                                           | null or string  | `null`                        |

- When enabled, the module configures `launchd.user.agents.onepassword-approval-alert` with `ProgramArguments` (program, configured `--<name>-sound` flags, then `extraArgs`), `RunAtLoad = true`, `KeepAlive = true`, `LimitLoadToSessionType = "Aqua"`, `ProcessType = "Interactive"`, and optional `StandardOutPath`/`StandardErrorPath` from `logFile`.
- Sound options match [alert configuration](../outcome-alerts/alert-configuration.md), or the two existing sounds if built beforehand.
- Once the launchd agent runs at login, coding agents stop playing manual pre-command alert chimes before push, fetch, `secretspec`, `op`, or SSH commands.
- `nix flake check` passes on Apple silicon, a Nix test validates the evaluated `ProgramArguments`, and after `darwin-rebuild switch` a real prompt sounds once.

## Transition

- Add `flake.nix`, `flake.lock`, `modules/darwin.nix`, Nix module evaluation tests, and documentation in `README.md` and `AGENTS.md`.
- Stop any hand-started copy from `shell-skills`, switch nix-darwin with the module enabled, and retire the manual pre-command agent sound rule.
