# The entry point of this repository. Nix reads this file first when you run a
# command such as `sudo nixos-rebuild switch --flake .#nixos`.
#
# A flake has two parts.
#   inputs   Other projects this one depends on, such as nixpkgs and Home Manager.
#            Their exact versions are recorded in flake.lock.
#   outputs  What this flake produces, such as the system configurations.
#
# This file only declares the inputs and hands the outputs to modules/machines.nix
# and modules/checks.nix, which do the real work.
{
  # A one-line description, shown by `nix flake metadata`.
  description = "Chris' NixOS configuration";

  inputs = {
    # The stable package set for NixOS 26.05. Most packages come from here.
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

    # The rolling package set. Used for individual packages that are newer here
    # than in the stable set. See users/chrismg/default.nix for an example.
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    llm-agents = {
      # Packages for AI coding agents (Codex, OpenCode, Claude Code, and Antigravity CLI), from Numtide.
      url = "github:numtide/llm-agents.nix";
      # Its nixpkgs is not shared. With its own nixpkgs, its packages match the
      # ones in Numtide's binary cache, so they download instead of building.
      # flake-parts and systems only arrange its outputs and change no package,
      # so it shares this flake's copies of them.
      inputs.flake-parts.follows = "flake-parts";
      inputs.systems.follows = "systems";
    };

    t3code-flake = {
      # Packages T3 Code's official release binaries, including the nightly
      # channel that llm-agents does not carry. users/chrismg/t3code.nix uses
      # its nightly package.
      url = "github:omarcresp/t3code-flake";
      # Reuse this flake's nixpkgs so T3 Code shares the same libraries as
      # Brave and the rest of the desktop, avoiding library version mismatches
      # when T3 Code opens links in the browser.
      inputs.nixpkgs.follows = "nixpkgs";
    };

    tstack = {
      # Theo Browne's agent skills, such as council, sol-loop, and modernize.
      # users/chrismg/skills.nix picks the skills to install and the agents'
      # skills folders to link them into.
      url = "github:t3dotgg/tstack";
      # The repository is plain files, not a flake. `flake = false` makes Nix
      # download it as a folder and skip looking for a flake.nix.
      flake = false;
    };

    home-manager = {
      # Home Manager manages one user's packages and dotfiles, separately from the system.
      url = "github:nix-community/home-manager/release-26.05";
      # Reuse this flake's nixpkgs instead of a second copy. The system then has one
      # nixpkgs, which means less to download and build.
      inputs.nixpkgs.follows = "nixpkgs";
    };

    stylix = {
      # Stylix applies one color scheme and one set of fonts to many programs at
      # once, such as kitty, GTK and Qt apps, and the notification center.
      url = "github:nix-community/stylix/release-26.05";
      # Same as Home Manager above: share one nixpkgs.
      inputs.nixpkgs.follows = "nixpkgs";
      # Share this flake's flake-parts and systems too, instead of more copies.
      inputs.flake-parts.follows = "flake-parts";
      inputs.systems.follows = "systems";
    };

    darwin = {
      # nix-darwin is the macOS version of NixOS. No macOS machine is defined yet,
      # but the module code is ready for one.
      url = "github:nix-darwin/nix-darwin/nix-darwin-26.05";
      # Same as Home Manager above: share one nixpkgs.
      inputs.nixpkgs.follows = "nixpkgs";
    };

    vicinae-extensions = {
      # The community extensions for the Vicinae launcher. The repository is a
      # flake with one package per extension. users/chrismg/vicinae.nix picks
      # the extensions to install.
      url = "github:vicinaehq/extensions";
      # Builds the extensions with nixpkgs-unstable, the same set the Vicinae
      # launcher itself comes from, instead of a separate copy of nixpkgs.
      inputs.nixpkgs.follows = "nixpkgs-unstable";
      # Same as Stylix above: share one systems list.
      inputs.systems.follows = "systems";
    };

    # flake-parts splits a flake's outputs into modules. See `imports` below.
    flake-parts.url = "github:hercules-ci/flake-parts";

    # The standard list of CPU and OS types, such as x86_64-linux. This flake
    # does not use it itself. It is here so llm-agents, Stylix, and the Vicinae
    # extensions share one copy instead of each locking its own.
    systems.url = "github:nix-systems/default";
  };

  # `outputs` is a function. Nix calls it with every input and uses the result as
  # the flake's outputs.
  #
  # `inputs@{ flake-parts, ... }` does two things. `inputs@` keeps the whole set
  # under the name `inputs`. `{ flake-parts, ... }` pulls out the `flake-parts`
  # input by name. The `...` means the other inputs are ignored here.
  outputs =
    inputs@{ flake-parts, ... }:
    # `mkFlake` turns the module list below into the flake's outputs.
    # `inherit inputs` is shorthand for `inputs = inputs;`. It passes every input
    # to the modules.
    flake-parts.lib.mkFlake { inherit inputs; } {
      # The CPU and OS types this flake knows about. The machine configurations pick
      # their own platform, so nothing in this repository uses this list yet.
      systems = [
        "x86_64-linux"
        "aarch64-darwin"
      ];

      # Modules to load. machines.nix finds every machine from the folder layout
      # and sets the nixosConfigurations and darwinConfigurations outputs.
      # checks.nix sets the checks that `nix flake check` runs.
      # formatter.nix sets the formatter that `nix fmt` runs.
      imports = [
        ./modules/machines.nix
        ./modules/checks.nix
        ./modules/formatter.nix
      ];
    };
}
