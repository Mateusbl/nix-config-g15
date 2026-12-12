# Umbriel, the compositor: keys, keyboard and touchpad, the laptop screen, window rules.
# The program and the "Umbriel" login session come from the system module
# (modules/nixos/desktop.nix); this writes ~/.config/umbriel/config.toml.
#
# Umbriel has no build-time check of this file: it reports mistakes when it starts, and
# `umbriel config validate` checks it by hand. CI runs that check (.github/workflows/ci.yml).
# Every option: https://docs.noctalia.dev/umbriel/ (or the docs/user folder of its source).
{
  config,
  inputs,
  lib,
  ...
}:

let
  # Noctalia's panels and actions (home/noctalia.nix), reached through its command line.
  noctalia = cmd: "spawn noctalia msg ${cmd}";

  # Keys that make sense on the lock screen too (volume, brightness, media).
  whenLocked = action: {
    inherit action;
    allow_when_locked = true;
  };
  # Keys that should fire once per press, not repeat while held.
  once = action: {
    inherit action;
    repeat = false;
  };

  # Workspaces 1-10 (key 0 is workspace 10): Mod+n goes there, Mod+Shift+n moves the window.
  workspaceKeys = lib.listToAttrs (
    lib.concatMap (
      n:
      let
        key = toString (lib.mod n 10);
      in
      [
        (lib.nameValuePair "Mod+${key}" "workspace-switch --index ${toString n}")
        (lib.nameValuePair "Mod+Shift+${key}" "window-move-to-workspace --index ${toString n}")
      ]
    ) (lib.range 1 10)
  );
