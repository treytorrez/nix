{
  config,
  lib,
  ...
}:
let
  # Resolve the active Stylix palette (base16 names base00..base0F). On headless
  # hosts where Stylix is disabled, fall back to a static Gruvbox pallet so the
  # prompt still renders with tasteful colors.
  hasStylix =
    lib.hasAttrByPath [ "lib" "stylix" "colors" "withHashtag" ] config && (config.stylix.enable or false);
  c =
    if hasStylix then
      config.lib.stylix.colors.withHashtag
    else {
      # Gruvbox Dark Hard fallback (used on headless hosts without Stylix)
      base00 = "#1d2021";
      base01 = "#3c3836";
      base02 = "#504945";
      base03 = "#665c54";
      base04 = "#bdae93";
      base05 = "#d5c4a1";
      base06 = "#ebdbb2";
      base07 = "#fbf1c7";
      base08 = "#fb4934";
      base09 = "#fe8019";
      base0A = "#fabd2f";
      base0B = "#b8bb26";
      base0C = "#8ec07c";
      base0D = "#83a598";
      base0E = "#d3869b";
      base0F = "#d65d0e";
    };
in
{
  programs.starship = {
    enable = true;
    enableZshIntegration = true;

    settings = {
      format = lib.concatStrings [
        "[╭╴](fg:arrow)$username$os$git_branch(at $directory)$cmd_duration(via $python$conda$nodejs$c$rust$java)$fill $shell"
        "\n[╰─](fg:arrow)$character"
      ];

      add_newline = true;

      palette = lib.mkForce "stylix";
      palettes.stylix = {
        arrow = c.base02;
        os_admin = c.base08;
        directory = c.base0D;
        git = c.base0A;
        duration = c.base08;
        text_light = c.base00;
        node = c.base0B;
        python = c.base0B;
        conda = c.base0C;
        java = c.base08;
        clang = c.base0C;
        rust = c.base0A;
        fill = c.base03;
      };

      username = {
        style_user = "bold cyan";
        style_root = "bold os_admin";
        format = "[ $user](fg:$style) ";
        disabled = false;
        show_always = true;
      };

      os = {
        format = "on [($name)]($style) ";
        style = "bold blue";
        disabled = true;
        symbols = {
          Alpine = " ";
          Arch = " ";
          Debian = " ";
          EndeavourOS = " ";
          Fedora = " ";
          Linux = " ";
          Macos = " ";
          Manjaro = " ";
          Mint = " ";
          NixOS = " ";
          openSUSE = " ";
          Pop = " ";
          SUSE = " ";
          Ubuntu = " ";
          Windows = " ";
        };
      };

      shell = {
        disabled = false;
        format = "using [$indicator](fg:cyan)";
        bash_indicator = "bash";
      };

      fill = {
        symbol = "─";
        style = "fg:fill";
      };

      character = {
        success_symbol = "[󰍟](fg:arrow)";
        error_symbol = "[󰍟](fg:red)";
      };

      directory = {
        format = "[$path](bold $style)[$read_only]($read_only_style) ";
        truncation_length = 2;
        style = "fg:directory";
        read_only_style = "fg:directory";
        before_repo_root_style = "fg:directory";
        truncation_symbol = "…/";
        truncate_to_repo = true;
        read_only = " 󰌾";
      };

      time = {
        disabled = true;
        format = "at [󱑈 $time]($style)";
        time_format = "%H:%M";
        style = "bold fg:time";
      };

      cmd_duration = {
        format = "took [ $duration]($style) ";
        style = "bold fg:duration";
        min_time = 500;
      };

      git_branch = {
        format = "via [$symbol$branch]($style) ";
        style = "bold fg:git";
        symbol = " ";
      };

      git_status = {
        format = "[ $all_status$ahead_behind ]($style)";
        style = "fg:text_color bg:git";
        disabled = true;
      };

      docker_context = {
        disabled = false;
        symbol = " ";
      };

      package.disabled = false;

      nodejs = {
        format = "[ $symbol$version ]($style)";
        style = "bg:node fg:text_light";
        symbol = " ";
        version_format = "\${raw}";
        disabled = false;
      };

      python = {
        disabled = false;
        format = "[ \${symbol}\${pyenv_prefix}(\${version})( \\($virtualenv\\)) ]($style)";
        symbol = " ";
        version_format = "\${raw}";
        style = "bg:python fg:text_light";
      };

      conda = {
        format = "[ $symbol$environment ]($style)";
        style = "bg:conda fg:text_light";
        ignore_base = false;
        disabled = false;
        symbol = " ";
      };

      java = {
        format = "[ $symbol$version ]($style)";
        style = "bg:java fg:text_light";
        version_format = "\${raw}";
        symbol = " ";
        disabled = true;
      };

      c = {
        format = "[ $symbol($version(-$name)) ]($style)";
        style = "bg:clang fg:text_light";
        symbol = " ";
        version_format = "\${raw}";
        disabled = false;
      };

      rust = {
        format = "[ $symbol$version ]($style)";
        style = "bg:rust fg:text_light";
        symbol = " ";
        version_format = "\${raw}";
        disabled = false;
      };
    };
  };
}