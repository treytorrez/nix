# =============================================================================
# cli — plain shell/tooling profile (safe on headless hosts too)
# =============================================================================
{ pkgs, ... }:
{
  imports = [
    # --- Home modules ---------------------------------------------------------
    ../../modules/home/zsh.nix
    ../../modules/home/starship.nix
    ../../modules/home/git.nix
    ../../modules/home/tmux.nix
    ../../modules/home/direnv.nix
  ];

  home.packages = [
    (import ../../packages/nr.nix { inherit pkgs; })
  ];
  home.stateVersion = "25.11";
}