# =============================================================================
# Networking: just NetworkManager. Hostname is set per-host in
# hosts/<name>/default.nix; WiFi profiles live in wifi.nix.
# =============================================================================
{ ... }:
{
  networking.networkmanager.enable = true;
}