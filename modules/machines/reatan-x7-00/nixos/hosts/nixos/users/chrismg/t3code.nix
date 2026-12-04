# T3 Code Nightly for the user `chrismg` on the host `nixos`, set up to run
# Antigravity through the Nix-built Antigravity CLI. Loaded by machines.nix as
# a Home Manager module.
#
# T3 Code is a desktop app for running and watching coding agents. The
# llm-agents flake packages only the stable release, so the nightly build comes
# from the t3code-flake input instead. That flake extracts the official nightly
# AppImage and patches it for NixOS.
#
# T3 Code talks to Antigravity over ACP, the Agent Client Protocol, by starting
# `agy acp`. On its own, T3 Code offers to download Google's generic Linux
# build of that runtime, and otherwise looks only for a file named
# `agy_acp_server.par`, never `agy`. The download does not run on NixOS, so
# this file puts the Nix-built agents, including `agy`, on T3 Code's PATH and
# sets T3 Code's "Binary path" setting for Antigravity to `agy`.
#
# `{ inputs, lib, pkgs, ... }:` makes this file a function. `inputs` is the
# flake's inputs, `lib` is the nixpkgs helper library, and `pkgs` is the
# package set. The `...` ignores the other arguments.
{
  inputs,
  lib,
  pkgs,
  ...
}:

# `let ... in` defines local names. The names exist only between `let` and `in`.
let
  # The platform of this machine, such as "x86_64-linux".
  system = pkgs.stdenv.hostPlatform.system;

  # Packages from the llm-agents flake, built for this platform.
  # `${...}` puts a value into a name or string, here the platform name.
  agents = inputs.llm-agents.packages.${system};

  # Coding agent CLIs to place on T3 Code's PATH so the desktop app and its
  # server always find the Nix-built binaries.
  providerPackages = [
    agents.codex
    agents.opencode
    agents.claude-code
    agents.antigravity-cli
  ];

  # The nightly desktop app and CLI from t3code-flake.
  t3codeNightly = inputs.t3code-flake.packages.${system}.t3-code-nightly;

  # Wraps the nightly `t3code` desktop launcher and `t3` server CLI so they
  # start with the coding agents on PATH and telemetry turned off by default.
  # `symlinkJoin` copies the package's files as symlinks into a new package so
  # only the two small wrapper binaries are built.
  t3code = pkgs.symlinkJoin {
    name = "t3-code-nightly-${t3codeNightly.version}";
    paths = [ t3codeNightly ];
    nativeBuildInputs = [ pkgs.makeBinaryWrapper ];
    postBuild = ''
      rm "$out/bin/t3code" "$out/bin/t3"

      # `T3CODE_DESKTOP_LAUNCHER_PATH` tells T3 Code which binary to write into
      # its `t3code://` link handler on Linux instead of bare Electron.
      makeWrapper "${t3codeNightly}/bin/t3code" "$out/bin/t3code" \
        --prefix PATH : ${lib.escapeShellArg (lib.makeBinPath providerPackages)} \
        --set-default T3CODE_TELEMETRY_ENABLED false \
        --set-default T3CODE_DESKTOP_LAUNCHER_PATH "$out/bin/t3code"

      makeWrapper "${t3codeNightly}/bin/t3" "$out/bin/t3" \
        --prefix PATH : ${lib.escapeShellArg (lib.makeBinPath providerPackages)} \
        --set-default T3CODE_TELEMETRY_ENABLED false
    '';
  };

  # The setting below, as a jq program. It makes the "antigravity" provider
  # entry if it is missing, with the driver T3 Code needs, and sets its binary
  # path to `agy`, which T3 Code looks up on its PATH. A missing entry starts
  # turned off, as Antigravity does by default, so this does not turn it on.
  settingsFilter = ''
    .providerInstances.antigravity.driver //= "antigravity"
    | .providerInstances.antigravity.config.binaryPath = "agy"
  '';
in

{
  # The T3 Code Nightly desktop app and `t3` CLI. The app opens in its own
  # window and shows up in the app launcher as "T3 Code (Nightly)".
  home.packages = [ t3code ];

  # T3 Code writes its own settings to ~/.t3/userdata/settings.json, for example
  # when a setting is changed in its settings page, so Home Manager cannot own
  # the file. Instead, this script runs on every rebuild and changes only the
  # Antigravity binary path. Every other setting in the file is kept. T3 Code
  # watches the file and reads the change without a restart.
  #
  # `lib.hm.dag.entryAfter [ "writeBoundary" ]` runs the script after Home
  # Manager has written its own files. `run` skips the command in a dry run.
  # `warnEcho` prints a warning without stopping the rebuild.
  home.activation.t3codeAntigravity = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    settings="$HOME/.t3/userdata/settings.json"
    run mkdir -p "$(dirname "$settings")"

    # Before T3 Code first starts, the file does not exist yet. Start from an
    # empty JSON object then.
    if [ -s "$settings" ]; then
      current="$(cat "$settings")"
    else
      current='{}'
    fi

    # Write to a temporary file in the same folder, then move it over the old
    # file in one step, so T3 Code never reads a half-written file.
    tmp="$(mktemp "$settings.XXXXXX")"
    if printf '%s' "$current" | ${lib.getExe pkgs.jq} ${lib.escapeShellArg settingsFilter} > "$tmp"; then
      run chmod 644 "$tmp"
      run mv "$tmp" "$settings"
    else
      warnEcho "Could not read $settings, so the T3 Code Antigravity path was not set."
    fi
    # Removes the temporary file after a failure or a dry run. After a move it
    # is already gone.
    rm -f "$tmp"
  '';
}
