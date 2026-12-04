# Own repository plan

This plan migrates the Swift approval alert package out of `nhooey/shell-skills` into `nhooey/onepassword-approval-alert`, renames it across code and documentation, provides its Nix flake and `launchd` module, and retires the upstream copy.

Feature work on outcome detection and multi-sound alerts lives separately in [the outcome-alerts plan](../outcome-alerts/readme.md) so neither stream blocks the other.
