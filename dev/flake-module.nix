{
  inputs,
  self,
  ...
}:
{
  imports = [
    inputs.agent-skills-nix.flakeModules.devshellSkills
    inputs.treefmt-nix.flakeModule
  ];

  # numtide/devshell installs its launcher as $DEVSHELL_DIR/bin/<name>,
  # so the name must not shadow `onepassword-approval-alert`.
  agent-skills-nix.devshellSkills = {
    name = "onepassword-approval-alert-dev";
  };

  perSystem =
    {
      pkgs,
      lib,
      system,
      self',
      ...
    }:
    let
      markdownSentencePerLinePkg = inputs.document-skills.packages.${system}.markdown-sentence-per-line;
      plansPkg = inputs.declarative-plans.packages.${system}.plans;
    in
    {
      checks = {
        plans =
          pkgs.runCommand "plans-check"
            {
              nativeBuildInputs = [
                plansPkg
                pkgs.jq
              ];
            }
            ''
              set -euo pipefail
              out_json=$(plans -C ${self} check --json)
              echo "$out_json"
              jq -e '.ok == true and (.errors | length == 0) and (.warnings | length == 0)' <<<"$out_json" >/dev/null
              touch "$out"
            '';
      }
      // lib.optionalAttrs pkgs.stdenv.hostPlatform.isDarwin {
        inherit (self'.packages) onepassword-dialog-watcher ssh-signing-wait;
      }
      // lib.optionalAttrs (pkgs.stdenv.hostPlatform.isDarwin && pkgs.stdenv.hostPlatform.isAarch64) {
        onepassword-dialog-watcher-native-arm64 =
          pkgs.runCommand "onepassword-dialog-watcher-native-arm64"
            {
              nativeBuildInputs = [
                pkgs.cctools
                pkgs.file
              ];
              watcher = self'.packages.onepassword-dialog-watcher;
              terminalNotifier = pkgs.terminal-notifier;
            }
            (builtins.readFile ../check-native-arm64.sh);
      };

      treefmt = {
        projectRootFile = "flake.nix";
        programs.nixfmt.enable = true;
      };

      devshells.default = {
        packages = [
          markdownSentencePerLinePkg
          plansPkg
          pkgs.babashka
          pkgs.git
        ];
      };
    };
}
