# Secrets kept encrypted in the repo (secrets/secrets.yaml) and decrypted at boot by sops-nix.
# The only key needed is the age key in /var/lib/sops-nix/key.txt, which never goes in git.
# Back it up off the laptop: with it, a reinstall recreates every secret below.
{
  config,
  inputs,
  username,
  ...
}:

{
  imports = [ inputs.sops-nix.nixosModules.sops ];

  sops = {
    defaultSopsFile = ../../secrets/secrets.yaml;
    age.keyFile = "/var/lib/sops-nix/key.txt";

    # The SSH key for GitHub and commit signing. "ssh/id_ed25519" is the ssh: → id_ed25519:
    # entry in the YAML. sops-nix replaces ~/.ssh/id_ed25519 with a link to the decrypted copy
    # in /run/secrets, readable only by you.
    secrets."ssh/id_ed25519" = {
      owner = username;
      mode = "0600";
      path = "/home/${username}/.ssh/id_ed25519";
    };

    # A GitHub token (fine-grained, public repositories read-only, no permissions). Without it
    # GitHub allows 60 anonymous requests an hour per IP address, shared with everyone behind
    # that address, and `nix flake update` falls back to old versions when they run out. With it
    # the limit is 5,000 an hour for this account. Readable by you, because `nix flake update`
    # runs as you. The YAML line is: nix-access-tokens: access-tokens = github.com=<token>
    secrets."nix-access-tokens" = {
      owner = username;
      mode = "0400";
    };
  };

  # Add the token to nix.conf without putting it in the Nix store (which anyone can read).
  # "!include" with the "!" skips the file if it doesn't exist yet (before the first decryption)
  # instead of failing.
  nix.extraOptions = ''
    !include ${config.sops.secrets."nix-access-tokens".path}
  '';
}
