{
  description = "Development-only flake inputs for onepassword-approval-alert";

  inputs = {
    # Named with a `dev-` prefix so `flake-parts` `partitions` (`inputs //
    # extraInputs`) does not shadow the root flake's `nixpkgs`, `flake-parts`,
    # or `systems` inside the `dev` partition, while still deduplicating those
    # transitive inputs within `dev/flake.lock`.
    dev-nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    dev-flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "dev-nixpkgs";
    };

    dev-systems.url = "github:nix-systems/default";

    agent-skills-nix = {
      url = "github:nhooey/agent-skills-nix";
      inputs = {
        flake-parts.follows = "dev-flake-parts";
        nixpkgs.follows = "dev-nixpkgs";
        systems.follows = "dev-systems";
      };
    };

    declarative-plans = {
      url = "github:nhooey/declarative-plans";
      inputs = {
        flake-parts.follows = "dev-flake-parts";
        nixpkgs.follows = "dev-nixpkgs";
        systems.follows = "dev-systems";
      };
    };

    document-skills = {
      url = "github:nhooey/document-skills";
      inputs = {
        flake-parts.follows = "dev-flake-parts";
        nixpkgs.follows = "dev-nixpkgs";
        systems.follows = "dev-systems";
        treefmt-nix.follows = "treefmt-nix";
      };
    };

    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "dev-nixpkgs";
    };
  };

  outputs = _: { };
}
