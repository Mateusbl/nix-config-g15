# Lock screen and idle behaviour (hypridle). SUPER+L or SUPER+Escape locks. Idle timings follow
# Fedora's (GNOME's) defaults: the screen dims after 4.5 minutes, locks and turns off at 5, and
# the laptop suspends after 15, on battery and on the charger. Video players (browser, mpv) hold
# idle off while they play.
#
# The lock screen is ctOS (`ctos-lock`, modules/nixos/ctos-greeter.nix), the same program as the
# login screen. hyprlock below is the fallback, used only when `my.ctosGreeter.enable = false`;
# Stylix sets its background and colours, the labels add the time, date, a greeting and battery.
{
  config,
  osConfig,
  pkgs,
  ...
}:

let
  ctos = osConfig.my.ctosGreeter.enable;
  # Fonts and colours from Stylix, so the fallback matches the rest of the desktop.
  inherit (config.stylix) fonts;
  c = config.lib.stylix.colors;
  hyprlock = pkgs.writeShellScript "hypr-lock" "${pkgs.procps}/bin/pgrep -x hyprlock || exec ${pkgs.hyprlock}/bin/hyprlock";
in
{
  programs.hyprlock = {
    enable = !ctos;
    settings.label = [
      # clock
      {
        text = "$TIME12";
        font_size = 90;
        font_family = fonts.monospace.name;
        color = "rgb(${c.base05})";
        position = "0, 220";
        halign = "center";
        valign = "center";
      }
      #Date
      {
        text = ''cmd[update:6000] date +"%A, %d %B"'';
        font_size = 22;
        font_family = fonts.sansSerif.name;
        color = "rgb(${c.base04})";
        position = "0, 120";
        halign = "center";
        valign = "center";
      }
      #Greeting
      {
        text = "Hi, $USER";
        font_size = 18;
        font_family = fonts.sansSerif.name;
        color = "rgb(${c.base0D})";
        position = "0, -110";
        halign = "center";
        valign = "center";
      }
      #Battery
      {
        text = ''cmd[update:30000] echo "$(cat /sys/class/power_supply/BAT0/capacity)%"'';
        font_size = 14;
        font_family = fonts.sansSerif.name;
        color = "rgb(${c.base05})";
        position = "-20, -20";
        halign = "right";
        valign = "Top";
      }
    ];
  };

  services.hypridle = {
    enable = true;
    settings = {
      general = {
        # ctos-lock comes from the system profile; it never starts a second locker.
        lock_cmd = if ctos then "ctos-lock" else "${hyprlock}";
        before_sleep_cmd = "loginctl lock-session";
        # Hold off suspend until the screen is really locked, so the desktop never shows for a
        # moment on resume. (hypridle's default only waits when the lock command is hyprlock.)
        inhibit_sleep = 3;
        # Was misspelled "aftet_sleep_cmd", so hypridle ignored it.
        after_sleep_cmd = "hyprctl dispatch 'hl.dsp.dpms({ action = \"enable\"})'";
      };
      listener = [
        # A warning 30 seconds before the screen goes off: it dims.
        {
          timeout = 270;
          on-timeout = "brightnessctl -s set 10%";
          on-resume = "brightnessctl -r";
        }
        {
          timeout = 300;
          on-timeout = "loginctl lock-session";
        }
        # A few seconds after locking, so the lock screen is drawn before the screen goes off.
        {
          timeout = 305;
          on-timeout = "hyprctl dispatch 'hl.dsp.dpms({ action = \"disable\" })'";
          on-resume = "hyprctl dispatch 'hl.dsp.dpms({ action = \"enable\" })'";
        }
        {
          timeout = 900;
          on-timeout = "systemctl suspend";
        }
      ];
    };
  };
}
