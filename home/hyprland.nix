{
  config,
  lib,
  osConfig,
  ...
}:

{
  # Hyprland (Lua config; the binary comes from the system module, modules/nixos/desktop.nix)
  wayland.windowManager.hyprland = {
    enable = true;
    configType = "lua";
    package = null;
    portalPackage = null;
    # Session services without UWSM: when Hyprland starts, home-manager imports the environment
    # into systemd and starts hyprland-session.target, which pulls in graphical-session.target and
    # with it Waybar, mako, hyprlauncher, hypridle, hyprpaper, cliphist, ...; when Hyprland exits,
    # it stops them again.
    # "--all" imports the whole environment (PATH included), as UWSM did, so commands the
    # services run (brightnessctl, hyprctl, ...) are found.
    systemd = {
      enable = true;
      variables = [ "--all" ];
      # Run in order at Hyprland's start. At boot with autologin, ctos-lock-at-start first puts up
      # the ctOS lock and waits until it covers every screen (modules/nixos/ctos-greeter.nix), so
      # the services started next load behind it; in any other session it does nothing. Then the
      # session services, as home-manager does by default.
      extraCommands = lib.optional osConfig.my.ctosGreeter.enable "ctos-lock-at-start" ++ [
        "systemctl --user stop hyprland-session.target"
        "systemctl --user start hyprland-session.target"
      ];
    };

    settings = {
      # hl.env("LIBVA_DRIVER_NAME", "iHD")
      env = [
        {
          _args = [
            "LIBVA_DRIVER_NAME"
            "iHD"
          ];
        }
      ];

      # hl.monitor({ ... }): two modes, switched by Hyprland itself when a screen is plugged in or
      # out (no daemon needed):
      #   laptop only    the panel at 1920x1080 and 120 Hz (also on battery)
      #   HDMI plugged   the panel stays on as it is, the external screen goes to its left at its
      #                  highest refresh rate. Workspaces can live on either screen.
      # The panel is never switched off, so the laptop is always usable.
      monitor = [
        {
          output = "eDP-1"; # the built-in panel
          mode = "1920x1080@120";
          position = "0x0";
          scale = 1;
        }
        {
          output = ""; # any other screen (HDMI, or USB-C/DisplayPort)
          mode = "highrr";
          position = "auto-left";
          scale = 1;
        }
      ];

      # hl.config({ ... })
      config = {
        input = {
          kb_layout = "us";
          # US keys with accents on AltGr (right Alt): AltGr+, = ç, AltGr+' then a = á,
          # AltGr+~ then a = ã. Plain ' and " still type at once, which matters for code.
          kb_variant = "altgr-intl";
          follow_mouse = 1;
          touchpad.natural_scroll = true;
        };

        general = {
          gaps_in = 4;
          gaps_out = 8;
          # Thin 1px frames like the ctOS login screen's lines: the focused window in the accent
          # blue (Stylix), the others in the dark selection grey instead of Stylix's lighter one.
          border_size = 1;
          "col.inactive_border" = lib.mkForce "rgb(${config.lib.stylix.colors.base02})";
          layout = "dwindle";
        };

        # Square corners, like the login screen and the rest of the desktop (modules/nixos/stylix.nix).
        decoration = {
          rounding = 0;
        };

        # If the lock screen ever crashed, a new one may take over the lock (recovery steps in
        # modules/nixos/ctos-greeter.nix) instead of the session staying stuck.
        misc.allow_session_lock_restore = true;
        # Hyprland's first frames are plain black (Stylix already sets the black background and
        # turns the logo off); this also drops the small splash text, so the login screen's fade
        # to black runs straight into the desktop.
        misc.disable_splash_rendering = true;
      };

      # Animations in the style of the ctOS login screen: short and mechanical, fast at the start
      # and settling hard at the end, no bounce. Speed is in tenths of a second (3 = 0.3 s).
      #   hl.curve(name, { type = "bezier", points = { {x1, y1}, {x2, y2} } })
      curve = [
        {
          _args = [
            "ctos" # fast out, crisp stop
            {
              type = "bezier";
              points = [
                [
                  0.2
                  0.9
                ]
                [
                  0.1
                  1.0
                ]
              ];
            }
          ];
        }
        {
          _args = [
            "linear"
            {
              type = "bezier";
              points = [
                [
                  0.0
                  0.0
                ]
                [
                  1.0
                  1.0
                ]
              ];
            }
          ];
        }
      ];
      # hl.animation({ leaf, enabled, speed, bezier, style }); `enabled` is required
      animation = [
        # Windows grow in from 90% of their size and shrink away the same way, like the login
        # screen's panels.
        {
          leaf = "windowsIn";
          enabled = true;
          speed = 3;
          bezier = "ctos";
          style = "popin 90%";
        }
        {
          leaf = "windowsOut";
          enabled = true;
          speed = 2;
          bezier = "linear";
          style = "popin 90%";
        }
        {
          leaf = "windowsMove";
          enabled = true;
          speed = 3;
          bezier = "ctos";
        }
        # Bar, launcher and notifications slide in from their edge.
        {
          leaf = "layers";
          enabled = true;
          speed = 3;
          bezier = "ctos";
          style = "slide";
        }
        {
          leaf = "fade";
          enabled = true;
          speed = 2;
          bezier = "linear";
        }
        # The border colour switches with focus; the rotating border gradient is off.
        {
          leaf = "border";
          enabled = true;
          speed = 2;
          bezier = "linear";
        }
        {
          leaf = "borderangle";
          enabled = false;
        }
        # Workspaces slide sideways (like the three-finger swipe) and fade a little.
        {
          leaf = "workspaces";
          enabled = true;
          speed = 3;
          bezier = "ctos";
          style = "slidefade 15%";
        }
      ];

      # hl.gesture({ fingers, direction, action }): swipe three fingers left/right on the
      # touchpad to change workspace.
      gesture = [
        {
          fingers = 3;
          direction = "horizontal";
          action = "workspace";
        }
      ];

      # hl.window_rule({ name, match, <effects> })
      # Small utility windows float in the middle of the screen instead of being tiled like an
      # editor or a browser. `class` is a regular expression on the window's app id (the name in
      # the app's .desktop file; `hyprctl clients` shows it for open windows).
      window_rule = [
        {
          # Wi-Fi, Bluetooth and file dialogs: terminal apps started with
          # `ghostty --class=tui.<name>` (home/session.nix, home/bar.nix).
          name = "float-terminal-tools";
          match.class = "^tui\\..*$";
          float = true;
          center = true;
          size = "1000 650";
        }
        {
          # Hypr tools: mixer (from the bar's speaker) and system info.
          name = "float-hypr-tools";
          match.class = "^(hyprpwcenter|hyprsysteminfo)$";
          float = true;
          center = true;
          size = "900 600";
        }
        {
          name = "float-screenshot-editor";
          match.class = "^com\\.gabm\\.satty$";
          float = true;
          center = true;
        }
      ];

      # hl.bind(key, dispatcher, opts)
      bind =
        let
          # Shared helpers, also used by desktop-extras.nix (home/lib/hyprland-bind.nix)
          inherit (import ./lib/hyprland-bind.nix { inherit lib; }) bindCall bindOpts;
        in
        [
          # Launchers & session
          (bindCall "SUPER + Return" ''hl.dsp.exec_cmd("ghostty")'')
          (bindCall "SUPER + Q" "hl.dsp.window.close()")
          (bindCall "SUPER + M" ''hl.dsp.exec_cmd("hyprshutdown -t 'Logging out...'")'') # log out, apps close first
          (bindCall "SUPER + E" ''hl.dsp.exec_cmd("ghostty -e yazi")'') # file manager
          (bindCall "SUPER + D" ''hl.dsp.exec_cmd("hyprlauncher")'') # launcher (home/launcher.nix)
          (bindCall "SUPER + V" ''hl.dsp.window.float({ action = "toggle" })'')
          (bindCall "SUPER + F" "hl.dsp.window.fullscreen()")

          # Alt-tab: a list of the windows, most recently used first (desktop-scripts.nix)
          (bindCall "ALT + Tab" ''hl.dsp.exec_cmd("window-pick")'')

          # Screenshots: region to clipboard; Shift = region to file; Ctrl = full screen to file
          (bindCall "Print" ''hl.dsp.exec_cmd("grim -g \"$(slurp)\" - | wl-copy")'')
          (bindCall "SHIFT + Print" ''hl.dsp.exec_cmd("screenshot region")'')
          (bindCall "CTRL + Print" ''hl.dsp.exec_cmd("screenshot full")'')
          # Region opened in an editor (arrows, text, blur) before saving
          (bindCall "SUPER + Print" ''hl.dsp.exec_cmd("screenshot edit")'')

          # Clipboard history
          (bindCall "SUPER + SHIFT + V" ''hl.dsp.exec_cmd("clipboard-pick")'')

          # Emoji picker: hyprlauncher's emoji search; the chosen one is copied (paste with Ctrl+V)
          (bindCall "SUPER + period" ''hl.dsp.exec_cmd("hyprlauncher -f unicode")'')

          # Focus: SUPER + arrows, or SUPER + H/K/J (L is lock, below)
          (bindCall "SUPER + left" ''hl.dsp.focus({ direction = "left" })'')
          (bindCall "SUPER + right" ''hl.dsp.focus({ direction = "right" })'')
          (bindCall "SUPER + up" ''hl.dsp.focus({ direction = "up" })'')
          (bindCall "SUPER + down" ''hl.dsp.focus({ direction = "down" })'')
          (bindCall "SUPER + H" ''hl.dsp.focus({ direction = "left" })'')
          (bindCall "SUPER + K" ''hl.dsp.focus({ direction = "up" })'')
          (bindCall "SUPER + J" ''hl.dsp.focus({ direction = "down" })'')

          # Move windows
          (bindCall "SUPER + SHIFT + H" ''hl.dsp.window.move({ direction = "left" })'')
          (bindCall "SUPER + SHIFT + L" ''hl.dsp.window.move({ direction = "right" })'')
          (bindCall "SUPER + SHIFT + K" ''hl.dsp.window.move({ direction = "up" })'')
          (bindCall "SUPER + SHIFT + J" ''hl.dsp.window.move({ direction = "down" })'')
          # Lock (the ctOS lock screen, home/lock-idle.nix) and power
          (bindCall "SUPER + L" ''hl.dsp.exec_cmd("loginctl lock-session")'')
          (bindCall "SUPER + Escape" ''hl.dsp.exec_cmd("loginctl lock-session")'')
          # Power menu (lock/suspend/reboot/poweroff/logout); needs an explicit choice.
          (bindCall "SUPER + SHIFT + Escape" ''hl.dsp.exec_cmd("power-menu")'')

          # Resize (repeating)
          (bindOpts "SUPER + CTRL + H" "hl.dsp.window.resize({ x = -40, y = 0, relative = true })" {
            repeating = true;
          })
          (bindOpts "SUPER + CTRL + L" "hl.dsp.window.resize({ x = 40, y = 0, relative = true })" {
            repeating = true;
          })
          (bindOpts "SUPER + CTRL + K" "hl.dsp.window.resize({ x = 0, y = -40, relative = true })" {
            repeating = true;
          })
          (bindOpts "SUPER + CTRL + J" "hl.dsp.window.resize({ x = 0, y = 40, relative = true })" {
            repeating = true;
          })

          # Workspaces 1-10 (key 0 is workspace 10): SUPER+n goes there, SUPER+SHIFT+n moves the window.
        ]
        ++ lib.concatMap (
          n:
          let
            key = toString (lib.mod n 10);
            ws = toString n;
          in
          [
            (bindCall "SUPER + ${key}" "hl.dsp.focus({ workspace = ${ws} })")
            (bindCall "SUPER + SHIFT + ${key}" "hl.dsp.window.move({ workspace = ${ws} })")
          ]
        ) (lib.range 1 10)
        ++ [
          # Volume & brightness keys (work when locked, repeat when held). `osd` changes the value
          # and shows it as a notification with a bar (desktop-scripts.nix).
          (bindOpts "XF86AudioRaiseVolume" ''hl.dsp.exec_cmd("osd volume-up")'' {
            locked = true;
            repeating = true;
          })
          (bindOpts "XF86AudioLowerVolume" ''hl.dsp.exec_cmd("osd volume-down")'' {
            locked = true;
            repeating = true;
          })
          (bindOpts "XF86MonBrightnessUp" ''hl.dsp.exec_cmd("osd brightness-up")'' {
            locked = true;
            repeating = true;
          })
          (bindOpts "XF86MonBrightnessDown" ''hl.dsp.exec_cmd("osd brightness-down")'' {
            locked = true;
            repeating = true;
          })

          # Media keys (go to the last used player, see playerctld in session.nix)
          (bindOpts "XF86AudioPlay" ''hl.dsp.exec_cmd("playerctl play-pause")'' { locked = true; })
          (bindOpts "XF86AudioPause" ''hl.dsp.exec_cmd("playerctl play-pause")'' { locked = true; })
          (bindOpts "XF86AudioNext" ''hl.dsp.exec_cmd("playerctl next")'' { locked = true; })
          (bindOpts "XF86AudioPrev" ''hl.dsp.exec_cmd("playerctl previous")'' { locked = true; })

          # Mute keys
          (bindOpts "XF86AudioMute" ''hl.dsp.exec_cmd("osd volume-mute")'' {
            locked = true;
          })
          (bindOpts "XF86AudioMicMute" ''hl.dsp.exec_cmd("osd mic-mute")'' {
            locked = true;
          })

          # Mouse: drag and resize windows
          (bindOpts "SUPER + mouse:272" "hl.dsp.window.drag()" { mouse = true; })
          (bindOpts "SUPER + mouse:273" "hl.dsp.window.resize()" { mouse = true; })
        ];
    };
  };
}
