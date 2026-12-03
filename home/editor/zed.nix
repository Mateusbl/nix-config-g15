{
  programs.zed-editor = {
    enable = true;
    userSettings = {
      auto_update = false;
      telemetry = {
        metrics = false;
        diagnostics = false;
      };
      load_direnv = "shell_hook";
    };
  };
  stylix.targets.zed.enable = true;
}
