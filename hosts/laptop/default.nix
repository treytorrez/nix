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
  custom.llamaServer = {
    enable = true;
    # Pin the router to the discrete GPU, away from the iGPU's amd_comgr
    # multi-target bug.
    extraEnv.HIP_VISIBLE_DEVICES = "0";
  };

  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than +10";
  };

  system.stateVersion = "26.05";
}