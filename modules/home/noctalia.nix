{ config, ... }:
# Noctalia — notification daemon / status bar / idle lock all in one.
{
  programs.noctalia = {
    enable = true;

    # Noctalia's systemd user service (module option, not a settings.toml key).
    systemd.enable = true;

    settings = {
      audio.enable_sounds = true;

      bar = {
        order = [ "default" ];
        default = {
          border = "primary";
          capsule = true;
          capsule_radius = 10;
          capsule_thickness = 1.0;
          center = [ "clock" "media" ];
          end = [ "tray" "notifications" "clipboard" "network" "bluetooth" "volume" "battery" "control-center" "session" ];
          margin_edge = 0;
          margin_ends = 0;
          radius = 8;
          shadow = false;
          start = [ "launcher" "workspaces" "bar" ];
          thickness = 25;
        };
      };

      control_center.shortcuts = [
        { type = "wifi"; }
        { type = "bluetooth"; }
        { type = "caffeine"; }
        { type = "nightlight"; }
        { type = "notification"; }
      ];

      desktop_widgets.enabled = false;
      location.address = "Flagstaff, AZ";

      # Lock screen out - no duplicate monitor blocks needed while disabled.
      lockscreen_widgets = {
        enabled = false;
        schema_version = 2;
      };

      notification = {
        # Noctalia's own daemon is off; `mako` handles notifications.
        enable_daemon = false;
        layer = "overlay";
      };

      plugins.enabled = [ "noctalia/timer" ];

      shell = {
        avatar_path = "${config.home.homeDirectory}/Pictures/ILMC/delete.png";
        polkit_agent = true;
        panel.shadow = false;
      };

      widget = {
        audio_visualizer = {
          bands = 10;
          color_2 = "tertiary";
          mirrored = false;
          scale = 1.2;
          width = 17;
        };
        bar = {
          show_idle_on_horizontal = false;
          type = "noctalia/timer:bar";
        };
        brightness = {
          color = "secondary";
          show_label = false;
        };
        workspaces = {
          minimal = true;
          occupied_color = "tertiary";
        };
      };

      launch_apps_as_systemd_services = true;
    };
  };
}