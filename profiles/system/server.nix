# =============================================================================
# server — headless defaults (safe/composable for a box with no display)
# =============================================================================
{ pkgs, ... }:
{
  # --- Headless boot ----------------------------------------------------------
  # No splash screen and a short loader menu timeout; skips man cache indexing.
  boot.plymouth.enable = false;
  boot.loader.timeout = 5;
  # Stable kernel is safer for NVIDIA legacy_580.
  boot.kernelPackages = pkgs.linuxPackages;
  documentation.man.cache.enable = false;
}