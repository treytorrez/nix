# llama.cpp OpenAI-compatible router server.
#
# TODO: per-machine, per-model preset setup. Every host should declare a
# `--models-preset` INI file (one per host, via `custom.llamaServer.modelsPreset`)
# so the router only advertises models that fit that machine's VRAM/RAM. Models
# that don't fit should be tagged `UNTUNED` so tools skip them. Today the flags
# are a fixed per-server set; the preset plumbing exists but no host defines one.
#
# Shared model store: /var/lib/models is the source of truth used by the router
# and by HF tools (HF_HOME/HF_HUB_CACHE live under it). Writable by the `models`
# group so treyt (and, in system mode, the `llama` user) can drop GGUFs in.
{ lib, config, pkgs, ... }:
let
  cfg = config.custom.llamaServer;

  # Wire each binary in the package to per-host GPU overrides (e.g.
  # HIP_VISIBLE_DEVICES=0 on laptop). Only inject LLAMA_ARG_MODELS_DIR / HF_*
  # defaults when scanning a directory; when modelsPreset is set, those env vars
  # would expose raw unflagged GGUFs alongside curated presets.
  usePreset = cfg.modelsPreset != null;

  wrapFlags =
    lib.optionals (!usePreset) [
      "--set-default LLAMA_ARG_MODELS_DIR ${cfg.modelsDir}"
      "--set-default HF_HOME ${cfg.modelsDir}/hf"
      "--set-default HF_HUB_CACHE ${cfg.modelsDir}/hf/hub"
    ]
    ++ map (name: "--set-default ${name} '${cfg.extraEnv.${name}}'") (builtins.attrNames cfg.extraEnv);

  llama-cpp-wrapped =
    if wrapFlags == [ ] then
      cfg.package
    else
      pkgs.symlinkJoin {
        name = "llama-cpp-wrapped-${cfg.package.version}";
        paths = [ cfg.package ];
        nativeBuildInputs = [ pkgs.makeWrapper ];
        postBuild = ''
          for f in $out/bin/*; do
            if [ -x "$f" ] && [[ "$f" != *.so* ]]; then
              wrapProgram "$f" ${lib.concatStringsSep " " wrapFlags}
            fi
          done
        '';
      };

  execStart = lib.concatStringsSep " " (
    [
      "${llama-cpp-wrapped}/bin/llama-server"
      "--host ${cfg.host}"
      "--port ${toString cfg.port}"
    ]
    ++ (if usePreset then [ "--models-preset ${toString cfg.modelsPreset}" ] else [ "--models-dir ${cfg.modelsDir}" ])
    ++ cfg.extraArgs
  );
in
{
  options.custom.llamaServer = {
    enable = lib.mkEnableOption "llama.cpp OpenAI-compatible router server";
    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.llama-cpp;
    };
    mode = lib.mkOption {
      type = lib.types.enum [ "user" "system" ];
      default = "user";
      description = "Run as a per-user service (needs a logged-in session) or a boot-time system service.";
    };
    host = lib.mkOption {
      type = lib.types.str;
      default = "127.0.0.1";
    };
    port = lib.mkOption {
      type = lib.types.port;
      default = 8080;
    };
    modelsDir = lib.mkOption {
      type = lib.types.str;
      default = "/var/lib/models";
    };
    extraEnv = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      default = { };
      description = "Extra environment variables for the wrapped binaries (e.g. { HIP_VISIBLE_DEVICES = \"0\"; }).";
    };
    extraArgs = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ "--sleep-idle-seconds" "300" "--ctx-size" "32768" "-ctk" "q8_0" "-ctv" "q8_0" "-ngl" "99" ];
    };
    modelsPreset = lib.mkOption {
      type = lib.types.nullOr lib.types.path;
      default = null;
      description = "Per-machine --models-preset INI file; appended to ExecStart when non-null.";
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ llama-cpp-wrapped ];

    # Shared local model store for inference tools. Drop GGUF/HF files in
    # /var/lib/models (writable by the `models` group).
    users.groups.models = { };
    users.users.treyt.extraGroups = [ "models" ];
    systemd.tmpfiles.rules = [ "d ${cfg.modelsDir} 0775 root models -" ];

    environment.sessionVariables = ({
      HF_HOME = "${cfg.modelsDir}/hf";
      HF_HUB_CACHE = "${cfg.modelsDir}/hf/hub";
      MODELS_DIR = cfg.modelsDir;
      LLAMA_ARG_MODELS_DIR = cfg.modelsDir;
      LLAMA_BASE_URL = "http://${cfg.host}:${toString cfg.port}";
    } // cfg.extraEnv);

    # Runs in router mode (~18MB RAM idle): loads on demand, unloads after idle,
    # serves OpenAI-compatible API. When modelsPreset is set, unset discovery
    # env vars so only curated presets (with VRAM-safe flags) are exposed.
    systemd.user.services.llama-server = lib.mkIf (cfg.mode == "user") {
      description = "llama.cpp OpenAI-compatible router server";
      after = [ "network.target" ];
      wantedBy = [ "default.target" ];
      serviceConfig = {
        ExecStart = execStart;
        Restart = "on-failure";
        UnsetEnvironment = lib.optionals usePreset [
          "LLAMA_ARG_MODELS_DIR"
          "HF_HOME"
          "HF_HUB_CACHE"
        ];
      };
    };

    # System mode: dedicated `llama` user (with GPU access via video/render) so
    # the router starts on boot without any logged-in session.
    users.users.llama = lib.mkIf (cfg.mode == "system") {
      isSystemUser = true;
      group = "models";
      extraGroups = [ "video" "render" ];
    };
    systemd.services.llama-server = lib.mkIf (cfg.mode == "system") {
      description = "llama.cpp OpenAI-compatible router server";
      after = [ "network.target" ];
      wantedBy = [ "multi-user.target" ];
      serviceConfig = {
        ExecStart = execStart;
        User = "llama";
        Group = "models";
        Restart = "on-failure";
        UnsetEnvironment = lib.optionals usePreset [
          "LLAMA_ARG_MODELS_DIR"
          "HF_HOME"
          "HF_HUB_CACHE"
        ];
      };
    };
  };
}