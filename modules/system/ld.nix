# ----------------------------------------------------------------------------
# ld: Nix-ld loader libraries for running unmodified binaries.
# ----------------------------------------------------------------------------
{ pkgs, ... }:
{
  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      stdenv.cc.cc.lib
      zlib
      libGL
      glib
      openssl
    ];
  };
}