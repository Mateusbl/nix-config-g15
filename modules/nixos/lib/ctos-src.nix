# The ctOS source (https://github.com/TSM-061/ctOS, GPL-3.0), pinned to one commit and hash.
# One place for both users: the login/lock screen (modules/nixos/ctos-greeter.nix) and the
# wallpaper (modules/nixos/stylix.nix). To update, change `rev` and `hash` here.
#   pkgs.callPackage ./lib/ctos-src.nix { }
{ fetchFromGitHub }:

fetchFromGitHub {
  owner = "TSM-061";
  repo = "ctOS";
  rev = "06e67f79417e3a425dae3dbb747aa7f1e8c8343c";
  hash = "sha256-MpCZQNZbqW68OLoGli+6auv/cCkTMlFH8Tu5166OMNQ=";
}
