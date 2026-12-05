---
state: proposed
needs:
  - rename-to-approval-alert
touches:
  - flake.nix
  - flake.lock
  - package.nix
  - modules/darwin.nix
  - README.md
  - AGENTS.md
observed-commit: 3c5f69e
---

# Nix flake and nix-darwin launchd agent

## Observed state

Root `flake.nix`, `flake.lock`, `skills-devshell/`, and `AGENTS.md` provide the Nix dev shell (`agent-skills-nix`) and formatter (`treefmt-nix`), with no `packages`, `darwinModules.default`, `modules/darwin.nix`, `package.nix`, or `README.md`.
Because no login agent runs the alert, coding agents play `Antic-EncoreInfinitum` and `Text-Message-Acknowledgement-Exclamation` before commands that might trigger 1Password.

## Desired state

### Flake outputs

- **Packages:** `packages.<system>.default` and `packages.<system>.onepassword-approval-alert` build from `package.nix` on `aarch64-darwin` and `x86_64-darwin`.
- **Module:** `darwinModules.default` exports `modules/darwin.nix`.
- **Checks and formatter:** `checks` runs the package build (executing tests) and the native `arm64` check matching `nhooey/shell-skills`, with a formatter defined per `nix-flakes` conventions.

### nix-darwin launchd module

`modules/darwin.nix` exposes these options under `services.onepassword-approval-alert`:

| Option | Type | Default | CLI flag emitted when non-null |
| --- | --- | --- | --- |
| `enable` | boolean | `false` | — |
| `package` | package | flake package | — |
| `sounds.prompt` | null or path | `null` | `--prompt-sound` |
| `sounds.success` | null or path | `null` | `--success-sound` |
| `sounds.failure` | null or path | `null` | `--failure-sound` |
| `sounds.secondFailure` | null or path | `null` | `--second-failure-sound` |
| `sounds.tick` | null or path | `null` | `--tick-sound` |
| `sounds.timeout` | null or path | `null` | `--timeout-sound` |
| `tickVolume` | null or number in 0..1 | `null` | `--tick-volume` |
| `extraArgs` | list of strings | `[ ]` | appended after sound flags |
| `logFile` | null or string | `null` | sets `StandardOutPath` and `StandardErrorPath` |

When enabled, `modules/darwin.nix` defines `launchd.user.agents.onepassword-approval-alert` with:

- **`ProgramArguments`:** the package binary, flags for each non-null sound or volume option, and `extraArgs`.
- **`RunAtLoad` and `KeepAlive`:** both `true`, so login starts the agent and crashes restart it while SIGINT and SIGTERM exit `0`.
- **`LimitLoadToSessionType`:** `"Aqua"`, ensuring access to the graphical window server.
- **`ProcessType`:** `"Interactive"`, preventing macOS background throttling of the half-second poll timer.
- **`StandardOutPath` and `StandardErrorPath`:** both set to `logFile` when non-null, and omitted otherwise.

The sound and volume options align with [the alert configuration node](../outcome-alerts/sounds/alert-configuration.md).
If `launchd-agent-module` lands before `alert-configuration`, the module maps only the two flags present in the binary (`--first-sound` and `--second-sound` via `sounds.first` and `sounds.second`) until `alert-configuration` introduces the six sound flags and `--tick-volume`.

### Single alert source for coding agents

The launchd user agent provides the sole prompt sound: `AGENTS.md` and coding-agent briefs omit pre-command `Antic-EncoreInfinitum` and `Text-Message-Acknowledgement-Exclamation` alerts before push, fetch, `secretspec`, `op`, or SSH commands, leaving non-prompted commands silent and prompted commands audible once.
This covers every `1Password`-owned approval prompt regardless of caller (`op-ssh-agent`, `op`, `secretspec`, or 1Password desktop-app integrations), while any local credential proxy's own non-1Password confirmation dialogs stay outside its scope.

### Checks

- `nix flake check` passes on Apple silicon.
- A Nix evaluation test verifies `services.onepassword-approval-alert` option defaults and the generated `launchd.user.agents.onepassword-approval-alert.serviceConfig.ProgramArguments`.
- After `darwin-rebuild switch` (with any manually started copy stopped), the agent is registered and a live 1Password prompt plays one alert.

## Transition

1. Extend `flake.nix` and `flake.lock` following `nix-flakes` conventions to expose `packages`, `checks`, and `darwinModules.default` alongside the existing dev shell and formatter.
2. Implement `modules/darwin.nix` with the `services.onepassword-approval-alert` options and `launchd.user.agents.onepassword-approval-alert` configuration, plus a Nix module evaluation test in `checks`.
3. Document the flake outputs and nix-darwin module in `README.md`.
4. Remove the pre-command 1Password alert rule from `AGENTS.md` and agent briefs once the launchd agent is enabled via `darwin-rebuild switch`.
5. Run `nix flake check` and verify live launchd registration and single-alert behavior.
