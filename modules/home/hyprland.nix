{
  pkgs,
  lib,
  hostname ? "laptop",
  ...
}:

let
  mod = "SUPER";
  term = "footclient";
  menu = "mew-run -i -p open: -l 10";
  runner = "mew-run -i -p run: -l 10";
  browser_personal = "librewolf -P default";
  # `-P school` profile doesn't exist; use a private window instead.
  browser_incognito = "librewolf --private-window";
in
{
  # Stylix feeds the generated wallpaper into services.hyprpaper.settings;
  # this just runs the daemon.
  services.hyprpaper.enable = true;

  wayland.windowManager.hyprland = {
    enable = true;
    xwayland.enable = true;
    configType = "lua";

    # SDDM launches Hyprland via uwsm, which manages the graphical session
    # (hyprland-session.target) itself. home-manager's systemd integration
    # injects an exec-once that runs `systemctl --user stop
    # hyprland-session.target` on startup, which kills the uwsm session and
    # causes a black screen on login. Disable it so uwsm owns the session.
    systemd.enable = false;

    settings = {
      # -> local mod = "SUPER"
      mod = {
        _var = mod;
      };

      # Per-host monitor: laptop OLED at 1.60 scale with VRR; other hosts
      # (e.g. the 27" iMac `desktop`) use auto-detection at 1:1.
      monitor = lib.mkMerge [
        (lib.mkIf (hostname == "laptop") {
          output = "eDP-2";
          mode = "preferred";
          position = "auto";
          scale = "1.60";
          vrr = 1;
        })
        (lib.mkIf (hostname != "laptop") {
          output = "";
          mode = "preferred";
          position = "auto";
          scale = "1";
        })
      ];

      # -> hl.config({ ... })
      config = {
        general = {
          gaps_in = 0;
          gaps_out = 0;
          border_size = 4;
        };
        decoration = {
          rounding = 0;
          blur.enabled = false;
          shadow.enabled = false;
        };
        misc = {
          disable_splash_rendering = true;
          disable_hyprland_logo = true;
        };
        animations = {
          enabled = false;
        };
        input = {
          follow_mouse = 1;
          touchpad = {
            natural_scroll = true;
            disable_while_typing = false;
          };
        };
        # Render XWayland apps at crisp 1x to avoid fractional scaling blur.
        xwayland = {
          force_zero_scaling = true;
        };
      };

      # -> one hl.bind(...) per list entry
      bind = [
        # was bindr: releasing SUPER toggles the launcher
        {
          _args = [
            "${mod} + SUPER_L"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("pkill mew || ${menu}")'')
            { release = true; }
          ];
        }

        # Launchers
        {
          _args = [
            "${mod} + RETURN"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("${term}")'')
          ];
        }
        {
          _args = [
            "${mod} + SHIFT + RETURN"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("${term} env NO_TMUX=1 zsh")'')
          ];
        }
        {
          _args = [
            "${mod} + D"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("${menu}")'')
          ];
        }
        {
          _args = [
            "${mod} + SHIFT + D"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("${runner}")'')
          ];
        }

        # Browsers
        {
          _args = [
            "${mod} + Z"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("${browser_personal}")'')
          ];
        }
        {
          _args = [
            "${mod} + SHIFT + Z"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("${browser_incognito}")'')
          ];
        }

        # Notifications (mako)
        {
          _args = [
            "${mod} + CTRL + N"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("makoctl dismiss")'')
          ];
        }
        {
          _args = [
            "${mod} + CTRL + SHIFT + N"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("makoctl invoke")'')
          ];
        }
        {
          _args = [
            "${mod} + CTRL + ALT + N"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("makoctl dismiss --all")'')
          ];
        }

        # Editors
        {
          _args = [
            "${mod} + N"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("footclient nvim")'')
          ];
        }
        {
          _args = [
            "${mod} + SHIFT + N"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("footclient nvim '+cd /etc/nixos'")'')
          ];
        }

        # Window state
        {
          _args = [
            "${mod} + SPACE"
            (lib.generators.mkLuaInline ''hl.dsp.window.float({ action = "toggle" })'')
          ];
        }
        {
          _args = [
            "${mod} + CTRL + SPACE"
            (lib.generators.mkLuaInline ''hl.dsp.window.pin({ action = "toggle" })'')
          ];
        }
        {
          _args = [
            "${mod} + SHIFT + Q"
            (lib.generators.mkLuaInline "hl.dsp.window.close()")
          ];
        }

        # Focus
        {
          _args = [
            "${mod} + H"
            (lib.generators.mkLuaInline ''hl.dsp.focus({ direction = "l" })'')
          ];
        }
        {
          _args = [
            "${mod} + J"
            (lib.generators.mkLuaInline ''hl.dsp.focus({ direction = "d" })'')
          ];
        }
        {
          _args = [
            "${mod} + K"
            (lib.generators.mkLuaInline ''hl.dsp.focus({ direction = "u" })'')
          ];
        }
        {
          _args = [
            "${mod} + L"
            (lib.generators.mkLuaInline ''hl.dsp.focus({ direction = "r" })'')
          ];
        }

        # Move
        {
          _args = [
            "${mod} + SHIFT + H"
            (lib.generators.mkLuaInline ''hl.dsp.window.move({ direction = "l" })'')
          ];
        }
        {
          _args = [
            "${mod} + SHIFT + J"
            (lib.generators.mkLuaInline ''hl.dsp.window.move({ direction = "d" })'')
          ];
        }
        {
          _args = [
            "${mod} + SHIFT + K"
            (lib.generators.mkLuaInline ''hl.dsp.window.move({ direction = "u" })'')
          ];
        }
        {
          _args = [
            "${mod} + SHIFT + L"
            (lib.generators.mkLuaInline ''hl.dsp.window.move({ direction = "r" })'')
          ];
        }

        # Mouse drag = bindm (SUPER + LMB moves, SUPER + RMB resizes)
        {
          _args = [
            "${mod} + mouse:272"
            (lib.generators.mkLuaInline "hl.dsp.window.drag()")
            { mouse = true; }
          ];
        }
        {
          _args = [
            "${mod} + mouse:273"
            (lib.generators.mkLuaInline "hl.dsp.window.resize()")
            { mouse = true; }
          ];
        }

        # Layout — Hyprland's `fullscreen` dispatcher: 0 = fullscreen, 1 = maximize
        {
          _args = [
            "${mod} + F"
            (lib.generators.mkLuaInline "hl.dsp.window.fullscreen(0)")
          ];
        }
        {
          _args = [
            "${mod} + SHIFT + F"
            (lib.generators.mkLuaInline "hl.dsp.window.fullscreen(1)")
          ];
        }

        # Workspaces
        {
          _args = [
            "${mod} + 1"
            (lib.generators.mkLuaInline "hl.dsp.focus({ workspace = 1 })")
          ];
        }
        {
          _args = [
            "${mod} + 2"
            (lib.generators.mkLuaInline "hl.dsp.focus({ workspace = 2 })")
          ];
        }
        {
          _args = [
            "${mod} + 3"
            (lib.generators.mkLuaInline "hl.dsp.focus({ workspace = 3 })")
          ];
        }
        {
          _args = [
            "${mod} + 4"
            (lib.generators.mkLuaInline "hl.dsp.focus({ workspace = 4 })")
          ];
        }
        {
          _args = [
            "${mod} + 5"
            (lib.generators.mkLuaInline "hl.dsp.focus({ workspace = 5 })")
          ];
        }
        {
          _args = [
            "${mod} + 6"
            (lib.generators.mkLuaInline "hl.dsp.focus({ workspace = 6 })")
          ];
        }
        {
          _args = [
            "${mod} + 7"
            (lib.generators.mkLuaInline "hl.dsp.focus({ workspace = 7 })")
          ];
        }
        {
          _args = [
            "${mod} + 8"
            (lib.generators.mkLuaInline "hl.dsp.focus({ workspace = 8 })")
          ];
        }
        {
          _args = [
            "${mod} + 9"
            (lib.generators.mkLuaInline "hl.dsp.focus({ workspace = 9 })")
          ];
        }
        {
          _args = [
            "${mod} + 0"
            (lib.generators.mkLuaInline "hl.dsp.focus({ workspace = 10 })")
          ];
        }

        {
          _args = [
            "${mod} + SHIFT + 1"
            (lib.generators.mkLuaInline "hl.dsp.window.move({ workspace = 1, follow = true })")
          ];
        }
        {
          _args = [
            "${mod} + SHIFT + 2"
            (lib.generators.mkLuaInline "hl.dsp.window.move({ workspace = 2, follow = true })")
          ];
        }
        {
          _args = [
            "${mod} + SHIFT + 3"
            (lib.generators.mkLuaInline "hl.dsp.window.move({ workspace = 3, follow = true })")
          ];
        }
        {
          _args = [
            "${mod} + SHIFT + 4"
            (lib.generators.mkLuaInline "hl.dsp.window.move({ workspace = 4, follow = true })")
          ];
        }
        {
          _args = [
            "${mod} + SHIFT + 5"
            (lib.generators.mkLuaInline "hl.dsp.window.move({ workspace = 5, follow = true })")
          ];
        }
        {
          _args = [
            "${mod} + SHIFT + 6"
            (lib.generators.mkLuaInline "hl.dsp.window.move({ workspace = 6, follow = true })")
          ];
        }
        {
          _args = [
            "${mod} + SHIFT + 7"
            (lib.generators.mkLuaInline "hl.dsp.window.move({ workspace = 7, follow = true })")
          ];
        }
        {
          _args = [
            "${mod} + SHIFT + 8"
            (lib.generators.mkLuaInline "hl.dsp.window.move({ workspace = 8, follow = true })")
          ];
        }
        {
          _args = [
            "${mod} + SHIFT + 9"
            (lib.generators.mkLuaInline "hl.dsp.window.move({ workspace = 9, follow = true })")
          ];
        }
        {
          _args = [
            "${mod} + SHIFT + 0"
            (lib.generators.mkLuaInline "hl.dsp.window.move({ workspace = 10, follow = true })")
          ];
        }

        # Hyprland control
        {
          _args = [
            "${mod} + SHIFT + R"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("hyprctl reload")'')
          ];
        }
        {
          _args = [
            "${mod} + SHIFT + E"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("uwsm stop")'')
          ];
        }

        # Enter resize submap
        {
          _args = [
            "${mod} + R"
            (lib.generators.mkLuaInline ''hl.dsp.submap("resize")'')
          ];
        }

        # Brightness
        {
          _args = [
            "XF86MonBrightnessUp"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("brightnessctl set 15%+")'')
          ];
        }
        {
          _args = [
            "XF86MonBrightnessDown"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("brightnessctl set 15%-")'')
          ];
        }

        # Volume
        {
          _args = [
            "XF86AudioRaiseVolume"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("pactl set-sink-volume @DEFAULT_SINK@ +5%")'')
          ];
        }
        {
          _args = [
            "XF86AudioLowerVolume"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("pactl set-sink-volume @DEFAULT_SINK@ -5%")'')
          ];
        }
        {
          _args = [
            "XF86AudioMute"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("pactl set-sink-mute @DEFAULT_SINK@ toggle")'')
          ];
        }

        # Media
        {
          _args = [
            "XF86AudioPlay"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("playerctl play-pause")'')
          ];
        }
        {
          _args = [
            "XF86AudioStop"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("playerctl stop")'')
          ];
        }
        {
          _args = [
            "XF86AudioNext"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("playerctl next")'')
          ];
        }
        {
          _args = [
            "XF86AudioPrev"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("playerctl previous")'')
          ];
        }
      ];

      # was extraConfig — submaps are first-class in lua now
      define_submap = {
        _args = [
          "resize"
          (lib.generators.mkLuaInline ''
            function()
              hl.bind("h", hl.dsp.window.resize({ x = -20, y = 0, relative = true }), { repeating = true })
              hl.bind("l", hl.dsp.window.resize({ x = 20, y = 0, relative = true }), { repeating = true })
              hl.bind("k", hl.dsp.window.resize({ x = 0, y = -20, relative = true }), { repeating = true })
              hl.bind("j", hl.dsp.window.resize({ x = 0, y = 20, relative = true }), { repeating = true })
              hl.bind("return", hl.dsp.submap("reset"))
              hl.bind("escape", hl.dsp.submap("reset"))
            end
          '')
        ];
      };
    };

    plugins = [ ];
  };
}

