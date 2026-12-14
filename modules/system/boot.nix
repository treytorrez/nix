{ pkgs, lib, ... }:
{
  boot = {
    loader = {
      # Default 3s timeout; a profile/host can override (e.g. server uses 5).
      timeout = lib.mkDefault 3;
      systemd-boot.enable = true;
      efi.canTouchEfiVariables = true;
    };

    plymouth.enable = lib.mkDefault true;

    consoleLogLevel = 3;
    kernelParams = [
      "quiet"
      "udev.log_level=3"
      "systemd.show_status=auto"
    ];

    kernelPackages = lib.mkDefault pkgs.linuxPackages_latest;
  };
}