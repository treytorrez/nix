# =============================================================================
# desktop — everything needed to boot into a graphical session
# =============================================================================
{
  imports = [
    # --- System modules ------------------------------------------------------
    ../../modules/system/audio.nix
    ../../modules/system/desktop.nix
    ../../modules/system/stylix.nix
    ../../modules/system/packages-desktop.nix
  ];
}