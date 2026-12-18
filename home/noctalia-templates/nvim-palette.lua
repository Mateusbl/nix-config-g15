-- Noctalia template (home/noctalia.nix): the wallpaper's palette as a base16 table for Neovim.
-- Noctalia renders this to ~/.local/state/nvim/noctalia-palette.lua each time the palette
-- changes; Neovim loads it at start and on SIGUSR1 (home/editor/neovim/ui.nix).
-- Backgrounds and text come from the surface roles; the syntax colours from the terminal colours,
-- the same ones Ghostty gets, so code looks the same in both.
return {
  base00 = "{{colors.surface.default.hex}}", -- background
  base01 = "{{colors.surface_container.default.hex}}", -- lighter background (bars, popups)
  base02 = "{{colors.surface_container_high.default.hex}}", -- selection
  base03 = "{{colors.outline.default.hex}}", -- comments
  base04 = "{{colors.on_surface_variant.default.hex}}", -- dark foreground
  base05 = "{{colors.on_surface.default.hex}}", -- text
  base06 = "{{colors.on_surface.default.hex}}",
  base07 = "{{colors.on_surface.default.hex}}", -- lightest (bright white in terminals)
  base08 = "{{colors.terminal_normal_red.default.hex}}", -- errors
  base09 = "{{colors.terminal_bright_yellow.default.hex}}", -- numbers, constants
  base0A = "{{colors.terminal_normal_yellow.default.hex}}", -- warnings
  base0B = "{{colors.terminal_normal_green.default.hex}}", -- strings
  base0C = "{{colors.terminal_normal_cyan.default.hex}}",
  base0D = "{{colors.primary.default.hex}}", -- the accent
  base0E = "{{colors.terminal_normal_magenta.default.hex}}", -- keywords
  base0F = "{{colors.terminal_bright_magenta.default.hex}}",
}
