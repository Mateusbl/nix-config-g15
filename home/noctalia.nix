# Noctalia, the desktop shell: bar, notifications (with history), launcher, control center,
# lock screen, idle, wallpaper, OSD (volume/brightness), clipboard history, screenshots with an
# annotation editor, session menu, polkit password prompts and low-battery warnings, in one
# program. It replaced Waybar, mako, hyprlauncher, hyprpaper, hypridle, the old lock screen,
# cliphist, hyprpolkitagent and the small desktop scripts.
#
# Native C++ drawn with cairo/pango: no GTK, no Qt. It runs as a session service (started and
# stopped with Umbriel). Keys for it are in home/umbriel.nix (`noctalia msg ...`); its
# Settings window changes things at runtime on top of what is set here.
#
# Font, opacity and the first wallpaper come from Stylix (its `noctalia` target, on automatically);
# the night Great Wave (modules/nixos/stylix.nix) is the wallpaper until you pick another. The
# colours follow the wallpaper: Noctalia makes a palette from the current wallpaper every time it
# changes (in its picker or from Wallhaven, below) and passes it on through templates to Umbriel's
# borders, Luciole and Ghostty. Everything else (Neovim, Zed, Firefox, the login screen, bootvine)
# keeps Stylix's Kanagawa palette, fixed at build time.
{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:

{
  # The home-manager module comes from Noctalia's flake; the program is the release packaged in
  # nixpkgs (ready-built on cache.nixos.org, nothing compiled here).
  imports = [ inputs.noctalia.homeModules.default ];

  programs.noctalia = {
    enable = true;
    package = pkgs.noctalia;
    # On Noctalia's PATH only: the Wallhaven plugin crops the picked image with these.
    extraPackages = with pkgs; [
      python3
      imagemagick
    ];

    systemd.enable = true; # a session service, started and stopped with Umbriel
    # The settings below are checked with `noctalia config validate` while building, so a wrong
    # key fails the build (and CI) instead of being ignored on the laptop.
    settings = {
      #location for the weatehr
      location = {
        address = "Mendes, RJ";
      };
      #unit for the weather
      weather = {
        unit = "metric";
      };

      shell = {
        polkit_agent = true; # password prompts for apps that need administrator rights
        telemetry_enabled = false; # no anonymous startup ping
        # No first-start wizard: everything it asks (telemetry, dark mode, palette, wallpaper) is
        # set here and by Stylix, and its "Get Started" would save Noctalia's own palette as an
        # override on top of the Stylix one.
        setup_wizard_enabled = false;
        corner_radius_scale = 1.0; # square corners, like the rest of the desktop
        # ALT+Tab lists windows most recently used first, so ALT+Tab, Enter jumps back.
        window_switcher.mru = true;
      };

      bar.default = {
        background_opacity = 0.6;
        compositor_blur = true;
        # Noctalia's default left side, plus the Wallhaven button after the wallpaper picker.
        start = [
          "launcher"
          "wallpaper"
          "wallhaven"
          "workspaces"
        ];
      };
      # The Wallhaven button: a widget from the plugin (below); a click opens its browser.
      widget.wallhaven.type = "noctalia/wallhaven:wallhaven";

      # Plugins: only Noctalia's official plugins, read from the Nix store (the `noctalia-plugins`
      # input in flake.nix). This list replaces Noctalia's default git sources, so it never clones
      # or updates plugins by itself; `nix flake update noctalia-plugins` updates them.
      plugins = {
        enabled = [ "noctalia/wallhaven" ];
        auto_update = "none";
        source = [
          {
            name = "official";
            kind = "path";
            location = "${inputs.noctalia-plugins}";
            enabled = true;
          }
        ];
      };
      # Wallhaven (wallhaven.cc): search, pick, crop to the screen; the image is saved in
      # ~/Pictures/Wallpapers and becomes the wallpaper on every screen. Only safe-for-work results
      # (no API key set).
      plugin_settings."noctalia/wallhaven".download_dir = "~/Pictures/Wallpapers";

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

      # Colours from the current wallpaper instead of Stylix's palette (which the Stylix target
      # selects; mkForce wins over it). "m3-content" is Noctalia's default generator.
      theme.source = lib.mkForce "wallpaper";

      # Templates: Noctalia writes the palette for these programs every time it changes, and they
      # reload it by themselves.
      #   built-in: ~/.config/umbriel/noctalia.toml (window borders, the overview; included by
      #   home/umbriel.nix) and ~/.config/luciole/colors.toml (the file manager).
      #   ghostty: Noctalia's own Ghostty template, as a user template that only writes
      #   ~/.config/ghostty/themes/noctalia-wallpaper (included by home/session.nix) and reloads
      #   open terminals. The built-in one would also edit Ghostty's config file, which
      #   home-manager keeps read-only.
      theme.templates = {
        enable_builtin_templates = true;
        builtin_ids = [
          "umbriel"
          "luciole"
        ];
        user.ghostty =
          let
            dir = "${config.programs.noctalia.package}/share/noctalia/assets/templates/ghostty";
          in
          {
            input_path = "${dir}/ghostty";
            output_path = "$XDG_CONFIG_HOME/ghostty/themes/noctalia-wallpaper";
            post_hook = "bash ${dir}/reload.sh";
          };
      };

      # Low-battery notifications at 20%, then (fixed) critical at 5% and 2%. UPower hibernates
      # the laptop at 5% (modules/nixos/power-sleep.nix).
      battery.warning_threshold = 20;
    };
  };
}
