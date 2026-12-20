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
# borders, Luciole, Ghostty, GTK, Neovim, Firefox and the login screen (theme.templates and
# shell.greeter_sync below). Only bootvine and the text console keep Stylix's palette (which
# Noctalia made from the first wallpaper, modules/nixos/stylix.nix): they run before the session,
# so they are fixed at build time.
{
  config,
  osConfig,
  inputs,
  lib,
  pkgs,
  ...
}:

let
  # Run by Noctalia after it writes Neovim's palette: every running Neovim registers itself in
  # $XDG_RUNTIME_DIR/nvim-noctalia/<pid> (home/editor/neovim/ui.nix) and reloads its colours on
  # SIGUSR1. Files of Neovims that are gone (a crash skips their clean-up) are removed.
  reloadNeovim = pkgs.writeShellScript "noctalia-reload-nvim" ''
    dir="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/nvim-noctalia"
    [ -d "$dir" ] || exit 0
    for file in "$dir"/*; do
      [ -e "$file" ] || continue
      pid=''${file##*/}
      if [ "$(cat "/proc/$pid/comm" 2>/dev/null)" = nvim ]; then
        kill -USR1 "$pid" || true
      else
        rm -f "$file"
      fi
    done
  '';

  # Run by Noctalia after it writes Stylix's palette: copies it into this repo
  # (modules/nixos/stylix-scheme.json, read by modules/nixos/stylix.nix), so the next `nrs`
  # rebuilds everything Stylix themes with the current wallpaper's colours. Skipped when the repo
  # is not checked out at the path nh rebuilds from.
  exportToStylix = pkgs.writeShellScript "noctalia-export-stylix" ''
    repo=${lib.escapeShellArg osConfig.programs.nh.flake}
    [ -d "$repo/modules/nixos" ] || exit 0
    cp "''${XDG_STATE_HOME:-$HOME/.local/state}/noctalia/stylix-scheme.json" \
      "$repo/modules/nixos/stylix-scheme.json"
  '';
in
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
        # The login screen follows the wallpaper too: at every palette or wallpaper change
        # Noctalia copies the wallpaper, palette, font and corners to the greeter
        # (/var/lib/noctalia-greeter/sync.toml); modules/nixos/greeter.nix allows this without a
        # password prompt.
        greeter_sync.auto_sync = true;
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
      # ~/Pictures/Wallpapers and becomes the wallpaper on every screen. The optional API key
      # comes from sops (modules/nixos/sops.nix and the link at the end of this file); without
      # it only safe-for-work results are offered.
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
      #   gtk3/gtk4 (built-in): ~/.config/gtk-{3,4}.0/noctalia.css, the colours for Firefox's and
      #   Ghostty's menus and dialogs. Stylix's gtk.css imports it (home/session.nix), so the
      #   template never has to edit that read-only file. GTK reads it when a window opens.
      #   nvim: ./noctalia-templates/nvim-palette.lua, a base16 palette written to
      #   ~/.local/state/nvim/noctalia-palette.lua; open Neovims reload it (reloadNeovim above).
      #   pywalfox: ./noctalia-templates/pywalfox.json, the colours for Firefox's Pywalfox
      #   extension (home/session.nix), in pywal's format; Noctalia is the extension's helper
      #   program and tells it to update (post_action).
      #   stylix: ./noctalia-templates/stylix-scheme.json, the palette as Stylix's base16 scheme,
      #   copied into the repo (exportToStylix above). What runs before the session (bootvine,
      #   the console) can't change live: it follows at the next `nrs`.
      # The templates are written in this repo, not downloaded from Noctalia's community list.
      theme.templates = {
        enable_builtin_templates = true;
        builtin_ids = [
          "umbriel"
          "luciole"
          "gtk3"
          "gtk4"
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
        user.nvim = {
          input_path = "${./noctalia-templates/nvim-palette.lua}";
          output_path = "$XDG_STATE_HOME/nvim/noctalia-palette.lua";
          post_hook = "${reloadNeovim}";
        };
        user.pywalfox = {
          input_path = "${./noctalia-templates/pywalfox.json}";
          output_path = "$XDG_CACHE_HOME/wal/colors.json";
          post_action = "firefox-theme";
        };
        user.stylix = {
          input_path = "${./noctalia-templates/stylix-scheme.json}";
          output_path = "$XDG_STATE_HOME/noctalia/stylix-scheme.json";
          post_hook = "${exportToStylix}";
        };
      };
      # The terminal colours (red, green, ... in Ghostty, and Neovim's syntax colours) keep their
      # usual hues, tinted towards the wallpaper, instead of all being shades of its main colour.
      theme.terminal_colors = "standard";

      # The audio visualizer (media in the bar and the control center) redraws 120 times a second,
      # the laptop screen's refresh rate (home/umbriel.nix), instead of Noctalia's default 60, so it
      # moves as smoothly as the rest of the screen. It only works while a visualizer is on screen
      # and goes idle when the audio is silent.
      audio.spectrum_frame_rate = 120;

      # Low-battery notifications at 20%, then (fixed) critical at 5% and 2%. UPower hibernates
      # the laptop at 5% (modules/nixos/power-sleep.nix).
      battery.warning_threshold = 20;
    };
  };

  # The Wallhaven API key, once it is in sops (modules/nixos/sops.nix): a link to the file
  # sops-nix writes in /run/secrets. Noctalia reads every *.toml in ~/.config/noctalia and merges
  # them, so the key is added to the settings above. The link points outside the Nix store, so
  # the key itself never enters it.
  xdg.configFile."noctalia/wallhaven-api-key.toml" =
    lib.mkIf (osConfig.sops.templates ? "noctalia-wallhaven.toml")
      {
        source = config.lib.file.mkOutOfStoreSymlink osConfig.sops.templates."noctalia-wallhaven.toml".path;
      };
}
