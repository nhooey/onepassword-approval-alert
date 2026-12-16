{
  description = "Plays a sound when a 1Password approval prompt appears on macOS, and another when it is approved, fails or times out";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };

    systems.url = "github:nix-systems/default";
  };

  outputs =
    inputs@{
      flake-parts,
      systems,
      ...
    }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = import systems;

      # Partition development-only outputs (`checks`, `devShells`, `formatter`)
      # into `./dev`, keeping dev-only inputs (`declarative-plans`, `devshell`,
      # `document-skills`, `treefmt-nix`) out of the root `flake.lock` for
      # downstream consumers.
      imports = [
        inputs.flake-parts.flakeModules.partitions
      ];

      partitionedAttrs = {
        checks = "dev";
        devShells = "dev";
        formatter = "dev";
      };

      partitions.dev = {
        extraInputsFlake = ./dev;
        module = {
          imports = [
            ./dev/flake-module.nix
          ];
        };
      };

      perSystem =
        { pkgs, lib, ... }:
        {
          packages = lib.optionalAttrs pkgs.stdenv.hostPlatform.isDarwin rec {
            onepassword-dialog-watcher = pkgs.callPackage ./nix/packages/default.nix { };
            default = onepassword-dialog-watcher;
            ssh-signing-wait = pkgs.callPackage ./nix/packages/ssh-signing-wait.nix { };
          };
        };
    };
}
