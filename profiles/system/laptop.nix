# =============================================================================
# laptop — battery/power management + Bluetooth
# =============================================================================
{ lib, ... }:
{
  imports = [
    # --- System modules ------------------------------------------------------
    ../../modules/system/wifi.nix
  ];

  # --- Power management -------------------------------------------------------
  services.tlp.enable = true;
  services.upower.enable = true;

  # --- Firmware ---------------------------------------------------------------
  # fwupd is dbus-activated; this makes it exit after 10 min instead of running
  # 24/7 (~55MB). It re-activates on demand for `fwupdmgr`.
  services.fwupd.enable = true;
  systemd.services.fwupd.serviceConfig.RuntimeMaxSec = "10min";

  # --- Bluetooth --------------------------------------------------------------
  hardware.bluetooth.enable = true;
}