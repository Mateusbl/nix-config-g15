# Zed, a second editor next to Neovim (home/editor/neovim). Native Wayland, drawn with its own GPU
# toolkit (GPUI): no GTK, no Qt. Colours and fonts come from Stylix (its `zed` target, on
# automatically). Neovim stays the default editor ($EDITOR).
#
# Downloads: Zed normally fetches extensions and language servers by itself. Here:
#   - the one extension it installs is "nix" (Nix highlighting and the nixd/nil hookup), allowed by
#     the owner because nixpkgs doesn't package Zed extensions; Zed fetches it from zed.dev once;
#   - extensions may only run programs, not download files or npm packages, so the nix extension
#     uses nixd from PATH (below, or the project's devenv) instead of fetching its own;
#   - Zed's built-in language servers look on PATH first, so the language-agnostic ones are given
#     to Zed below (like the ones Neovim ships). Language servers for a project's languages come from
#     that project's devenv, which Zed loads through direnv. Only a language with no server on PATH
#     at all (a project without a devenv) can still make Zed download one.
{ pkgs, ... }:

{
  programs.zed-editor = {
    enable = true;

    # On Zed's PATH only (not the shell's). Zed's built-in adapters find them by name.
    extraPackages = with pkgs; [
      nixd # Nix (through the nix extension)
      nixfmt # Nix formatter, the one CI checks with
      vscode-langservers-extracted # JSON, CSS, HTML
      yaml-language-server
      bash-language-server
      shellcheck # used by bash-language-server
    ];

    userSettings = {
      # The only extension Zed installs by itself: "nix". Zed's own default also auto-installs
      # "html"; turned off. (Set here rather than with the module's `extensions` option, which
      # would replace this whole list and drop the `html = false`.)
      auto_install_extensions = {
        nix = true;
        html = false;
      };
      # No pop-ups proposing more extensions for the files you open.
      suggest_extensions = false;
      # Extensions may start programs but not download anything (no "download_file", no
      # "npm:install"): the nix extension then uses the nixd above or the devenv's.
      granted_extension_capabilities = [
        {
          kind = "process:exec";
          command = "*";
          args = [ "**" ];
        }
      ];
      # The project's devenv is loaded with `direnv export json` (Zed's default, written out so it
      # is visible): `direnv allow` once per project, as for Neovim.
      load_direnv = "direct";
      # No crash reports or usage statistics sent to Zed.
      telemetry = {
        diagnostics = false;
        metrics = false;
      };

      # Nix files everywhere (projects can override this in their .zed/settings.json, like this
      # repo does): nixd, not nil, so problems aren't reported twice; nixfmt on save.
      languages.Nix = {
        language_servers = [
          "nixd"
          "!nil"
        ];
        formatter.external = {
          command = "nixfmt";
          arguments = [
            "--quiet"
            "--"
          ];
        };
        format_on_save = "on";
      };
    };
  };
}
