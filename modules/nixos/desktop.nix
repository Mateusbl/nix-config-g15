# Hyprland, portals, removable drives. (The login screen is modules/nixos/greeter.nix.)
{
  config,
  lib,
  pkgs,
  ...
}:

{
  # Login screen: greetd runs noctalia-greeter (modules/nixos/greeter.nix), which lists the
  # installed sessions. Ctrl+Alt+F2 still gives a plain text login.

  programs.hyprland = {
    enable = true;
    # No UWSM: home-manager starts and stops the session services itself (home/hyprland.nix).
    withUWSM = false;
    xwayland.enable = true;
  };

  # Electron apps run natively on Wayland instead of XWayland
  environment.sessionVariables.NIXOS_OZONE_WL = "1";

  # Portals: how apps ask the desktop for a screenshot, a screen share, a secret or a file.
  # No GTK portal: open/save dialogs are Yazi in a terminal window instead (termfilechooser,
  # configured in home/session.nix). The Hyprland module always adds the GTK portal, so the list
  # is forced to exactly these three:
  #   hyprland          screenshots, screen sharing, global shortcuts
  #   oo7-portal        secrets for sandboxed apps (modules/nixos/secrets.nix)
  #   termfilechooser   open/save dialogs
  xdg.portal.extraPortals = lib.mkForce [
    config.programs.hyprland.portalPackage
    pkgs.oo7-portal
    pkgs.xdg-desktop-portal-termfilechooser
  ];
  # Every interface Hyprland's portal implements is assigned to it by name, so no other portal
  # can take one over. Its screen-share picker is drawn with hyprtoolkit (no GTK, no Qt).
  xdg.portal.config.hyprland = {
    "org.freedesktop.impl.portal.Screenshot" = [ "hyprland" ];
    "org.freedesktop.impl.portal.ScreenCast" = [ "hyprland" ];
    "org.freedesktop.impl.portal.GlobalShortcuts" = [ "hyprland" ];
    "org.freedesktop.impl.portal.InputCapture" = [ "hyprland" ];
    "org.freedesktop.impl.portal.FileChooser" = [ "termfilechooser" ];
  };

  # Removable drives: Yazi's mount plugin (`M`) mounts and ejects them through udisks.
  services.udisks2.enable = true;
  # dconf is a small settings store, not a GUI. home-manager writes the GTK theme settings there
  # for the two GTK programs that stay (Ghostty, Firefox).
  programs.dconf.enable = true;
}
