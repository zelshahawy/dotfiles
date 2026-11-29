# MacBook Pro specific packages
{ pkgs }:

with pkgs;
[
  openconnect
  (callPackage ./cvpn.nix { })
]
