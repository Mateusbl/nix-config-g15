# Secrets kept encrypted in the repo (secrets/secrets.yaml) and decrypted at boot by sops-nix.
# The only key needed is the age key in /var/lib/sops-nix/key.txt, which never goes in git.
# Back it up off the laptop: with it, a reinstall recreates every secret below.
{ inputs, username, ... }:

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
  };
}
