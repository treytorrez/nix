# =============================================================================
# Desktop: SDDM + Hyprland (via UWSM) + auto-unlocking GNOME keyring. Power
# management / firmware (tlp, upower, fwupd) live in the laptop profile.
# =============================================================================
{ lib, ... }:
{
  services.gnome.gnome-keyring.enable = true;

  # Unlock the keyring at SDDM login so the session doesn't prompt for a
  # separate password after unlocking.
  security.pam.services.sddm.enableGnomeKeyring = true;

  # Launch Hyprland through uwsm. This transitively enables programs.uwsm,
  # which installs uwsm's systemd USER units (wayland-session-bindpid@.service,
  # wayland-session@.target, etc.) via systemd.packages. Without this, SDDM
  # still offers the hyprland-uwsm.desktop session (the hyprland package ships
  # it), but launching it fails instantly with "Unit not found" (systemctl
  # exit 5) because the units don't exist -> black screen.
  programs.hyprland = {
    enable = true;
    withUWSM = true;
  };

  services.displayManager.sddm = {
    enable = true;
    wayland.enable = lib.mkDefault true;
  };

  environment.sessionVariables.NIXOS_OZONE_WL = "1";
}