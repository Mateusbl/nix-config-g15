# The look of hyprtoolkit, Hyprland's own small toolkit (no GTK, no Qt). What still uses it is
# Hyprland's portal: its screen-share picker and dialogs. Stylix has no target for it, so its
# colours and fonts are set from the palette here. (The launcher, mixer and password prompts that
# used it are Noctalia now, home/noctalia.nix.)
{ config, ... }:

let
  c = config.lib.stylix.colors;
  argb = hex: "0xFF${hex}"; # hyprtoolkit takes colours as 0xAARRGGBB
in
{
  programs.hyprtoolkit = {
    enable = true;
    settings = {
      background = argb c.base00;
      base = argb c.base01;
      alternate_base = argb c.base02;
      text = argb c.base05;
      bright_text = argb c.base07;
      link_text = argb c.base0C;
      accent = argb c.base0D;
      accent_secondary = argb c.base0E;
      font_family = config.stylix.fonts.sansSerif.name;
      font_family_monospace = config.stylix.fonts.monospace.name;
      font_size = config.stylix.fonts.sizes.applications;
      icon_theme = config.stylix.icons.dark;
      # Square, like the rest of the desktop (modules/nixos/stylix.nix).
      rounding_large = 0;
      rounding_small = 0;
    };
  };
}
