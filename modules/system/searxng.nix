# SearXNG metasearch. Reads its secret from a sops template as an environment
# file; nixpkgs' searx-init runs `envsubst` over `services.searx.settings`, so
# we reference the secret as `$SEARXNG_SECRET` (envsubst does NOT expand the
# `@VAR@` form). We deliberately do NOT set `services.searx.settingsPath`:
# doing so overrides `settings` and loses the Valkey socket that
# `redisCreateLocally` auto-injects.
{ config, ... }:
{
  sops.secrets."searxng-secret".sopsFile = ../../secrets/searxng.yaml;

  # Materialise the secret into an env file readable only by the searx user.
  sops.templates."searxng-env" = {
    owner = "searx";
    group = "searx";
    content = "SEARXNG_SECRET=${config.sops.placeholder."searxng-secret"}";
  };

  services.searx = {
    enable = true;
    redisCreateLocally = true;
    environmentFile = config.sops.templates."searxng-env".path;
    settings = {
      use_default_settings = true;
      server = {
        # :8888 avoids clashing with llama-server's :8080; bound to loopback
        # until it is reverse-proxied via nginx/Tailscale.
        bind_address = "127.0.0.1";
        port = 8888;
        secret_key = "$SEARXNG_SECRET";
      };
    };
  };
}