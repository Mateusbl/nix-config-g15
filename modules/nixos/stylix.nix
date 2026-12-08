# System-wide theme (Stylix). Neovim, Ghostty, Noctalia (bar, notifications, launcher, lock
# screen, wallpaper), GTK, Hyprland borders, the ctOS login screen, ... all take their colours and
# fonts from here, so changing it here re-themes everything. The colours are Kanagawa; the
# shapes follow the ctOS login screen: square corners everywhere (Hyprland, Noctalia, the Hypr tools, GTK in
# home/session.nix).
{ config, pkgs, ... }:

let
  # Kanagawa (by rebelot, after Hokusai's "The Great Wave off Kanagawa"): a dark, muted ink-blue
  # background, warm paper-white text and soft blues, greens and reds. The scheme file comes from
  # nixpkgs (base16-schemes), so it needs no copy here; it also carries the scheme's name and
  # `variant: dark`, which programs like Zed need for their theme files. To try another scheme,
  # put another file name from `${pkgs.base16-schemes}/share/themes/` here (e.g.
  # kanagawa-dragon.yaml, the darker variant).
  scheme = "${pkgs.base16-schemes}/share/themes/kanagawa.yaml";
  c = config.lib.stylix.colors; # the scheme's colours, as Stylix read them

  # Wallpaper: ctOS' own (wallpaper v2: a small tesseract in the corner and the barcode strip on
  # the right, the same marks as the login screen), from the same pinned ctOS source as the
  # login screen (lib/ctos-src.nix). Its greys are stretched to the full range and remapped from
  # the background (base00) to the text colour (base05), so it follows the colour scheme. Built
  # once at build time; nothing extra in git.
  ctosSrc = pkgs.callPackage ./lib/ctos-src.nix { };
  wallpaper = pkgs.runCommand "ctos-wallpaper.png" { nativeBuildInputs = [ pkgs.imagemagick ]; } ''
    magick ${ctosSrc}/extras/wallpapers/wallpaper-v2.png -alpha off -colorspace Gray -auto-level \
      +level-colors "#${c.base00},#${c.base05}" $out
  '';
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

    # Icons for the launcher, the tray, notifications and Yazi. Without an icon theme they fall
    # back to whatever generic icons happen to be installed. Papirus with its folders recoloured
    # cyan (the package's own `color` option), the closest of its colours to the accent.
    icons = {
      enable = true;
      package = pkgs.papirus-icon-theme.override { color = "cyan"; };
      dark = "Papirus-Dark";
      light = "Papirus-Light";
    };

    # One mouse cursor everywhere (Hyprland, Ghostty, Firefox, XWayland apps): light, so it stays visible on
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

    # One typeface everywhere: JetBrains Mono, the font the ctOS login screen is designed around.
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
