# ----------------------------------------------------------------------------
# tailscale: private mesh VPN with zero-touch enrollment.
# ----------------------------------------------------------------------------
{ config, ... }:
{
  services.tailscale = {
    enable = true;
    # Zero-touch enrollment: tailscaled-autoconnect only runs `tailscale up
    # --auth-key ...` when the node is in NeedsLogin/NeedsMachineAuth state,
    # so a *reusable* 90-day auth key works across reboots and re-auths.
    authKeyFile = config.sops.secrets."tailscale-key".path;
    openFirewall = true;
  };

  # Local resolution for Tailscale-only *.home.trey.computer vhosts hosted on
  # `server`. Keeps them reachable even when a VPN (e.g. Proton VPN) or hotel
  # router DNS strips 100.64.0.0/10 answers via DNS rebinding protection.
  networking.hosts."100.111.156.76" = [
    "actual.home.trey.computer"
    "search.home.trey.computer"
    "llm.home.trey.computer"
  ];
}