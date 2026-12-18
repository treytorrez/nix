# =============================================================================
# OpenCode V2 — declarative system config + dynamic llama.cpp discovery.
#
# Deploys opencode.json + a llama.cpp model-discovery plugin into
# /etc/opencode (OpenCode's Linux *system* config dir). That dir acts like the
# global dir (loads for every user), so it merges on top of each user's
# ~/.config/opencode/opencode.json — providers/settings that don't conflict are
# preserved, and user models are never clobbered.
#
# Endpoints are computed per host here (not in the plugin), so the plugin stays
# a single reusable, host-agnostic TS file.
# =============================================================================
{ lib, config, ... }:
let
  cfg = config.custom.opencode;

  isServer = config.networking.hostName == "server";

  # Every host uses a "llamacpp" provider for the router. On the server that is
  # the local process; elsewhere it is the LAN-reachable server via nginx.
  llamacppBaseURL =
    if isServer then
      "http://127.0.0.1:8080/v1"
    else
      "https://llm.home.trey.computer/v1";

  # Non-server hosts that run their own llama-server additionally point a
  # "llamacpp-local" provider at the loopback instance (host/port come from the
  # llama-server module; defaults fit every host).
  llama = config.custom.llamaServer or { host = "127.0.0.1"; port = 8080; };
  localProvider = lib.optionals (!isServer && (llama.enable or false)) [
    {
      id = "llamacpp-local";
      name = "llama.cpp (local)";
      baseURL = "http://${llama.host}:${toString llama.port}/v1";
    }
  ];

  providerSpecs = [
    {
      id = "llamacpp";
      name = "llama.cpp (server)";
      baseURL = llamacppBaseURL;
    }
  ] ++ localProvider;

  # opencode.json in the system config dir. Managed settings merge with (and
  # take precedence over) global/user config; OpenRouter's key is read from the
  # sops secret at runtime via {file:...}.
  opencodeJson = builtins.toJSON {
    "$schema" = "https://opencode.ai/config.json";
    # OpenRouter's "DeepSeek Flash Latest" alias is ~deepseek/deepseek-flash-latest.
    model = "openrouter/~deepseek/deepseek-flash-latest";
    providers.openrouter = {
      settings.apiKey = "{file:/run/secrets/openrouter-key}";
    };
    # Loaded from ./llamacpp-plugin (outside auto-discovered ./plugins/) so it
    # loads once with per-host options rather than double-loading without them.
    plugins = [
      {
        package = "./llamacpp-plugin";
        options.providers = providerSpecs;
      }
    ];
  };
in
{
  options.custom.opencode = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Deploy declarative OpenCode config + llama.cpp discovery plugin to /etc/opencode.";
    };
  };

  config = lib.mkIf cfg.enable {
    environment.etc."opencode/opencode.json" = {
      text = opencodeJson;
      mode = "0444";
    };
    environment.etc."opencode/llamacpp-plugin/index.ts" = {
      text = builtins.readFile ./opencode-llamacpp-plugin.ts;
      mode = "0444";
    };
  };
}