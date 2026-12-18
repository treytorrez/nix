# =============================================================================
# laptop — AMD daily driver
# =============================================================================
{
  pkgs,
  lib,
  config,
  ...
}:
{
  imports = [
    ./hardware-configuration.nix

    # --- System profiles ------------------------------------------------------
    ../../profiles/system/base.nix
    ../../profiles/system/desktop.nix
    ../../profiles/system/laptop.nix

    # --- System modules -------------------------------------------------------
    ../../modules/system/gaming.nix
    ../../modules/system/podman.nix
    ../../modules/system/ld.nix
    ../../modules/system/focus-mode.nix
    ../../modules/system/focus-blacklist.nix
    ../../modules/system/fingerprint-laptop.nix
    ../../modules/system/llama-server.nix
  ];

  networking.hostName = "laptop";
  nixpkgs.config.allowUnfree = true;

  documentation.dev.enable = true;
  documentation.man.cache.enable = true;

  services.printing.enable = true;

  home-manager.users.treyt = {
    imports = [
      ../../profiles/home/cli.nix
      ../../profiles/home/dev.nix
      ../../profiles/home/desktop.nix
    ];
  };

  # AMD OpenCL (for AGX/dense math + HIP isolation).
  hardware.amdgpu.opencl.enable = true;

  users.users.treyt.extraGroups = [
    "video"
    "render"
    "dialout"
  ];

  security.sudo.extraRules = [
    {
      users = [ "treyt" ];
      commands = [
        {
          command = "/run/current-system/sw/bin/podman";
          options = [ "NOPASSWD" ];
        }
      ];
    }
  ];

  # --- Local LLM ---------------------------------------------------------------
  # Curated presets carried over from the old manual /var/lib/models setup
  # (RX 6800S: 8 GB VRAM, 14 GB RAM). Keep --n-cpu-moe on the 35B MoE or it
  # OOMs; raw GGUFs in /var/lib/models and the HF cache are hidden.
  custom.llamaServer = {
    enable = true;
    # Pin the router to the discrete GPU, away from the iGPU's amd_comgr
    # multi-target bug.
    extraEnv.HIP_VISIBLE_DEVICES = "0";
    models = {
      "Ornith-35B-moe-cpuoffload-32k" = {
        model = "/var/lib/models/Ornith-1.5-35B-A3B-AD-IQ3_S-IQ3_XXS.gguf";
        "n-cpu-moe" = 30;
        "n-gpu-layers" = 999;
        "ctx-size" = 32768;
        "batch-size" = 512;
        "ubatch-size" = 2048;
        "cache-type-k" = "q8_0";
        "cache-type-v" = "q8_0";
        "flash-attn" = "on";
        parallel = 1;
        threads = 5;
        jinja = "on";
      };
      "Ornith-35B-moe-cpuoffload-64k" = {
        model = "/var/lib/models/Ornith-1.5-35B-A3B-AD-IQ3_S-IQ3_XXS.gguf";
        "n-cpu-moe" = 30;
        "n-gpu-layers" = 999;
        "ctx-size" = 65536;
        "batch-size" = 512;
        "ubatch-size" = 2048;
        "cache-type-k" = "q8_0";
        "cache-type-v" = "q8_0";
        "flash-attn" = "on";
        parallel = 1;
        threads = 5;
        jinja = "on";
      };
      "Qwen9B-gpufull-64k" = {
        model = "/var/lib/models/Qwen3.8-9B-Distill-GGUF-Q4_K_M.gguf";
        "n-gpu-layers" = 999;
        "ctx-size" = 65536;
        "cache-type-k" = "q8_0";
        "cache-type-v" = "q8_0";
        "flash-attn" = "on";
        parallel = 1;
        threads = 6;
        jinja = "on";
      };
    };
    # Omit -c/-ngl here: router precedence is CLI > preset > [*].
    extraArgs = [ "--models-max" "1" "--sleep-idle-seconds" "300" ];
  };

  system.stateVersion = "26.05";
}