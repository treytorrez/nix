{
  pkgs,
  lib,
  config,
  ffExtensions,
  ...
}:
let
  # withHashtag prefixes the baseXX hex with `#` so CSS values are valid colors.
  c = config.lib.stylix.colors.withHashtag;
in
{
  stylix.targets.librewolf.profileNames = [ "default" ];

  programs.librewolf = {
    enable = true;
    package = pkgs.librewolf;
    nativeMessagingHosts = [
      pkgs.tridactyl-native
    ];
    profiles = {
      default = {
        id = 0;
        bookmarks = {
          force = true;
          settings = [
            {
              name = "Nix";
              toolbar = true;
              bookmarks = [
                {
                  name = "Nixpkgs Repo";
                  url = "https://github.com/NixOS/nixpkgs";
                }
                {
                  name = "Home Manager Manual";
                  url = "https://nix-community.github.io/home-manager/options.xhtml";
                }
                {
                  name = "NixOS Package Search";
                  url = "https://search.nixos.org/packages";
                }
              ];
            }
          ];
        };
        # Extensions are packaged WITH their settings to avoid naming them twice.
        extensions = let
          exts = import ./librewolf-extensions.nix { inherit pkgs lib ffExtensions; };
        in {
          packages = lib.mapAttrsToList (_: e: e.package) exts;
          settings = lib.mapAttrs (_: e: e.settings) exts;
        };

        search = {
          force = true;
          default = "Startpage";
          engines = {
            startpage = {
              name = "Startpage";
              urls = [
                {
                  template = "https://www.startpage.com/do/mypage.pl?prfe=d15f1fa664d34af0387639b7c9c68555b716ae7dda02264df63c37cb6a079e1e2d24af37c3944f6d96349d29fc40cd72b307e908f58c70fbe967d94f87b01c9e8b99f0282b28055bfb75a29309fd22cbd";
                  params = [
                    {
                      name = "query";
                      value = "{searchTerms}";
                    }
                  ];
                }
              ];
            };
            nix-packages = {
              name = "Nix Packages @26.05";
              urls = [
                {
                  template = "https://search.nixos.org/packages";
                  params = [
                    {
                      name = "type";
                      value = "packages";
                    }
                    {
                      name = "query";
                      value = "{searchTerms}";
                    }
                  ];
                }
              ];

              icon = "${pkgs.nixos-icons}/share/icons/hicolor/scalable/apps/nix-snowflake.svg";
              definedAliases = [ "@np" ];
            };

            nixos-wiki = {
              name = "NixOS Wiki";
              urls = [ { template = "https://wiki.nixos.org/w/index.php?search={searchTerms}"; } ];
              iconMapObj."16" = "https://wiki.nixos.org/favicon.ico";
              definedAliases = [ "@nw" ];
            };
            nix-options = {
              name = "Nix Options @26.05";
              urls = [
                {
                  template = "https://search.nixos.org/options";
                  params = [
                    {
                      name = "channel";
                      value = "26.05";
                    }
                    {
                      name = "query";
                      value = "{searchTerms}";
                    }
                  ];
                }
              ];
              icon = "${pkgs.nixos-icons}/share/icons/hicolor/scalable/apps/nix-snowflake.svg";
              definedAliases = [ "@no" ];
            };

            bing.metaData.hidden = true;
            google.metaData.hidden = true;
          };
        };

        # Fewer content processes (default 8, each ~150-500MB). Slightly weaker
        # tab isolation; raise back if you hit instability.
        settings = {
          "dom.ipc.processCount" = 2;
          "browser.cache.memory.capacity" = 262144; # cap mem cache at 256MB
          # Vertical tabs on by default.
          "sidebar.revamp" = true;
          "sidebar.verticalTabs" = true;
        };
        userChrome = ''
          /* no rounding!! */
          * {
            border-radius: 0px !important;
            font-family: ${config.stylix.fonts.monospace.name} !important;
          }
          /*** Works on common browsers ***/
          ::selection {
              background-color: ${c.base08};
              color: ${c.base05};
          }

          /*** Mozilla based browsers ***/
          ::-moz-selection {
              background-color: ${c.base08};
              color: ${c.base05};
          }
        '';
      };
    };
  };
}