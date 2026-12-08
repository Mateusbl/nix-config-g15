# A notification when services failed: 30 s after the desktop starts, it counts the failed
# system and user units and, if there are any, shows a critical notification (Noctalia) with the
# commands that list them. Without it a broken service goes unnoticed until something misbehaves.
{ pkgs, ... }:

let
  check = pkgs.writeShellApplication {
    name = "failed-units-check";
    runtimeInputs = with pkgs; [
      systemd
      libnotify
      coreutils
    ];
    text = ''
      sleep 30
      system=$(systemctl --failed --plain --no-legend | wc -l)
      user=$(systemctl --user --failed --plain --no-legend | wc -l)
      if [ "$system" -gt 0 ] || [ "$user" -gt 0 ]; then
        notify-send -u critical "Services failed" \
          "$system system, $user user. See: systemctl --failed; systemctl --user --failed"
      fi
    '';
  };
in
{
  systemd.user.services.failed-units-check = {
    Unit = {
      Description = "Notify about services that failed to start";
      After = [ "graphical-session.target" ];
      PartOf = [ "graphical-session.target" ];
    };
    Service = {
      Type = "oneshot";
      ExecStart = "${check}/bin/failed-units-check";
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
