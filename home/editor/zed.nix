{ pkgs, ... }:
{
  programs.zed-editor = {
    enable = true;
    extraPackages = [ pkgs.nil ];
    userSettings = {
      auto_update = false;
      telemetry = {
        metrics = false;
        diagnostics = false;
      };
      load_direnv = "shell_hook";
      languages.Nix.language_servers = [
        "nil"
        "!nixd"
        "..."
      ];
    };
  };
  stylix.targets.zed.enable = true;
}
