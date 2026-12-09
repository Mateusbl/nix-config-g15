# Optional desktop extras, off by default. Turn one on in home/default.nix, e.g.
#   my.desktop.screenRecorder.enable = true;
# (Night light and the colour picker are built into Noctalia: its control center, or
# `noctalia msg nightlight-toggle` and Super+Shift+C, home/umbriel.nix.)
{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.my.desktop;

  # Start/stop screen recording of a region. wf-recorder captures through the compositor
  # (Umbriel renders on the Intel iGPU, which drives the panel), and encodes with the CPU
  # (libx264) by default: that works regardless of the NVIDIA PRIME offload setup, which
  # GPU encoders (gpu-screen-recorder with NVENC) would have to be configured for.
  screen-record = pkgs.writeShellApplication {
    name = "screen-record";
    runtimeInputs = with pkgs; [
      wf-recorder
      slurp
      libnotify
      procps
      coreutils
    ];
    text = ''
      if pgrep -x wf-recorder >/dev/null; then
        pkill -INT -x wf-recorder # INT lets it finish the file properly
        notify-send "Recording stopped"
        exit 0
      fi
      dir=${config.xdg.userDirs.videos}/Recordings
      mkdir -p "$dir"
      area=$(slurp) || exit 0
      file="$dir/$(date +%Y-%m-%d_%H-%M-%S).mp4"
      notify-send "Recording" "SUPER+SHIFT+R again to stop"
      wf-recorder -g "$area" -f "$file"
      notify-send "Recording saved" "$file"
    '';
  };
in
{
  options.my.desktop = {
    screenRecorder.enable = lib.mkEnableOption "wf-recorder on SUPER+SHIFT+R (region, start/stop)";
  };

  config = lib.mkIf cfg.screenRecorder.enable {
    home.packages = [ screen-record ];
    # Added to Umbriel's key table (home/umbriel.nix).
    programs.umbriel.settings.keybinds."Mod+Shift+R" = {
      action = "spawn screen-record";
      repeat = false;
    };
  };
}
