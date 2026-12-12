# Noctalia, the desktop shell: bar, notifications (with history), launcher, control center,
# lock screen, idle, wallpaper, OSD (volume/brightness), clipboard history, screenshots with an
# annotation editor, session menu, polkit password prompts and low-battery warnings, in one
# program. It replaced Waybar, mako, hyprlauncher, hyprpaper, hypridle, the ctOS lock screen,
# cliphist, hyprpolkitagent and the small desktop scripts.
#
# Native C++ drawn with cairo/pango: no GTK, no Qt. It runs as a session service (started and
# stopped with Umbriel). Keys for it are in home/umbriel.nix (`noctalia msg ...`); its
# Settings window changes things at runtime on top of what is set here.
#
# Colours, font, opacity and wallpaper come from Stylix (its `noctalia` target, on automatically):
# the palette becomes a custom Noctalia palette and the ctOS wallpaper (modules/nixos/stylix.nix)
# is the default wallpaper. Noctalia passes that palette on to Umbriel's borders and to Luciole
# through its built-in templates (below).
{ inputs, ... }:

{
  imports = [ inputs.noctalia.homeModules.default ];

  programs.noctalia = {
    enable = true;
    systemd.enable = true; # a session service, started and stopped with Umbriel
    # The settings below are checked with `noctalia config validate` while building, so a wrong
    # key fails the build (and CI) instead of being ignored on the laptop.
    settings = {
      shell = {
        polkit_agent = true; # password prompts for apps that need administrator rights
        telemetry_enabled = false; # no anonymous startup ping
        # No first-start wizard: everything it asks (telemetry, dark mode, palette, wallpaper) is
        # set here and by Stylix, and its "Get Started" would save Noctalia's own palette as an
        # override on top of the Stylix one.
        setup_wizard_enabled = false;
        corner_radius_scale = 0.0; # square corners, like the rest of the desktop
        # ALT+Tab lists windows most recently used first, so ALT+Tab, Enter jumps back.
        window_switcher.mru = true;
      };

      # Idle, with Fedora's (GNOME's) timings: lock and screen off at 5 minutes, suspend at 15,
      # on battery and on the charger. The screen fades for 5 s first; any input cancels.
      # Locking before sleep (lid close, power button) is Noctalia's default.
      idle = {
        pre_action_fade_seconds = 5.0;
        behavior = {
          lock = {
            timeout = 300;
            action = "lock";
            enabled = true;
          };
          screen-off = {
            timeout = 305; # a few seconds after locking, so the lock screen is drawn first
            action = "screen_off";
            enabled = true;
          };
          suspend = {
            timeout = 900;
            action = "lock_and_suspend";
            enabled = true;
          };
        };
      };

      # Built-in templates: Noctalia writes its palette (Stylix's) for these programs and they reload
      # it by themselves: ~/.config/umbriel/noctalia.toml (window borders, the overview; included
      # by home/umbriel.nix) and ~/.config/luciole/colors.toml (the file manager).
      theme.templates = {
        enable_builtin_templates = true;
        builtin_ids = [
          "umbriel"
          "luciole"
        ];
      };

      # Low-battery notifications at 20%, then (fixed) critical at 5% and 2%. UPower hibernates
      # the laptop at 5% (modules/nixos/power-sleep.nix).
      battery.warning_threshold = 20;
    };
  };

  # A memory ceiling for the shell. earlyoom never picks Noctalia (modules/nixos/oom.nix), so if
  # it leaks, earlyoom kills Firefox, editors and builds instead, one after another. With a
  # ceiling, the kernel ends only Noctalia when it passes 1.5 GiB of RAM (+ 512 MiB of swap, so a
  # leak can't hide in the 20 GiB swap either), and systemd starts it again (Restart=on-failure
  # from Noctalia's module): the bar blinks, nothing else dies. In normal use it needs a few
  # hundred MiB. `systemctl --user status noctalia` shows its memory now and its peak.
  systemd.user.services.noctalia.Service = {
    MemoryMax = "1536M";
    MemorySwapMax = "512M";
  };
}