in
{
  imports = [ inputs.umbriel.homeModules.default ];

  programs.umbriel = {
    enable = true;
    # The program itself is installed by the system module.
    package = null;

    settings = {
      # Colours come from Noctalia's Umbriel template (home/noctalia.nix): it writes the palette,
      # which is Stylix's (modules/nixos/stylix.nix), to this file, and Umbriel reloads it when
      # it changes. Optional, so the very first start (before Noctalia has written it) still works.
      include.optional.files = [ "${config.xdg.configHome}/umbriel/noctalia.toml" ];

      environment = {
        # Video decoding on the Intel iGPU (VA-API), which drives the panel.
        LIBVA_DRIVER_NAME = "iHD";
      };

      # Thin 1px frames and square corners, like the login screen and the rest of the desktop.
      # prefer_no_csd: apps that can leave their title bar to the compositor do (Umbriel draws
      # none by default, so windows are just their frame).
      appearance = {
        border_width = 1;
        corner_radius = 0;
        prefer_no_csd = true;
      };

      # Every workspace tiles (dwindle): each new window splits the space of the focused one, so
      # all windows stay visible together. Workspace 1 is the exception (see `workspace` below).
      layout = {
        mode = "dwindle";
        gap = 6;
      };

      input = {
        keyboard = {
          layout = "us";
          # US keys with accents on AltGr (right Alt): AltGr+, = ç, AltGr+' then a = á,
          # AltGr+~ then a = ã. Plain ' and " still type at once, which matters for code.
          variant = "altgr-intl";
        };
        # Focus follows the mouse as it moves over a window.
        focus.follows_mouse = "sloppy";
        touchpad = {
          tap = true;
          natural_scroll = true;
          # Three fingers left/right: change workspace (the laptop screen's workspaces run
          # sideways, see below). Four fingers: the overview of all workspaces.
          gestures.three_finger = {
            left = "workspaces";
            right = "workspaces";
            up = "none";
            down = "none";
          };
        };
      };

      # Workspace 1 is for coding: a scrolling strip. Each window is a column with its own width
      # instead of a share of the screen, so the editor stays wide and a terminal, browser or docs
      # sit beside it; new windows go to the right and the strip slides instead of everything
      # shrinking. Windows open at half the screen (Mod+R cycles 1/3, 1/2, 2/3), and the view
      # slides only when the focused window would be cut off. A rule by `index` applies to whatever
      # workspace sits at that position, on every screen; it never creates one.
      # `umbriel msg workspace-set-layout scrolling` (or `dwindle`) switches any workspace by hand.
      workspace = [
        {
          index = 1;
          layout = {
            mode = "scrolling";
            scrolling = {
              default_extent_fraction = 0.5;
              center_focused = "on_overflow";
            };
          };
        }
      ];

      # Screens. Umbriel has no "left of" setting: every screen gets a fixed position in logical
      # pixels. The external screen (1920x1080) sits at x = 0 and the laptop panel right after it,
      # at x = 1920, so the external one is on the left. Without an external screen the panel is
      # alone and the offset does not matter.
      output = {
        # The built-in panel at 1920x1080 and 120 Hz (also on battery), its workspaces side by
        # side so a sideways swipe moves between them.
        eDP-1 = {
          mode = "1920x1080@120";
          position = [
            1920
            0
          ];
          workspace_axis = "horizontal";
        };
      }
      # The external screen, on whichever port it is plugged into (HDMI or USB-C), at its highest
      # refresh rate. `umbriel outputs` shows the port names. A monitor wider than 1920 needs the
      # panel's x above changed to its width.
      // lib.genAttrs [ "HDMI-A-1" "HDMI-A-2" "DP-1" "DP-2" "DP-3" ] (_: {
        mode = "highest_refresh";
        position = [
          0
          0
        ];
      });

      # Small utility windows float in the middle of the screen instead of being tiled like an
      # editor or a browser. `app_id` is a regular expression on the window's app id
      # (`umbriel windows` lists them for open windows).
      window_rule = [
        {
          # Terminal tools started with `ghostty --class=tui.<name>` (home/session.nix).
          match.app_id = "^tui[.].*$";
          default_floating = true;
          default_floating_size_px = {
            width = 1000;
            height = 650;
          };
        }
        {
          # Noctalia's settings window
          match.app_id = "^dev[.]noctalia[.]Noctalia$";
          default_floating = true;
          default_floating_size_px = {
            width = 1020;
            height = 900;
          };
        }
      ];

      # The whole key table. Writing it replaces Umbriel's built-in keys, so everything that
      # should work is listed here. `Mod` is Super. Mouse: Super+drag moves a window,
      # Super+right-drag resizes a tiled one, floating windows resize from their edges.
      keybinds = {
        # Launchers & session
        "Mod+Return" = once "spawn ghostty";
        "Mod+Q" = once "window-close";
        "Mod+M" = once (noctalia "session logout"); # log out
        "Mod+E" = once "spawn luciole"; # file manager (home/luciole.nix)
        "Mod+D" = once (noctalia "panel-toggle launcher");
        "Mod+A" = once (noctalia "panel-toggle control-center");
        "Mod+N" = once (noctalia "notification-dnd-toggle"); # do not disturb
        "Mod+V" = once "window-toggle-floating";
        "Mod+F" = once "window-toggle-fullscreen";
        "Mod+O" = once "overview-toggle"; # all workspaces at a glance
        # The key list Umbriel shows when it starts (built from this table); any key closes it.
        "Mod+Slash" = once "cheatsheet-toggle";

        # Scrolling strip (the coding workspace, 1): column width, centre the focused column, and
        # stack a window into the column beside it or take it back out (e.g. a terminal under the
        # editor).
        "Mod+R" = "window-cycle-primary-extent";
        "Mod+C" = once "column-center";
        "Mod+BracketLeft" = once "window-consume-or-expel-left";
        "Mod+BracketRight" = once "window-consume-or-expel-right";

        # Alt-tab: Noctalia's window switcher, most recently used first; hold Alt, press Tab
        # to move on, release Alt to switch. Shift goes backwards.
        "Alt+Tab" = noctalia "window-switcher hold";
        "Alt+Shift+Tab" = noctalia "window-switcher hold reverse";

        # Screenshots (Noctalia): a region, the whole screen, or a region opened in its
        # annotation editor (arrows, text, blur) before saving or copying.
        "Print" = once (noctalia "screenshot-region");
        "Ctrl+Print" = once (noctalia "screenshot-fullscreen");
        "Mod+Print" = once (noctalia "screenshot-annotate");

        # Clipboard history, emoji (copied; paste with Ctrl+V), colour picker (copied)
        "Mod+Shift+V" = once (noctalia "panel-toggle clipboard");
        "Mod+Period" = once (noctalia "panel-toggle launcher /emo");
        "Mod+Shift+C" = once (noctalia "color-pick");

        # Focus: Mod + arrows, or Mod + H/K/J (L is lock, below)
        "Mod+Left" = "window-focus-left";
        "Mod+Right" = "window-focus-right";
        "Mod+Up" = "window-focus-up";
        "Mod+Down" = "window-focus-down";
        "Mod+H" = "window-focus-left";
        "Mod+K" = "window-focus-up";
        "Mod+J" = "window-focus-down";

        # Move windows
        "Mod+Shift+H" = "window-move-left";
        "Mod+Shift+L" = "window-move-right";
        "Mod+Shift+K" = "window-move-up";
        "Mod+Shift+J" = "window-move-down";

        # Resize (repeats while held): width with H/L, height with K/J
        "Mod+Ctrl+H" = "window-modify-primary-extent -0.03";
        "Mod+Ctrl+L" = "window-modify-primary-extent +0.03";
        "Mod+Ctrl+K" = "window-modify-secondary-extent -0.03";
        "Mod+Ctrl+J" = "window-modify-secondary-extent +0.03";

        # Lock (Noctalia's lock screen; it answers logind's lock request)
        "Mod+L" = once "spawn loginctl lock-session";
        "Mod+Escape" = once "spawn loginctl lock-session";
        # Session menu (lock/suspend/reboot/shutdown/logout); needs an explicit choice.
        "Mod+Shift+Escape" = once (noctalia "panel-toggle session");
        # Games and remote desktops can take every key; this gives them back to Umbriel.
        "Mod+Ctrl+Escape" = {
          action = "shortcuts-inhibit-toggle";
          allow_when_inhibited = true;
          repeat = false;
        };

        # Volume & brightness keys (work when locked, repeat when held): Noctalia changes the
        # value and shows its on-screen display.
        "XF86AudioRaiseVolume" = whenLocked (noctalia "volume-up");
        "XF86AudioLowerVolume" = whenLocked (noctalia "volume-down");
        "XF86MonBrightnessUp" = whenLocked (noctalia "brightness-up");
        "XF86MonBrightnessDown" = whenLocked (noctalia "brightness-down");
        "XF86AudioMute" = whenLocked (noctalia "volume-mute") // {
          repeat = false;
        };
        "XF86AudioMicMute" = whenLocked (noctalia "mic-mute") // {
          repeat = false;
        };

        # Media keys (Noctalia's media control, the player you used last)
        "XF86AudioPlay" = whenLocked (noctalia "media toggle") // {
          repeat = false;
        };
        "XF86AudioPause" = whenLocked (noctalia "media toggle") // {
          repeat = false;
        };
        "XF86AudioNext" = whenLocked (noctalia "media next");
        "XF86AudioPrev" = whenLocked (noctalia "media previous");
      }
      // workspaceKeys;
    };
  };
}
