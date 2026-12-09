# The Zed code editor for the user `chrismg` on the host `nixos`. Loaded by
# machines.nix as a Home Manager module.
#
# `{ inputs, pkgs, unstable, ... }:` makes this file a function. `inputs` is the
# flake's inputs. `pkgs` is the package set. `unstable` is the nixpkgs-unstable
# package set. machines.nix passes `inputs` and `unstable` in. The `...` ignores
# the other arguments.
{
  inputs,
  pkgs,
  unstable,
  ...
}:

# `let ... in` defines local names. The names exist only between `let` and `in`.
let
  # The Claude Code adapter for Zed's agent panel, from the llm-agents flake,
  # built for this machine's platform. `${...}` puts the platform name, such as
  # "x86_64-linux", into the attribute path. Its launcher already points at the
  # Nix-built `claude` program from the same flake, so it needs nothing else.
  claude-agent-acp = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.claude-agent-acp;
in

{
  programs.zed-editor = {
    # Installs Zed and manages its settings, extensions, and themes.
    enable = true;

    # Zed from nixpkgs-unstable. Zed releases every week, so the stable set
    # falls behind quickly.
    package = unstable.zed-editor;

    # Extensions Zed installs the next time it starts, by their id in
    # github.com/zed-industries/extensions. Home Manager writes them into
    # settings.json as `auto_install_extensions`. Zed downloads them itself, so
    # they are not pinned by flake.lock. Removing a name here does not uninstall
    # the extension. Uninstall it in Zed's extensions page too.
    extensions = [
      # Language support. "nix" uses nixd from nix-tools.nix. The
      # `languages.Nix` setting below turns off its second server, nil.
      "nix"
      "html"

      # Languages in this repository. "kdl" highlights the niri config.kdl.
      # "qml" is for the Quickshell bar and login screen, and starts qmlls from
      # extraPackages below. "glsl" is for quickshell/glow.frag, and starts
      # glsl_analyzer. "ini" covers .ini and .conf files and systemd units, such
      # as .service and .timer files.
      "kdl"
      "qml"
      "glsl"
      "ini"

      # Languages in Rust, container, and Kubernetes projects. "toml" starts
      # taplo. "crates-lsp" shows newer crate versions in Cargo.toml.
      # "dockerfile" and "docker-compose" both start docker-language-server,
      # and "dockerfile" also starts docker-langserver. "helm" starts helm_ls,
      # which uses yaml-language-server for the YAML inside Helm templates.
      # "postgres-language-server" adds Postgres completion and linting on top
      # of the plain SQL highlighting of "sql". "just" starts just-lsp.
      # "terraform" starts terraform-ls.
      "toml"
      "crates-lsp"
      "dockerfile"
      "docker-compose"
      "helm"
      "sql"
      "postgres-language-server"
      "make"
      "just"
      "terraform"

      # Highlighting for other common files. "git-firefly" covers commit
      # messages, .gitignore, and rebase lists. "env" covers .env files. "log"
      # covers log files. "csv" colors each column. "mermaid" highlights
      # Mermaid diagrams. "basher" starts bash-language-server for shell
      # scripts.
      "git-firefly"
      "env"
      "log"
      "csv"
      "mermaid"
      "basher"

      # Color themes. "rich-vesper" has Rich Vesper, the dark theme set below.
      "rich-vesper"
    ];

    # Programs added to the PATH of Zed only, not of the shell. Each language
    # server extension above first looks for its server on this PATH. If it
    # finds none, it downloads a generic Linux build, which does not run on
    # NixOS, so each server comes from nixpkgs here instead.
    extraPackages = [
      # qmlls, from the same nixpkgs-unstable Qt that the Quickshell bar uses,
      # so it understands the same QML version.
      unstable.qt6.qtdeclarative
      pkgs.glsl_analyzer
      pkgs.taplo
      pkgs.crates-lsp
      # docker-langserver, for Dockerfiles.
      pkgs.dockerfile-language-server
      # docker-language-server, for Dockerfiles and Docker Compose files.
      pkgs.docker-language-server
      pkgs.helm-ls
      # Also used by Zed's built-in YAML support.
      pkgs.yaml-language-server
      pkgs.postgres-language-server
      pkgs.just-lsp
      pkgs.terraform-ls
      pkgs.bash-language-server
      # Not for an extension. Zed itself starts it in package.json files, to
      # show the newest version of each npm package.
      pkgs.package-version-server
    ];

    # Zed may still write to settings.json, for example when a setting is
    # changed in its settings page. On every rebuild, Home Manager merges the
    # settings below into the file. A key set below replaces the value in the
    # file, and keys only in the file are kept.
    mutableUserSettings = true;

    # Written into ~/.config/zed/settings.json. The names match Zed's own
    # settings. See https://zed.dev/docs/configuring-zed.
    userSettings = {
      # Text size, in pixels, for menus and panels, and for the code itself.
      ui_font_size = 16;
      buffer_font_size = 15;

      # The color theme. `mode = "dark"` always uses the dark theme, instead of
      # following the system's light or dark preference.
      theme = {
        mode = "dark";
        light = "One Light";
        dark = "Rich Vesper";
      };

      # Overrides for the Rich Vesper theme. Rich Vesper uses #101010 (dark
      # gray) for its main surfaces and backgrounds, #101010fb (the same color
      # at 98% opacity) for the scrollbar track, #1A1A1A for elevated surfaces
      # such as popups and menus, #161616 for the active tab, #202020 for
      # borders and separators, and #FFC799 for focused panel borders. Every
      # key below sets those surfaces, popups, tabs, panel borders, pane
      # separators, and the unfocused title bar to pure black (#000000) to
      # match the rest of the desktop, keeping the `fb` alpha channel on the
      # scrollbar track and keeping the brighter text color on the active tab.
      # Key names with dots are quoted so Nix writes one flat JSON key such as
      # `"editor.background"` instead of nested objects.
      theme_overrides."Rich Vesper" = {
        border = "#000000";
        "border.variant" = "#000000";
        "border.disabled" = "#000000";
        "elevated_surface.background" = "#000000";
        "surface.background" = "#000000";
        background = "#000000";
        "element.background" = "#000000";
        "element.disabled" = "#000000";
        "status_bar.background" = "#000000";
        "title_bar.background" = "#000000";
        "title_bar.inactive_background" = "#000000";
        "toolbar.background" = "#000000";
        "tab_bar.background" = "#000000";
        "tab.active_background" = "#000000";
        "tab.inactive_background" = "#000000";
        "panel.background" = "#000000";
        "panel.focused_border" = "#000000";
        "pane.focused_border" = "#000000";
        "pane_group.border" = "#000000";
        "scrollbar.track.background" = "#000000fb";
        "scrollbar.track.border" = "#000000";
        "editor.background" = "#000000";
        "editor.gutter.background" = "#000000";
        "editor.subheader.background" = "#000000";
        "editor.highlighted_line.background" = "#000000";
        "terminal.background" = "#000000";
        "terminal.ansi.black" = "#000000";
      };

      # Zed's own file icons, for both light and dark mode.
      icon_theme = {
        mode = "light";
        light = "Zed (Default)";
        dark = "Zed (Default)";
      };

      # The Nix extension starts two language servers by default, nil and nixd.
      # Only nixd is installed, by nix-tools.nix, and the extension does not
      # download nil, so Zed would show "nil must be installed manually". The
      # list runs nixd, and "!nil" turns nil off.
      languages.Nix.language_servers = [
        "nixd"
        "!nil"
      ];

      # What Zed may send to Zed Industries. Everything is off.
      telemetry = {
        # Crash reports and other debug information.
        diagnostics = false;
        # Anonymous usage data, such as which languages are open.
        metrics = false;
        # Requests to Anthropic models that cannot run under Zero Data
        # Retention, through Zed's own hosted models. False is Zed's default.
        # It is set here so a click in the agent panel cannot turn it on for
        # good, because each rebuild sets it back.
        anthropic_retention = false;
      };

      # Edit Predictions, the AI suggestions shown in gray as you type.
      edit_predictions = {
        # "none" turns them off. No prediction service runs and no code is sent.
        provider = "none";
        # Hide the Edit Predictions button in the status bar, because it has
        # nothing to control.
        button = false;
        # Never let Zed collect files from open-source projects as training
        # data. "no" also overrides the toggle in the status bar. This still
        # applies if a provider is picked in Zed's settings page before the
        # next rebuild sets it back to "none".
        allow_data_collection = "no";
      };

      # Hide the "Sign in" button in the title bar. Nothing here uses a Zed
      # account. Claude Code in the agent panel signs in on its own.
      title_bar.show_sign_in = false;

      # Color each tab's file name by its git status, such as changed or new.
      tabs.git_status = true;

      # Show changed lines in the left margin only for files git tracks.
      git.git_gutter = "tracked_files";

      # The git panel.
      git_panel = {
        # Split the list into staged and unstaged changes.
        group_by = "staging";
        # Show the changes inside new files instead of hiding them.
        collapse_untracked_diff = false;
        # The branch name for a new repository that has no branch yet.
        fallback_branch_name = "main";
        # Show a file's status as an icon, not as a colored name.
        status_style = "icon";
        # Show files in their folders instead of as one flat list.
        tree_view = true;
      };

      # Settings for taplo, the TOML language server that the "toml" extension
      # starts. Setting any value here also fixes an error. Without settings,
      # Zed sends taplo an empty value, and taplo logs "invalid configuration"
      # every time the settings change. taplo reads its settings from the
      # `evenBetterToml` key, the name of the VS Code extension it came from.
      lsp.taplo.settings.evenBetterToml.schema = {
        # Do not download the SchemaStore catalog, the list that tells taplo
        # which schema checks which file. The catalog now names itself with a
        # newer address that taplo 0.10 rejects, so it logs "failed to fetch
        # catalog" and loads no schemas at all.
        catalogs = [ ];

        # The schemas for Rust's TOML files, which the catalog used to supply.
        # Each key is a regular expression matched against the file's address,
        # such as file:///home/chrismg/project/Cargo.toml. In a Nix string,
        # "\\." is a backslash and a dot, which matches only a real dot. The
        # schemas give completion, hover text, and errors for unknown keys.
        associations = {
          ".*/Cargo\\.toml$" = "https://www.schemastore.org/cargo.json";
          ".*/\\.cargo/config(\\.toml)?$" = "https://www.schemastore.org/cargo-config.json";
          ".*/rust-toolchain\\.toml$" = "https://www.schemastore.org/rust-toolchain.json";
          ".*/\\.?rustfmt\\.toml$" = "https://www.schemastore.org/rustfmt.json";
        };
      };

      # By default Zed keeps the agent panel's messages to a maximum width and
      # centers them when the panel is wider. False lets them fill the whole
      # width of the panel, so a wide panel shows more of each line.
      agent.limit_content_width = false;

      # Coding agents that Zed's agent panel can start. "claude-acp" is the name
      # Zed gives Claude Code. With "registry", Zed downloads a generic Linux
      # build of the adapter, which NixOS cannot run (exit status 127). "custom"
      # runs the Nix-built adapter from the path below instead. Keeping the same
      # name replaces the downloaded one in Zed's agent list.
      agent_servers.claude-acp = {
        type = "custom";
        command = "${claude-agent-acp}/bin/claude-agent-acp";
      };
    };
  };

  # Stylix themes Zed automatically once Home Manager manages it, which would
  # replace the theme and fonts above. Zed keeps its own look for now.
  stylix.targets.zed.enable = false;
}
