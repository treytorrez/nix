# =============================================================================
# Actual Budget — local-first personal finance server, reverse-proxied by nginx.
# =============================================================================
#
# Notes:
# - `dataDir` is tied to systemd's `StateDirectory=actual`. Do NOT change it
#   after the first run, or existing budgets will silently stop loading.
# - Actual serves the web UI, which needs HTTPS for `SharedArrayBuffer` (Cross
#   Origin Isolation), so the loopback instance is fronted by nginx on
#   https://actual.home.trey.computer (see modules/system/nginx.nix).
{ ... }:
{
  services.actual = {
    enable = true;
    openFirewall = false;
    settings = {
      hostname = "127.0.0.1";
      port = 5006;
      dataDir = "/var/lib/actual";
    };
  };
}