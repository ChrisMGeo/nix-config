# The niri settings file, ~/.config/niri/config.kdl, for the user `chrismg` on the
# host `nixos`. Loaded by machines.nix as a Home Manager module.
#
# niri reads a file in the KDL format. This file describes the settings as a Nix
# set, and Home Manager's `toKDL` turns the set into KDL text. niri reloads the
# file by itself when it changes. Run `niri validate` to check the result.
#
# This file replaces niri's built-in default settings completely, so every key
# binding you want must be listed under `binds`.
#
# `{ config, lib, osConfig, pkgs, ... }:` makes this file a function. `config` is
# this user's final Home Manager settings. `lib` is the nixpkgs helper library.
# `osConfig` is the whole system's final settings, which Home Manager passes in.
# `pkgs` is the package set.
{
  config,
  lib,
  osConfig,
  pkgs,
  ...
}:

# `let ... in` defines local names. The names exist only between `let` and `in`.
let
  # Full paths to the programs that the key bindings start. `getExe` returns the
  # path of a package's main program.
  vicinae = lib.getExe config.programs.vicinae.package;
  kitty = lib.getExe config.programs.kitty.package;
  # `getExe'` returns the path of a named program inside a package, for packages
  # that hold more than one program.
  swaync-client = lib.getExe' config.services.swaync.package "swaync-client";
  loginctl = "${osConfig.systemd.package}/bin/loginctl";
  # Sends commands to the running Quickshell bar. See quickshell.nix.
  quickshell = lib.getExe' config.programs.quickshell.package "quickshell";
  # The start of every command sent to the bar. `-c` names the bar's config,
  # the same name quickshell.nix sets as `activeConfig`. A key binding adds
  # the target and the function to call with `++`, which joins two lists:
  # `quickshellCall ++ [ "bar" "toggle" ]`.
  quickshellCall = [
    quickshell
    "ipc"
    "-c"
    config.programs.quickshell.activeConfig
    "call"
  ];

  # Changes the volume of the default speaker or microphone. Part of WirePlumber,
  # which PipeWire uses. See audio.nix.
  wpctl = "${osConfig.services.pipewire.wireplumber.package}/bin/wpctl";
  # Sends play, pause, next, and previous to the media player that is playing.
  playerctl = lib.getExe pkgs.playerctl;
  # Changes a laptop screen's brightness.
  brightnessctl = lib.getExe pkgs.brightnessctl;

  # A key binding that also works while the screen is locked, such as volume.
  # `_props` becomes a KDL property: `allow-when-locked=true`.
  whenLocked = command: {
    _props.allow-when-locked = true;
    spawn = command;
  };

  # Mod+1 to Mod+9 jump to that workspace on the focused monitor. Mod+Shift+1
  # to Mod+Shift+9 move the focused column there. `genList` makes the list 1 to
  # 9, `concatMap` turns each number into two bindings, and `listToAttrs` turns
  # the list of { name; value; } pairs into one set.
  workspaceBinds = lib.listToAttrs (
    lib.concatMap (n: [
      {
        name = "Mod+${toString n}";
        value."focus-workspace" = n;
      }
      {
        name = "Mod+Shift+${toString n}";
        value."move-column-to-workspace" = n;
      }
    ]) (lib.genList (i: i + 1) 9)
  );

  # Brightness keys, only on laptops. A desktop monitor has no backlight that
  # brightnessctl can reach. `optionalAttrs cond set` returns `set` when `cond`
  # is true and an empty set otherwise.
  laptopBinds = lib.optionalAttrs (osConfig.machine.formFactor == "laptop") {
    "XF86MonBrightnessUp" = whenLocked [
      brightnessctl
      "set"
      "5%+"
    ];
    "XF86MonBrightnessDown" = whenLocked [
      brightnessctl
      "set"
      "5%-"
    ];
  };

  # The color of the glow around the focused window and around each workspace
  # in the overview. It is the Stylix base07 color, the brightest text color,
  # with look.glowAlpha added as its alpha in two hex digits. `toHexString`
  # writes the number in hex, and `fixedWidthString` pads it to two digits
  # with a leading zero.
  glowColor = "#${config.lib.stylix.colors.base07}${
    lib.fixedWidthString 2 "0" (lib.toHexString config.look.glowAlpha)
  }";

  niriConfig = {
    # Sets the Gigabyte MO32U24 monitor to 240 Hz and enables variable refresh
    # rate on demand. It advertises 60 Hz as its preferred mode, so niri picks
    # 60 Hz without this block. Matching by the monitor's make, model, and
    # serial (from `niri msg outputs`) leaves any other monitor untouched and
    # still works if the cable moves to another port. `on-demand=true` keeps
    # variable refresh rate off on the desktop (avoiding OLED flicker) and only
    # turns it on when a window matches a `variable-refresh-rate true` rule.
    # `_args` puts values right after the KDL node name, before `{ ... }`.
    # The greeter sets the same mode in greeter/niri.kdl so logging in does not
    # trigger a mode switch.
    output = {
      _args = [ "GIGA-BYTE TECHNOLOGY CO., LTD. MO32U24 0x01010101" ];
      mode = "3840x2160@239.998";
      "variable-refresh-rate"._props."on-demand" = true;
    };

    # Use the same keyboard layout as the rest of the system, set in keyboard.nix.
    input.keyboard.xkb.layout = osConfig.services.xserver.xkb.layout;

    # Asks apps not to draw their own window frame: shadows, rounded corners, and
    # resize borders, so windows have square corners. GTK apps keep their header
    # bar, because it holds their buttons. Apps that ignore the request look as
    # before.
    "prefer-no-csd" = { };

    # The mouse pointer niri draws, the same one Stylix sets for apps. See
    # theme.nix. niri also passes it on to apps it starts.
    cursor = {
      "xcursor-theme" = config.stylix.cursor.name;
      "xcursor-size" = config.stylix.cursor.size;
    };

    # Window rules. KDL repeats a node to give several rules, but a Nix set
    # cannot hold the same name twice, so `toKDL` writes each set in the
    # `_children` list as its own node.
    _children = [
      # Blurs what shows through kitty's see-through background, for a frosted
      # glass look. kitty.nix makes the background see-through. `match` picks
      # windows by app ID, a regular expression. `_props` becomes a KDL
      # property: `app-id="^kitty$"`.
      # Blur turns on niri's xray mode by default, which shows the blurred
      # wallpaper and skips any window or desktop widget in between. `xray
      # false` blurs what is really behind kitty instead, like the bar, the
      # launcher, and the notification panel below, so every see-through
      # surface looks the same. niri drops this kind of blur while a window
      # opens, closes, or is dragged, so kitty is briefly unblurred then.
      {
        "window-rule" = {
          match._props."app-id" = "^kitty$";
          "background-effect" = {
            blur = true;
            xray = false;
          };
        };
      }
      # The Quickshell activity monitor, clock, and now-playing windows are
      # normal windows. They float instead of taking a column, and their
      # see-through backgrounds are blurred like kitty's, without xray, so they
      # show the windows they float over. Quickshell gives all its windows the
      # app ID "org.quickshell", so the title picks these three. `[.]` matches a
      # literal dot, which needs no backslash escape in KDL. `|` in the
      # parentheses matches any one of the titles. See
      # quickshell/ActivityMonitor.qml, ClockCard.qml, and MediaCard.qml.
      {
        "window-rule" = {
          match._props = {
            "app-id" = "^org[.]quickshell$";
            title = "^(Activity monitor|Clock|Now playing)$";
          };
          "open-floating" = true;
          "background-effect" = {
            blur = true;
            xray = false;
          };
        };
      }
      # The Quickshell bar and its panels ask for blur themselves, only behind
      # their see-through black backgrounds. See quickshell/TopBar.qml. niri
      # normally blurs only the wallpaper there, even when a window is in
      # between. `xray false` blurs the windows below too, so the bar looks
      # like glass over whatever it covers. "quickshell" is the name Quickshell
      # gives its windows, shown by `niri msg layers`.
      {
        "layer-rule" = {
          match._props.namespace = "^quickshell$";
          "background-effect".xray = false;
        };
      }
      # The Vicinae launcher is see-through at stylix.opacity.popups, set in
      # theme.nix. This blurs what shows through it, like the bar. Unlike
      # Quickshell, Vicinae does not ask for blur itself, so the rule turns it
      # on.
      {
        "layer-rule" = {
          match._props.namespace = "^vicinae$";
          "background-effect" = {
            blur = true;
            xray = false;
          };
        };
      }
      # The swaync side panel, opened with Mod+N, is see-through too. See
      # notifications.nix. Its window is exactly the panel, so the blur fits
      # it. The popups are not blurred.
      # One window holds all of them plus the space between them, and swaync
      # cannot tell niri to blur only behind the cards, so niri would blur a
      # square block around them.
      {
        "layer-rule" = {
          match._props.namespace = "^swaync-control-center$";
          "background-effect" = {
            blur = true;
            xray = false;
          };
        };
      }
    ];

    # How niri blurs, for every window that a rule above blurs. More passes and
    # a larger offset give a softer, wider blur. Noise adds a faint grain, which
    # makes the blur look like frosted glass instead of smeared paint.
    blur = {
      passes = 3;
      offset = 3.0;
      noise = 3.0e-2;
    };

    layout = {
      # Space between windows, and between windows and the screen edge, in pixels.
      # It is look.windowGap from look.nix. The Quickshell bar floats over
      # windows and reserves no space, so the top edge gets the same gap as the
      # others.
      gaps = config.look.windowGap;
      # No outline around windows. niri has two kinds, the border around
      # every window and the focus ring around the focused one, and both are
      # off. `off` is a KDL flag with no value, which `{ }` writes.
      border.off = { };
      "focus-ring".off = { };
      # A soft light glow around the focused window, so it stands out without
      # an outline. A dark shadow would not show on the black wallpaper and
      # windows. The glow is `glowColor`, defined at the top of this file.
      # Other windows get a fully clear shadow, so they have none. niri draws
      # the shadow only outside the window, so it does not show through a
      # see-through window such as kitty. The sizes come from look.nix, which
      # the Quickshell panels' glow reads too.
      shadow = {
        on = { };
        # How far the glow fades out, in pixels.
        softness = config.look.glowSoftness;
        # The glow starts fading a little outside the window's edge. At 0 the
        # glow is fainter at the corners and looks rounded. See look.nix.
        spread = config.look.glowSpread;
        # Centered on the window, instead of niri's default drop downward.
        offset._props = {
          x = 0;
          y = 0;
        };
        color = glowColor;
        "inactive-color" = "#00000000";
      };
    };

    # The overview, opened with Mod+O, which shows every workspace zoomed out.
    overview = {
      # The color around and between the workspaces. niri's default is a dark
      # grey. This is the Stylix base00 color, the black background.
      "backdrop-color" = "#${config.lib.stylix.colors.base00}";
      # The glow around each workspace, the same as the glow around the focused
      # window in `layout`, so the overview matches the windows and the Quickshell
      # panels. It replaces niri's default dark drop shadow, which would not
      # show on the black backdrop. niri has no inactive color here, so every
      # workspace gets the glow.
      "workspace-shadow" = {
        softness = config.look.glowSoftness;
        spread = config.look.glowSpread;
        offset._props = {
          x = 0;
          y = 0;
        };
        color = glowColor;
      };
    };

    # niri shows a list of important key bindings when it starts, unless this is
    # set. Mod+Shift+Slash still shows it.
    "hotkey-overlay"."skip-at-startup" = { };

    # Key bindings. Mod is the Super (Windows) key. `{ }` means the action takes
    # no arguments. A list means a program and its arguments. `//` merges two
    # sets, so the generated workspace and laptop bindings join the ones below.
    binds =
      workspaceBinds
      // laptopBinds
      // {
        # Programs.
        "Mod+Return".spawn = [ kitty ];
        # Opens or closes the Vicinae launcher. See vicinae.nix.
        "Mod+Space".spawn = [
          vicinae
          "toggle"
        ];
        # Opens or closes the notification panel. See notifications.nix.
        "Mod+N".spawn = [
          swaync-client
          "-t"
          "-sw"
        ];
        # Keeps the Quickshell bar shown, or lets it hide again. It also shows in
        # the overview, when the mouse touches the top edge, and for a moment
        # after a workspace change. See quickshell/shell.qml.
        #
        # It runs when Mod is pressed and let go with no other key in between, so
        # shortcuts such as Mod+Return do not toggle the bar. `release` runs the
        # action when the key is let go instead of when it is pressed. This needs
        # the niri build from main pinned in desktop.nix. niri 26.04 rejects it.
        Mod.release.spawn = quickshellCall ++ [
          "bar"
          "toggle"
        ];
        # Opens or closes the activity monitor, like the same keys on Windows.
        # Clicking a usage gauge in the bar opens it too.
        "Ctrl+Shift+Escape".spawn = quickshellCall ++ [
          "shell"
          "toggleActivity"
        ];
        # Opens or closes the Quickshell clock window. It opens by itself when
        # the bar starts. T stands for time.
        "Mod+T".spawn = quickshellCall ++ [
          "shell"
          "toggleClock"
        ];

        # Windows.
        "Mod+Q"."close-window" = { };
        "Mod+F"."maximize-column" = { };
        "Mod+Shift+F"."fullscreen-window" = { };
        "Mod+V"."toggle-window-floating" = { };
        # Centers the focused column on the screen.
        "Mod+C"."center-column" = { };

        # Move the focus. H and L move between columns. J and K move between the
        # windows stacked in one column.
        "Mod+H"."focus-column-left" = { };
        "Mod+L"."focus-column-right" = { };
        "Mod+J"."focus-window-down" = { };
        "Mod+K"."focus-window-up" = { };

        # Move the focused column or window. Same keys, plus Shift.
        "Mod+Shift+H"."move-column-left" = { };
        "Mod+Shift+L"."move-column-right" = { };
        "Mod+Shift+J"."move-window-down" = { };
        "Mod+Shift+K"."move-window-up" = { };

        # Put windows in one column, or take them out. Comma pulls the window from
        # the column to the right into the focused column. Period pushes the bottom
        # window out into its own column. The brackets do either, toward the left or
        # the right.
        "Mod+Comma"."consume-window-into-column" = { };
        "Mod+Period"."expel-window-from-column" = { };
        "Mod+BracketLeft"."consume-or-expel-window-left" = { };
        "Mod+BracketRight"."consume-or-expel-window-right" = { };

        # Column width. R cycles through preset widths. Minus and Equal shrink and grow.
        "Mod+R"."switch-preset-column-width" = { };
        "Mod+Minus"."set-column-width" = "-10%";
        "Mod+Equal"."set-column-width" = "+10%";

        # Workspaces are stacked vertically. U and I move between them.
        "Mod+U"."focus-workspace-down" = { };
        "Mod+I"."focus-workspace-up" = { };
        "Mod+Shift+U"."move-column-to-workspace-down" = { };
        "Mod+Shift+I"."move-column-to-workspace-up" = { };

        # Volume and media keys. They work on the lock screen too. 5% steps, with
        # the volume capped at 100%.
        "XF86AudioRaiseVolume" = whenLocked [
          wpctl
          "set-volume"
          "@DEFAULT_AUDIO_SINK@"
          "5%+"
          "-l"
          "1.0"
        ];
        "XF86AudioLowerVolume" = whenLocked [
          wpctl
          "set-volume"
          "@DEFAULT_AUDIO_SINK@"
          "5%-"
        ];
        "XF86AudioMute" = whenLocked [
          wpctl
          "set-mute"
          "@DEFAULT_AUDIO_SINK@"
          "toggle"
        ];
        "XF86AudioMicMute" = whenLocked [
          wpctl
          "set-mute"
          "@DEFAULT_AUDIO_SOURCE@"
          "toggle"
        ];
        "XF86AudioPlay" = whenLocked [
          playerctl
          "play-pause"
        ];
        "XF86AudioPause" = whenLocked [
          playerctl
          "play-pause"
        ];
        "XF86AudioNext" = whenLocked [
          playerctl
          "next"
        ];
        "XF86AudioPrev" = whenLocked [
          playerctl
          "previous"
        ];

        # Shows every workspace zoomed out.
        "Mod+O"."toggle-overview" = { };

        # Screenshots. Print picks an area, Ctrl+Print takes the screen, and
        # Alt+Print takes the focused window. niri copies the result to the
        # clipboard and saves it in ~/Pictures/Screenshots.
        "Print".screenshot = { };
        "Ctrl+Print"."screenshot-screen" = { };
        "Alt+Print"."screenshot-window" = { };

        # Shows a list of the key bindings.
        "Mod+Shift+Slash"."show-hotkey-overlay" = { };

        # Locks the screen. See lock.nix.
        "Mod+Alt+L".spawn = [
          loginctl
          "lock-session"
        ];

        # Leaves niri and returns to the login screen. niri asks first.
        "Mod+Shift+E".quit = { };
      };
  };
in
{
  # `xdg.configFile."<path>"` writes a file under ~/.config. `toKDL` converts the
  # Nix set above to KDL text.
  xdg.configFile."niri/config.kdl".text = lib.hm.generators.toKDL { } niriConfig;
}
