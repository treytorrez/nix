# =============================================================================
# desktop — GUI session (compositor, shell, apps, fonts)
# =============================================================================
{ nixcord, pkgs, ... }:
{
  imports = [
    # --- Home modules ---------------------------------------------------------
    nixcord.homeModules.nixcord
    ../../modules/home/hyprland.nix
    ../../modules/home/noctalia.nix
    ../../modules/home/mako.nix
    ../../modules/home/foot.nix
    ../../modules/home/mew.nix
    ../../modules/home/autostart.nix
    ../../modules/home/librewolf.nix
    ../../modules/home/tridactyl.nix
    ../../modules/home/nyxt.nix
    ../../modules/home/nixcord.nix
    ../../modules/home/emacs.nix
    ../../modules/home/zed-editor.nix
  ];

  fonts.fontconfig.enable = true;
  home.packages = [
    pkgs.caladea
    pkgs.carlito
    pkgs.vista-fonts
  ];
}