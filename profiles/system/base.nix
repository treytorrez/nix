# =============================================================================
# base — common to every host: core system + Nix tooling
# =============================================================================
{ lib, pkgs, ... }:
{
  imports = [
    # --- Core system modules -------------------------------------------------
    ../../modules/system/nix.nix
    ../../modules/system/boot.nix
    ../../modules/system/locale.nix
    ../../modules/system/networking.nix
    ../../modules/system/users.nix
    ../../modules/system/secrets.nix
    ../../modules/system/tailscale.nix
    ../../modules/system/opencode.nix

    # --- Packages -------------------------------------------------------------
    ../../modules/system/packages-cli.nix
  ];

  # --- Shell & SSH -----------------------------------------------------------
  programs.zsh.enable = true;
  services.openssh.enable = true;

  # --- Home Manager -----------------------------------------------------------
  # Never clobber existing dotfiles when a fresh home module is added.
  home-manager.backupFileExtension = ".bak";
}