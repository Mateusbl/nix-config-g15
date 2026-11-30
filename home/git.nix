# Git (over SSH; no gh). Identity comes from ./identity.nix, shared with Jujutsu.
{ config, ... }:
let
  identity = import ./identity.nix;
in
{
  programs.git = {
    enable = true;
    settings = {
      user = {
        inherit (identity) name email;
      };
      init.defaultBranch = "main";
      pull.rebase = true;
      push.autoSetupRemote = true;
    };
    signing = {
      format = "ssh";
      key = "${config.home.homeDirectory} /.ssh/id_ed25519.pub";
      signByDefault = true;
    };
  };

  programs.delta = {
    enable = true;
    enableGitIntegration = true;
    options = {
      navigate = true;
      side-by-side = true;
      line-numbers = true;
    };
  };

  programs.lazygit.enable = true;

  # The public half of the SSH key; not secret, so it's plain text here. The private half is
  # decrypted from secrets/secrets.yaml at boot (modules/nixos/sops.nix).
  home.file.".ssh/id_ed25519.pub".text =
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPiGQFhiW/BJNoIj0mRknwarYlz+jf25Omj3j/uSPH0r mateus@g15";
}
