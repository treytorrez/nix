# =============================================================================
# desktop — 27" late-2013 iMac (Broadcom wl wifi)
# =============================================================================
{
  pkgs,
  lib,
  config,
  ...
}:
{
  imports = [
    ./hardware-configuration.nix

    # --- System profiles ------------------------------------------------------
    ../../profiles/system/base.nix
    ../../profiles/system/desktop.nix

    # --- System modules -------------------------------------------------------
    ../../modules/system/wifi.nix
    ../../modules/system/focus-mode.nix
    ../../modules/system/focus-blacklist.nix
  ];

  networking.hostName = "desktop";
  nixpkgs.config.allowUnfree = true;
  nixpkgs.config.allowInsecurePredicate = pkg: builtins.elem (lib.getName pkg) [ "broadcom-sta" ];

  home-manager.users.treyt = {
    imports = [
      ../../profiles/home/cli.nix
      ../../profiles/home/dev.nix
      ../../profiles/home/desktop.nix
    ];
  };

  # --- Headless-ish boot -------------------------------------------------------
  boot.plymouth.enable = false;
  documentation.man.cache.enable = false;

  nix.optimise.dates = [ "monthly" ];
  nix.gc.options = "--delete-older-than 7d";

  # --- Theming & Display Manager -----------------------------------------------
  # iMac has a non-retina 2560x1440 panel (not 2560x1600 like the laptop).
  custom.stylix.wallpaperSize = "2560x1440";

  # Weston 16 (used by SDDM's Wayland greeter) requires DRM atomic modesetting,
  # which nouveau disables by default on Kepler GPUs. Use SDDM's X11 greeter
  # instead; it still launches Wayland/Hyprland sessions normally.
  services.xserver.enable = true;
  services.displayManager.sddm.wayland.enable = false;

  # --- Broadcom wl wifi ---------------------------------------------------------
  # Uses boot.nix's default linuxPackages_latest (7.3+, supersedes the old
  # EOL linux_7_2 pin while keeping broadcom_sta working).
  boot.extraModulePackages = [ config.boot.kernelPackages.broadcom_sta ];
  boot.kernelModules = [ "wl" ];
  boot.blacklistedKernelModules = [
    "b43"
    "bcma"
    "brcmsmac"
    "ssb"
    "brcmfmac"
    "brcmutil"
  ];
  # iMac 27" audio quirk: the HDA codec needs the 27" model variant.
  boot.extraModprobeConfig = ''
    options snd-hda-intel model=imac27_122
  '';

  system.stateVersion = "26.05";
}