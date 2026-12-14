{
  pkgs,
  config,
  lib,
  ...
}:
let
  colors = config.lib.stylix.colors.withHashtag;

  # ASCII wallpaper, generated from the Stylix palette so it follows theme
  # changes automatically. Text is right-aligned with figlet, then rendered
  # in the Stylix monospace font in the bottom-right corner.
  wallpaper = pkgs.runCommand "wallpaper.png" {
    nativeBuildInputs = [
      pkgs.figlet
      pkgs.imagemagick
      pkgs.fontconfig
    ];
    FONTCONFIG_FILE = pkgs.makeFontsConf {
      fontDirectories = [ config.stylix.fonts.monospace.package ];
    };
    XDG_CACHE_HOME = "$TMPDIR";
  } ''
    figlet -f standard -w 160 -r "I've broken this computer in ways you can't imagine" > ascii.txt

    font_file=$(fc-match -f '%{file}' '${config.stylix.fonts.monospace.name}')

    magick -background none -fill '${colors.base05}' \
      -font "$font_file" -pointsize 80 \
      label:@ascii.txt -trim +repage art.png

    # The art is capped at 30% of the screen height (480px) and 2260px wide
    # to leave margins on both sides of the ${config.custom.stylix.wallpaperSize} panel.
    magick art.png -filter Lanczos -resize '2260x480>' art-fit.png

    magick -size ${config.custom.stylix.wallpaperSize} xc:'${colors.base00}' art-fit.png \
      -gravity southeast -geometry +150+140 -composite \
      -depth 8 "$out"
  '';

  # System-wide font defaults. The monospace name must match the Stylix font
  # here ("AtkynsonMono NFM"), not the older "AtkynsonMono Nerd Font" string.
  systemFonts = with pkgs; [
    nerd-fonts.atkynson-mono
  ];
in
{
  options.custom.stylix.wallpaperSize = lib.mkOption {
    type = lib.types.str;
    default = "2560x1600";
    description = "Canvas size for the generated wallpaper (WxH).";
  };

  config = {
    stylix = {
      enable = true;
      autoEnable = true;
      polarity = "dark";

      # nixpkgs tracks nixos-unstable 27.05 but the pinned Stylix flake defaults
      # to releasing for 26.11, so the version-mismatch check always fires. The
      # pinned Stylix is known-good, so silence the warning (this also propagates
      # to the auto-imported home-manager stylix module via copyModules).
      enableReleaseChecks = false;

      cursor = {
        package = pkgs.openzone-cursors;
        name = "OpenZone_White";
        size = 32;
      };

      # Base16 scheme (gruvbox-dark-hard); targets that only understand base16
      # slots map the extra base10-base17 entries onto the closest base00-base0F.
      base16Scheme = "${pkgs.base16-schemes}/share/themes/gruvbox-dark-hard.yaml";
      image = wallpaper;
      fonts = {
        monospace = {
          package = pkgs.nerd-fonts.atkynson-mono;
          name = "AtkynsonMono NFM";
        };
        serif = config.stylix.fonts.monospace;
        sansSerif = config.stylix.fonts.monospace;

        emoji = {
          package = pkgs.noto-fonts-monochrome-emoji;
          name = "Noto Monochrome Emoji";
        };
      };
    };

    fonts = {
      enableDefaultPackages = true;
      packages = systemFonts;
      fontconfig.defaultFonts = {
        monospace = [ "AtkynsonMono NFM" ];
      };
    };

    # Stable path for anything that wants the generated wallpaper directly.
    environment.etc."wallpaper.png".source = wallpaper;
  };
}