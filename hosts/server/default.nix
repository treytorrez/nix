# =============================================================================
# server — headless Dell Precision 7720 (NVIDIA legacy 580) + local services
# =============================================================================
{
  pkgs,
  lib,
  config,
  ...
}:
let
  # Quadro P4000 is Pascal (sm_61). Stock llama-cpp-cuda uses CUDA 13 which
  # dropped Pascal; pin CUDA 12.9 and build sm_61 only (see ideas/local-models.md).
  llama-cpp-pascal =
    (pkgs.llama-cpp.override {
      cudaSupport = true;
      cudaPackages = pkgs.cudaPackages_12_9;
    }).overrideAttrs (old: {
      cmakeFlags = (old.cmakeFlags or [ ]) ++ [
        "-DGGML_CUDA_ARCHITECTURES=61"
        "-DCMAKE_CUDA_ARCHITECTURES=61"
      ];
    });
in
{
  imports = [
    ./hardware-configuration.nix

    # --- System profiles ------------------------------------------------------
    ../../profiles/system/base.nix
    ../../profiles/system/server.nix

    # --- System modules -------------------------------------------------------
    ../../modules/system/actual.nix
    ../../modules/system/ld.nix
    ../../modules/system/llama-server.nix
    ../../modules/system/nginx.nix
    ../../modules/system/searxng.nix
  ];

  networking.hostName = "server";
  nixpkgs.config.allowUnfree = true;

  # Truly headless: no GUI home modules.
  home-manager.users.treyt = {
    imports = [
      ../../profiles/home/cli.nix
    ];
  };

  # --- NVIDIA legacy 580 --------------------------------------------------------
  hardware.graphics.enable = true;
  services.xserver.videoDrivers = [ "nvidia" ];
  hardware.nvidia = {
    open = false;
    modesetting.enable = true;
    package = config.boot.kernelPackages.nvidiaPackages.legacy_580;
  };

  # --- CUDA cache ----------------------------------------------------------------
  nix.settings = {
    substituters = [ "https://cache.nixos-cuda.org" ];
    trusted-public-keys = [ "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M=" ];
  };

  users.users.treyt.extraGroups = [
    "video"
    "render"
    "docker"
  ];

  # --- Local LLM ---------------------------------------------------------------
  # Curated VRAM-safe presets for the Quadro P4000 (8 GB VRAM, 64 GB RAM).
  # Only these presets are exposed to clients; raw GGUFs in /var/lib/models are
  # hidden so 35B models cannot load without --n-cpu-moe and OOM.
  custom.llamaServer = {
    enable = true;
    mode = "system";
    package = llama-cpp-pascal;
    models = {
      "*" = {
        ngl = 99;
        ctk = "q8_0";
        ctv = "q8_0";
      };
      "Ornith-1.5-35B-32k" = {
        model = "/var/lib/models/Ornith-1.5-35B-A3B-Q4_K_M.gguf";
        c = 32768;
        ncmoe = 31;
      };
      "Ornith-1.5-35B-128k" = {
        model = "/var/lib/models/Ornith-1.5-35B-A3B-Q4_K_M.gguf";
        c = 131072;
        ncmoe = 34;
      };
      "Ornith-1.5-35B-256k" = {
        model = "/var/lib/models/Ornith-1.5-35B-A3B-Q4_K_M.gguf";
        c = 262144;
        ncmoe = 38;
      };
      "Qwen3.6-35B-32k" = {
        model = "/var/lib/models/Qwen3.6-35B-A3B-UD-Q4_K_M.gguf";
        c = 32768;
        ncmoe = 32;
      };
      "Qwen3.6-35B-128k" = {
        model = "/var/lib/models/Qwen3.6-35B-A3B-UD-Q4_K_M.gguf";
        c = 131072;
        ncmoe = 35;
      };
      "Qwen3.6-35B-256k" = {
        model = "/var/lib/models/Qwen3.6-35B-A3B-UD-Q4_K_M.gguf";
        c = 262144;
        ncmoe = 38;
      };
      "Ornith-1.5-9B-64k" = {
        model = "/var/lib/models/Ornith-1.5-9B-Q4_K_M.gguf";
        c = 65536;
      };
      "Ornith-1.5-9B-128k" = {
        model = "/var/lib/models/Ornith-1.5-9B-Q4_K_M.gguf";
        c = 131072;
      };
    };
    # Omit -c/-ngl here: router precedence is CLI > preset > [*].
    extraArgs = [ "--models-max" "1" "--sleep-idle-seconds" "300" ];
  };

  system.stateVersion = "26.05";
}