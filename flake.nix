# =============================================================================
# NixOS Flake Configuration
# =============================================================================
#   Hosts: laptop, server, desktop (NixOS) + mobile (nix-on-droid)
#   Secrets: sops-nix
#   User config: home-manager
#   Theming: stylix
# =============================================================================

{
  description = "Trey's NixOS configuration (flakes)";

  # ---------------------------------------------------------------------------
  # INPUTS
  # ---------------------------------------------------------------------------
  inputs = {
    # --- Nixpkgs channels ----------------------------------------------------
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    # Pinned because `brave` was removed from nixpkgs-unstable on 2026-11-03.
    # This is a nixos-26.05 revision that still provides brave 1.99.55.
    nixpkgs-brave.url = "github:NixOS/nixpkgs/ac588ef1c914865dad517b337ea0eb9694a4021c";

    # --- User environment ----------------------------------------------------
    home-manager = {
      url = "github:nix-community/home-manager";
      #inputs.nixpkgs.follows = "nixpkgs";
    };

    noctalia = {
      url = "github:noctalia-dev/noctalia/";
    };

    # --- Theming -------------------------------------------------------------
    stylix = {
      url = "github:nix-community/stylix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # --- Mobile --------------------------------------------------------------
    nix-on-droid = {
      url = "github:nix-community/nix-on-droid/release-24.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # --- Editors -------------------------------------------------------------
    nixvim = {
      url = "github:nix-community/nixvim";
      #      inputs.nixpkgs.follows = "nixpkgs";
    };
    emacs-overlay = {
      url = "github:nix-community/emacs-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # --- Apps / Packages -----------------------------------------------------
    nixcord = {
      url = "github:4evy/nixcord";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    voxtype = {
      url = "github:peteonrails/voxtype";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # --- Secrets -------------------------------------------------------------
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # --- Firefox / LibreWolf extensions ---------------------------------------
    # Managed declaratively via flake inputs (see ideas/lockfile-hash-management.md).
    "ffext-uBlock0@raymondhill.net" = {
      url = "https://addons.mozilla.org/firefox/downloads/latest/ublock-origin/latest.xpi";
      flake = false;
    };
    "ffext-CanvasBlocker@kkapsner.de" = {
      url = "https://addons.mozilla.org/firefox/downloads/latest/canvasblocker/latest.xpi";
      flake = false;
    };
    "ffext-jid1-MnnxcxisBPnSXQ@jetpack" = {
      url = "https://addons.mozilla.org/firefox/downloads/latest/privacy-badger17/latest.xpi";
      flake = false;
    };
    "ffext-{74145f27-f039-47ce-a470-a662b129930a}" = {
      url = "https://addons.mozilla.org/firefox/downloads/latest/clearurls/latest.xpi";
      flake = false;
    };
    "ffext-@testpilot-containers" = {
      url = "https://addons.mozilla.org/firefox/downloads/latest/multi-account-containers/latest.xpi";
      flake = false;
    };
    "ffext-78272b6fa58f4a1abaac99321d503a20@proton.me" = {
      url = "https://addons.mozilla.org/firefox/downloads/latest/proton-pass/latest.xpi";
      flake = false;
    };
    "ffext-tridactyl.vim@cmcaine.co.uk" = {
      url = "https://addons.mozilla.org/firefox/downloads/latest/tridactyl-vim/latest.xpi";
      flake = false;
    };
    "ffext-90f8e9e4-6972-44bd-bb63-1f4fb47f7790" = {
      url = "https://addons.mozilla.org/firefox/downloads/latest/another-gruvbox-material-dark/latest.xpi";
      flake = false;
    };

  };

  # ---------------------------------------------------------------------------
  # OUTPUTS
  # ---------------------------------------------------------------------------
  outputs =
    inputs@{
      self,
      nixpkgs,
      home-manager,
      stylix,
      nix-on-droid,
      nixcord,
      voxtype,
      nixvim,
      sops-nix,
      noctalia,
      ...
    }:
    let
      lib = nixpkgs.lib;

      # Extract the Firefox / LibreWolf extension inputs (each prefixed with
      # "ffext-") and strip the prefix to get the bare addon id.
      ffExtensions = lib.mapAttrs'
        (name: src: { name = lib.removePrefix "ffext-" name; value = src; })
        (lib.filterAttrs (name: _: lib.hasPrefix "ffext-" name) inputs);

      # -----------------------------------------------------------------------
      # mkHost — create a NixOS configuration for a given hostname + system
      # -----------------------------------------------------------------------
      mkHost =
        hostname: system:
        nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = { inherit inputs hostname noctalia; };

          modules = [
            # Host-specific configuration
            ./hosts/${hostname}

            # System-wide modules
            stylix.nixosModules.stylix
            sops-nix.nixosModules.sops
            home-manager.nixosModules.home-manager

            # Home-manager + overlay setup
            {
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.extraSpecialArgs = {
                inherit
                  inputs
                  nixcord
                  voxtype
                  nixvim
                  hostname
                  ffExtensions
                  ;
              };
              home-manager.sharedModules = [
                voxtype.homeManagerModules.default
                nixvim.homeModules.nixvim
              ];

              nixpkgs.overlays = [
                # Custom packages
                (final: prev: {
                  nixvim = inputs.nixvim.packages.${final.stdenv.hostPlatform.system}.default;
                  # brave was removed from nixpkgs-unstable; pull it from the
                  # pinned nixpkgs-brave input instead.
                  brave = inputs.nixpkgs-brave.legacyPackages.${final.stdenv.hostPlatform.system}.brave;
                })
                # Third-party overlays
                inputs.emacs-overlay.overlays.default
              ];
            }
          ];
        };

      # -----------------------------------------------------------------------
      # mkDroid — create a nix-on-droid configuration for a given hostname
      # -----------------------------------------------------------------------
      # Parked until hosts/mobile is created.
      # mkDroid =
      #   hostname:
      #   nix-on-droid.lib.nixOnDroidConfiguration {
      #     pkgs = import nixpkgs { system = "aarch64-linux"; };
      #     modules = [
      #       ./hosts/${hostname}
      #       stylix.nixOnDroidModules.stylix
      #     ];
      #   };
    in
    {
      # --- NixOS machines ----------------------------------------------------
      nixosConfigurations = {
        laptop = mkHost "laptop" "x86_64-linux";
        server = mkHost "server" "x86_64-linux";
        desktop = mkHost "desktop" "x86_64-linux";
      };

      # --- Android (nix-on-droid) -------------------------------------------
      # Parked until hosts/mobile is created.
      # nixOnDroidConfigurations = {
      #   mobile = mkDroid "mobile";
      # };
    };
}