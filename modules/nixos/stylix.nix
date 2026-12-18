# System-wide theme (Stylix). Neovim, Ghostty, Noctalia (bar, notifications, launcher, lock
# screen, wallpaper), GTK, Umbriel's borders and Luciole (both through Noctalia), the login
# screen, bootvine, the text console ... all take their colours and fonts from here. The shapes
# are plain: square corners everywhere (Umbriel, Noctalia, GTK in home/session.nix).
#
# The colours come from Noctalia: every time the wallpaper changes, Noctalia makes a palette from
# it and writes it into this repo as ./stylix-scheme.json (home/noctalia.nix, the `stylix`
# template). Everything Noctalia reaches follows at once; the rest (bootvine, the text console)
# follows at the next `nrs`, which reads the new file. Commit the file when you like the colours.
{ lib, pkgs, ... }:

let
  # Written by Noctalia, do not edit by hand (`stylix-scheme` in the devenv makes it again from the
  # wallpaper below). A file in the repo rather than something built during evaluation, which
  # would need a build before CI's evaluation step (`nix flake check --no-build`).
  scheme = lib.importJSON ./stylix-scheme.json;

  # Wallpaper: Hokusai's "The Great Wave off Kanagawa" (c. 1831, public domain; the Wikimedia
  # Commons scan "The_Great_Wave_off_Kanagawa.jpg"), turned into a night scene: the cloud bank
  # dimmed to a moonlit grey, the opening in the clouds and the sky in ink blues with a moon, the spray as stars, and the wave tinted by moonlight. Cropped
  # to 16:9 and scaled to 1920x1080, the size of both screens, so nothing is scaled at runtime. It is
  # stored finished in the repo (assets/wallpapers/), so nothing is downloaded or processed while
  # building. It is only the first wallpaper: pick others with Noctalia (SUPER+W for Wallhaven).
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
