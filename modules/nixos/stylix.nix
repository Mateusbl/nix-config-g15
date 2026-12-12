# System-wide theme (Stylix). Neovim, Ghostty, Noctalia (bar, notifications, launcher, lock
# screen, wallpaper), GTK, Umbriel's borders and Luciole (both through Noctalia), the login
# screen, ... all take their colours and fonts from here, so changing it here re-themes
# everything. The colours are Kanagawa; the shapes are plain: square corners everywhere
# (Umbriel, Noctalia, GTK in home/session.nix).
{ pkgs, ... }:

let
  # Kanagawa (by rebelot, after Hokusai's "The Great Wave off Kanagawa"): a dark, muted ink-blue
  # background, warm paper-white text and soft blues, greens and reds. Copied from nixpkgs'
  # base16-schemes (share/themes/kanagawa.yaml) rather than read from that file: reading a file
  # out of a package while evaluating would mean building the package first, which CI's
  # evaluation step (`nix flake check --no-build`) does not do. The name and `variant` are part of
  # the scheme; programs like Zed need them for their theme files. For the darker variant, copy
  # kanagawa-dragon.yaml's colours from the same place.
  scheme = {
    scheme = "Kanagawa";
    author = "Tommaso Laurenzi (https://github.com/rebelot)";
    variant = "dark";
    base00 = "1F1F28"; # background
    base01 = "16161D"; # lighter background (bars, popups)
    base02 = "223249"; # selection background
    base03 = "54546D"; # comments
    base04 = "727169"; # dark foreground
    base05 = "DCD7BA"; # default text
    base06 = "C8C093"; # light foreground
    base07 = "717C7C"; # light background
    base08 = "C34043"; # red: errors
    base09 = "FFA066"; # orange: numbers, constants
    base0A = "C0A36E"; # yellow: warnings
    base0B = "76946A"; # green: strings, success
    base0C = "6A9589"; # cyan
    base0D = "7E9CD8"; # blue: the accent (focus, selection, highlights)
    base0E = "957FB8"; # purple: keywords
    base0F = "D27E99"; # pink: embedded / deprecated
  };

  # Wallpaper: Hokusai's "The Great Wave off Kanagawa" (c. 1831, public domain; the Wikimedia
  # Commons scan "The_Great_Wave_off_Kanagawa.jpg"), turned into a night scene: the cloud bank
  # dimmed to a moonlit grey, the opening in the clouds and the sky in the scheme's ink blues
  # (base01 to base02) with a moon, the spray as stars, and the wave tinted by moonlight. The whole
  # print is kept: it is scaled to the screens' height (1080) and centred on a 1920x1080 canvas of
  # the background ink (base00), like a framed picture, so nothing is scaled at runtime. It is
  # stored finished in the repo (assets/wallpapers/), so nothing is downloaded or processed while
  # building. It does not follow the colour scheme by itself: a new scheme needs a new image.
  wallpaper = ../../assets/wallpapers/great-wave-night.jpg;
in
{
  stylix = {
    enable = true;
    polarity = "dark";
    image = wallpaper;
    base16Scheme = scheme;

    # No Qt programs are installed, so no Qt theme (it would pull in qt5ct, qt6ct and Kvantum).
    # The same switch for home-manager is in home/session.nix.
    targets.qt.enable = false;

    # Icons for the launcher, the tray, notifications and Luciole. Without an icon theme they fall
    # back to whatever generic icons happen to be installed. Papirus with its folders recoloured
    # cyan (the package's own `color` option), the closest of its colours to the accent.
    icons = {
      enable = true;
      package = pkgs.papirus-icon-theme.override { color = "cyan"; };
      dark = "Papirus-Dark";
      light = "Papirus-Light";
    };

    # One mouse cursor everywhere (Umbriel, Ghostty, Firefox, XWayland apps): light, so it stays visible on
    # the black background.
    cursor = {
      package = pkgs.bibata-cursors;
      name = "Bibata-Original-Ice";
      size = 24;
    };

    # Make the terminal slightly transparent to see the wallpaper
    opacity = {
      terminal = 0.85;
      popups = 0.95;
    };

    # One typeface everywhere: JetBrains Mono.
    # The terminal and editor use its fixed-width "Mono" cut, everything else (bar, notifications,
    # launcher, GTK) the regular cut, so the whole desktop reads like the login screen. Both are
    # Nerd Fonts, so icons work everywhere.
    fonts = {
      monospace = {
        package = pkgs.nerd-fonts.jetbrains-mono;
        name = "JetBrainsMono Nerd Font Mono";
      };
      sansSerif = {
        package = pkgs.nerd-fonts.jetbrains-mono;
        name = "JetBrainsMono Nerd Font";
      };
      sizes = {
        applications = 11;
        terminal = 12;
      };
    };
  };
}
