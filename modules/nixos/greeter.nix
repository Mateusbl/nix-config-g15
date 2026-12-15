# Login screen: noctalia-greeter, Noctalia's greeter for greetd. It looks like the Noctalia shell
# (home/noctalia.nix) and runs in its own small compositor; greetd starts it as the `greeter`
# user, and after the password it starts the chosen session.
#
# Native C++ drawn with OpenGL ES: no GTK, no Qt. Stylix has no target for it, so its colours,
# font, cursor and wallpaper are set from Stylix here, mapped the same way Stylix maps them for
# the Noctalia shell, so the login screen and the desktop match. The whole config is written to
# /var/lib/noctalia-greeter/greeter.toml at activation; the greeter's own UI never changes it.
#
# If the login screen ever fails to start: Ctrl+Alt+F2 gives a text login, and the previous
# generation in the boot menu always has the previous login screen.
{
  config,
  inputs,
  pkgs,
  username,
  ...
}:

let
  c = config.lib.stylix.colors.withHashtag; # "#rrggbb"
  inherit (config.stylix) fonts cursor;
in
{
  imports = [ inputs.noctalia-greeter.nixosModules.default ];

  services.displayManager.noctalia-greeter = {
    enable = true;
    # The module comes from the greeter's flake; the program is the release packaged in nixpkgs
    # (ready-built on cache.nixos.org), like the rest of the Noctalia stack.
    package = pkgs.noctalia-greeter;
    settings = {
      # The session and the account the login opens with (the session name is the "Name" in
      # its .desktop file; `noctalia-greeter sessions` lists them).
      session.default = "Umbriel";
      user.default = username;

      appearance = {
        scheme = "Synced"; # use the palette below, not one of the greeter's built-in schemes
        theme_mode = "dark";
        corner_radius_scale = 1.0; # square corners, like the rest of the desktop
        font_family = fonts.sansSerif.name;
        password_style = "default";
        # The same colour roles Stylix's `noctalia` target gives the shell.
        palette = {
          primary = c.base0D;
          on_primary = c.base00;
          secondary = c.base0E;
          on_secondary = c.base00;
          tertiary = c.base0C;
          on_tertiary = c.base00;
          error = c.base08;
          on_error = c.base00;
          surface = c.base00;
          on_surface = c.base05;
          surface_variant = c.base01;
          on_surface_variant = c.base04;
          outline = c.base03;
          shadow = c.base00;
          hover = c.base0C;
          on_hover = c.base00;
        };
        # The desktop's wallpaper (the night Great Wave, modules/nixos/stylix.nix).
        wallpaper = {
          path = "${config.stylix.image}";
          fill_mode = "crop";
        };
      };

      cursor = {
        theme = cursor.name;
        size = cursor.size;
        path = cursor.package; # where the greeter finds the theme
      };
    };
  };

  # For CI's headless tests (.github/workflows/ci.yml), not used on the laptop: the greeter's
  # config as a file, and a font setup with only the system font (also for the Noctalia test).
  system.build.greeterConfig =
    (pkgs.formats.toml { }).generate "greeter.toml"
      config.services.displayManager.noctalia-greeter.settings;
  system.build.fontsConf = pkgs.makeFontsConf { fontDirectories = [ fonts.sansSerif.package ]; };
}
