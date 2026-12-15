# Login screen: noctalia-greeter, Noctalia's greeter for greetd. It looks like the Noctalia shell
# (home/noctalia.nix) and runs in its own small compositor; greetd starts it as the `greeter`
# user, and after the password it starts the chosen session.
#
# Native C++ drawn with OpenGL ES: no GTK, no Qt. Its wallpaper and colours come from the
# desktop: Noctalia copies them to /var/lib/noctalia-greeter/sync.toml every time the wallpaper
# changes (shell.greeter_sync in home/noctalia.nix), so the login screen shows the last wallpaper
# and its palette. Values set in this file would win over that copy, so the palette, wallpaper
# and scheme are left out here; until the first copy (a fresh install) the greeter uses its own
# default colours. The rest (session, user, font, cursor) is written to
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
  inherit (config.stylix) fonts cursor;
in
{
  imports = [ inputs.noctalia-greeter.nixosModules.default ];

  services.displayManager.noctalia-greeter = {
    enable = true;
    # The module comes from the greeter's flake; the program is the release packaged in nixpkgs
    # (ready-built on cache.nixos.org), like the rest of the Noctalia stack.
    package = pkgs.noctalia-greeter;
    # Lets Noctalia copy the wallpaper and colours to the login screen without asking for the
    # password every time: a polkit rule for this one helper, which only accepts appearance
    # settings (never the session command), and only for this user at the local, active seat.
    passwordless-sync-users = [ username ];
    settings = {
      # The session and the account the login opens with (the session name is the "Name" in
      # its .desktop file; `noctalia-greeter sessions` lists them).
      session.default = "Umbriel";
      user.default = username;

      appearance = {
        theme_mode = "dark";
        corner_radius_scale = 1.0; # the same corner scale as the Noctalia shell (home/noctalia.nix)
        font_family = fonts.sansSerif.name;
        password_style = "default";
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
