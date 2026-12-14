# =============================================================================
# dev — editors + language servers / formatters
# =============================================================================
{ pkgs, ... }:
{
  imports = [
    # --- Home modules ---------------------------------------------------------
    ../../modules/home/nixvim.nix
    ../../modules/home/llm.nix
    ../../modules/home/pi-coding-agent.nix
  ];

  home.packages = [
    pkgs.nixd
    pkgs.nil
    pkgs.black
    pkgs.ruff
    pkgs.rust-analyzer
  ];
}