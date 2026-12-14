# =============================================================================
# nginx reverse proxy + ACME wildcard cert for *.home.trey.computer
# =============================================================================
#
# Notes:
# - DNS-01 wildcard cert via Porkbun. Credentials come from a sops template so
#   no API keys touch the world-readable nix store.
# - All vhosts are loopback-only upstreams, exposed publicly only over
#   Tailscale (firewall opens 80/443 on tailscale0; LAN is not accessible).
{ config, ... }:
{
  # --- ACME wildcard cert ------------------------------------------------------
  security.acme = {
    acceptTerms = true;
    defaults.email = "treytorrez@proton.me";
    certs."home.trey.computer" = {
      domain = "*.home.trey.computer";
      dnsProvider = "porkbun";
      dnsResolver = "1.1.1.1:53";
      group = "nginx"; # so nginx can read keys for the vhosts below
      environmentFile = config.sops.templates."porkbun-acme-env".path;
    };
  };

  # --- Porkbun credentials (sops) ---------------------------------------------
  sops.secrets."PORKBUN_API_KEY".sopsFile = ../../secrets/acme.yaml;
  sops.secrets."PORKBUN_SECRET_API_KEY".sopsFile = ../../secrets/acme.yaml;

  # Render both keys into a single env file for the acme-newcert unit.
  sops.templates."porkbun-acme-env".content = ''
    PORKBUN_API_KEY=${config.sops.placeholder."PORKBUN_API_KEY"}
    PORKBUN_SECRET_API_KEY=${config.sops.placeholder."PORKBUN_SECRET_API_KEY"}
  '';

  # --- nginx -------------------------------------------------------------------
  services.nginx = {
    enable = true;
    recommendedGzipSettings = true;
    recommendedOptimisation = true;
    recommendedProxySettings = true;
    recommendedTlsSettings = true;

    virtualHosts = {
      # Catch-all: reject anything that isn't a configured home host.
      "_" = {
        default = true;
        rejectSSL = true;
        locations."/".return = "444";
      };

      "actual.home.trey.computer" = {
        useACMEHost = "home.trey.computer";
        forceSSL = true;
        locations."/" = {
          proxyPass = "http://127.0.0.1:5006";
          proxyWebsockets = true;
          extraConfig = "client_max_body_size 50m;";
        };
      };

      "search.home.trey.computer" = {
        useACMEHost = "home.trey.computer";
        forceSSL = true;
        locations."/" = {
          proxyPass = "http://127.0.0.1:8888";
        };
      };

      "llm.home.trey.computer" = {
        useACMEHost = "home.trey.computer";
        forceSSL = true;
        locations."/" = {
          proxyPass = "http://127.0.0.1:8080";
          extraConfig = ''
            proxy_buffering off;
            proxy_read_timeout 600s;
            proxy_send_timeout 600s;
            client_max_body_size 50m;
          '';
        };
      };
    };
  };

  # --- Firewall: strictly Tailscale ------------------------------------------
  networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ 80 443 ];
}