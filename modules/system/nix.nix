{ lib, ... }:
{
  # ===========================================================================
  # Nix / flake-wide defaults
  # ===========================================================================
  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];

    # Prebuilt binaries served from the project's own cachix cache.
    extra-substituters = [ "https://noctalia.cachix.org" ];
    extra-trusted-public-keys = [
      "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
    ];
  };

  # ---- Weekly store GC (defaults; hosts/profiles may override retention) ----
  nix.gc = {
    automatic = lib.mkDefault true;
    dates = lib.mkDefault "weekly";
    options = lib.mkDefault "--delete-older-than +10";
  };

  # ---- Weekly store dedup, defaults to on -----------------------------------
  nix.optimise = {
    automatic = lib.mkDefault true;
    dates = lib.mkDefault "weekly";
  };

  # Allow unfree packages by default; a host can still tighten this.
  nixpkgs.config.allowUnfree = lib.mkDefault true;

  # ---- Compressed RAM swap (~7GiB on 14GiB RAM) ------------------------
  # No disk space needed, and avoids btrfs swapfile NOCOW/fragmentation.
  zramSwap = {
    enable = true;
    memoryPercent = 50;
  };
}