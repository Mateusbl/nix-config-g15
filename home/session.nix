# Desktop session pieces: default apps, terminal, media keys, browser, file dialogs, XDG folders.
# The bar, notifications, launcher, lock screen, idle, wallpaper, clipboard history and password
# prompts are Noctalia (home/noctalia.nix).
#
# Apps without a Noctalia panel are terminal programs (Bluetooth, file dialogs, text editor, PDF
# viewer), opened in a Ghostty window. The terminal ones get an app id starting with `tui.`
# (`ghostty --class=tui.<name>`), so one rule in hyprland.nix floats them all.
{ config, pkgs, ... }:

{
  # Default apps: Yazi for folders, Neovim for plain text, tdf for PDFs, each in a Ghostty window.
  # They are terminal programs, so "open folder" / "open file" requests from other apps (a
  # browser's "show in folder") need a desktop entry that starts them inside a terminal.
  xdg.desktopEntries.yazi-ghostty = {
    name = "Yazi";
    genericName = "File Manager";
    icon = "system-file-manager";
    exec = "ghostty -e yazi %f";
    mimeType = [ "inode/directory" ];
    categories = [
      "System"
      "FileManager"
    ];
  };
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
      "inode/directory" = "yazi-ghostty.desktop";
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
    };
  };

  # Browser: Firefox. Settings live in a profile; policies apply to every profile.
  programs.firefox = {
    enable = true;
    profiles.default = {
      isDefault = true;
      # Open/save dialogs through the portal (Yazi, see below) instead of GTK's own dialog.
      settings."widget.use-xdg-desktop-portal.file-picker" = 1;
    };
    # Privacy: no telemetry, studies, sponsored content or Pocket, and uBlock Origin installed
    # (Firefox fetches it from addons.mozilla.org and keeps it updated).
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
    };
  };
  stylix.targets.firefox.profileNames = [ "default" ];

  # Open/save dialogs: xdg-desktop-portal-termfilechooser (modules/nixos/desktop.nix) opens Yazi
  # in a floating Ghostty window. Pick a file with Enter (several: select with Space first), or
  # for "save", move to the folder and edit the suggested name in the file it shows, then quit.
  # `q` without choosing cancels.
  xdg.configFile."xdg-desktop-portal-termfilechooser/config".text = ''
    [filechooser]
    cmd=${pkgs.xdg-desktop-portal-termfilechooser}/share/xdg-desktop-portal-termfilechooser/yazi-wrapper.sh
    default_dir=${config.home.homeDirectory}
    env=TERMCMD=ghostty --class=tui.filechooser -e
  '';

  # Stylix's Qt theme is off: no Qt programs are installed (same switch in modules/nixos/stylix.nix).
  stylix.targets.qt.enable = false;

  # Stylix themes every program it knows by default, including ones that are not installed. Its
  # rofi theme sets an option home-manager has renamed, which only produces a warning, so it is
  # off (rofi is not used; Noctalia has the launcher).
  stylix.targets.rofi.enable = false;

  # GTK (Firefox's menus and dialogs, Ghostty): square corners like the rest of the desktop
  # (modules/nixos/stylix.nix).
  stylix.targets.gtk.extraCss = "* { border-radius: 0; }";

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
