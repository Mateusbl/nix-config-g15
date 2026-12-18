# Desktop session pieces: default apps, terminal, browser, XDG folders.
# The bar, notifications, launcher, lock screen, idle, wallpaper, clipboard history and password
# prompts are Noctalia (home/noctalia.nix).
#
# Apps without a Noctalia program are terminal programs (text editor, PDF viewer), opened in a
# Ghostty window. Small terminal tools get an app id starting with `tui.`
# (`ghostty --class=tui.<name>`), so one rule in home/umbriel.nix floats them all.
{ config, pkgs, ... }:

{
  # Default apps: Neovim for plain text, tdf for PDFs, each in a Ghostty window (folders open in
  # Luciole, home/luciole.nix). They are terminal programs, so "open file" requests from other
  # apps need a desktop entry that starts them inside a terminal.
  xdg.desktopEntries.tdf-ghostty = {
    name = "tdf";
    genericName = "PDF Viewer";
    icon = "application-pdf";
    exec = "ghostty -e tdf %f";
    mimeType = [ "application/pdf" ];
    categories = [
      "Office"
      "Viewer"
    ];
  };
  xdg.desktopEntries.nvim-ghostty = {
    name = "Neovim";
    genericName = "Text Editor";
    icon = "nvim";
    exec = "ghostty -e nvim %F";
    mimeType = [ "text/plain" ];
    categories = [
      "Utility"
      "TextEditor"
    ];
  };

  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "text/plain" = "nvim-ghostty.desktop";
    };
  };

  # Ghostty (font size comes from stylix.fonts.sizes.terminal)
  programs.ghostty = {
    enable = true;
    enableZshIntegration = true;
    settings = {
      window-padding-x = 8;
      window-padding-y = 8;
      confirm-close-surface = false;
      cursor-style = "block";
      cursor-style-blink = false;
      mouse-hide-while-typing = true;
      # Colours from the wallpaper: Noctalia writes this file (home/noctalia.nix) and reloads
      # Ghostty. It is read after the rest, so it wins over Stylix's theme; `?` makes it optional,
      # so before Noctalia first writes it Ghostty keeps Stylix's colours (the first wallpaper's).
      config-file = "?themes/noctalia-wallpaper";
    };
  };

  # Browser: Firefox. Settings live in a profile; policies apply to every profile.
  programs.firefox = {
    enable = true;
    profiles.default = {
      isDefault = true;
      # Open/save dialogs through the portal (Luciole, home/luciole.nix) instead of GTK's own.
      settings."widget.use-xdg-desktop-portal.file-picker" = 1;
    };
    # Privacy: no telemetry, studies, sponsored content or Pocket, and uBlock Origin installed
    # (Firefox fetches it from addons.mozilla.org and keeps it updated).
    # Pywalfox (also from addons.mozilla.org) colours Firefox's toolbars, tabs and new-tab page
    # from the wallpaper: Noctalia writes the palette (home/noctalia.nix) and is the extension's
    # helper program, so nothing else is installed for it.
    policies = {
      DisableTelemetry = true;
      DisableFirefoxStudies = true;
      DisablePocket = true;
      FirefoxHome = {
        SponsoredTopSites = false;
        SponsoredPocket = false;
      };
      ExtensionSettings."uBlock0@raymondhill.net" = {
        installation_mode = "force_installed";
        install_url = "https://addons.mozilla.org/firefox/downloads/latest/ublock-origin/latest.xpi";
      };
      ExtensionSettings."pywalfox@frewacom.org" = {
        installation_mode = "force_installed";
        install_url = "https://addons.mozilla.org/firefox/downloads/latest/pywalfox/latest.xpi";
      };
    };
  };
  stylix.targets.firefox.profileNames = [ "default" ];

  # Stylix's Qt theme is off: no Qt programs are installed (same switch in modules/nixos/stylix.nix).
  stylix.targets.qt.enable = false;

  # Stylix themes every program it knows by default, including ones that are not installed. Its
  # rofi theme sets an option home-manager has renamed, which only produces a warning, so it is
  # off (rofi is not used; Noctalia has the launcher).
  stylix.targets.rofi.enable = false;
  stylix.targets.river.enable = false;
  # GTK (Firefox's menus and dialogs, Ghostty): Stylix's colours, then the current wallpaper's
  # palette on top. Noctalia writes ~/.config/gtk-{3,4}.0/noctalia.css at every wallpaper change
  # (home/noctalia.nix); importing it here means Noctalia never edits gtk.css itself, which
  # home-manager keeps read-only. GTK windows opened after a change get the new colours.
  stylix.targets.gtk.extraCss = ''@import url("noctalia.css");'';

  # Volume, Wi-Fi, Bluetooth, brightness, media and power profiles are panels in Noctalia's bar
  # and control center, so no separate tools for them. wl-clipboard: `wl-copy`/`wl-paste` for the
  # terminal and Neovim.
  home.packages = [ pkgs.wl-clipboard ];

  # XDG user directories (Pictures, Downloads, ...), created on activation, plus a Screenshots
  # folder (XDG_SCREENSHOTS_DIR).
  xdg.userDirs = {
    enable = true;
    createDirectories = true;
    extraConfig.SCREENSHOTS = "${config.home.homeDirectory}/Pictures/Screenshots";
  };
}
