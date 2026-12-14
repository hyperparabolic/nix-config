{
  flake.modules.homeManager.desktop = {
    config,
    lib,
    pkgs,
    ...
  }: {
    stylix.targets.noctalia-shell.enable = true;

    programs.noctalia = {
      enable = true;
      systemd.enable = true;

      settings = {
        shell = {
          font_family = "FiraCode Nerd Font";
          setup_wizard_enabled = false;
          telemetry_enabled = false;
          # cliphist owns the wayland data-control seat
          clipboard_enabled = false;

          panel = {
            control_center_placement = "floating";
            control_center_position = "top_right";
            transparency_mode = "glass";
          };
        };

        theme = {
          # stylix themes applications
          templates = {
            enable_builtin_templates = false;
            enable_community_templates = false;
          };
        };

        desktop_widgets.enabled = false;
        lockscreen.enabled = false;
        system.monitor.enabled = false;
        wallpaper.enabled = false;

        location = {
          latitude = 41.88;
          longitude = -87.62;
        };
        nightlight = {
          enabled = true;
          temperature_day = 6500;
          temperature_night = 4000;
        };

        weather = {
          enabled = true;
          unit = "imperial";
        };

        notification = {
          follow_focused_output = true;
          keep_dismissed_in_history = false;
          background_opacity = 0.6;
          offset_y = 15;
          position = "top_center";
        };

        osd = {
          background_opacity = 0.6;
          offset_y = 15;
        };

        audio = {
          enable_notification_sounds = false;
        };

        bar = {
          order = ["default"];
          default = {
            position = "top";
            margin_ends = 15;
            margin_edge = 5;
            padding = 0;
            background_opacity = 0.0;
            compositor_blur = false;
            hover_highlight = false;
            show_tooltip = false;
            widget_spacing = 10;

            start = ["group:gstart"];
            center = ["group:gcenter"];
            end = ["group:gend"];
            capsule_group = [
              {
                id = "gstart";
                members = ["workspaces"];
                opacity = 0.6;
                padding = 14;
                radius = 25;
              }
              {
                id = "gcenter";
                members = ["clock"];
                opacity = 0.6;
                padding = 14;
                radius = 25;
              }
              {
                id = "gend";
                members = ["privacy" "battery" "notifications" "tray" "control-center"];
                opacity = 0.6;
                padding = 14;
                radius = 25;
              }
            ];
          };
        };
        widget = {
          clock.format = "{:%I:%M %p %b %e}";
          control-center = {
            custom_image = "${pkgs.nixos-icons}/share/icons/hicolor/scalable/apps/nix-snowflake.svg";
            custom_image_colorize = true;
          };
          privacy.hide_inactive = true;
          workspaces = {
            change_color_on_hover = false;
            inactive_pill_size = 1.6;
            show_labels = false;
          };
        };

        plugins = {
          enabled = ["hyperparabolic/yubikey-touch"];
          auto_update = "none";
          source = [
            {
              name = "hyperparabolic";
              kind = "path";
              location = "${./plugins}";
              enabled = true;
            }
          ];
        };
      };
    };

    # disable caffiene at 2AM, I forget to turn it off sometimes
    systemd.user = {
      services.caffeine-off = {
        Unit.Description = "Release Noctalia caffeine";
        Service = {
          Type = "oneshot";
          ExecStart = "${lib.getExe config.programs.noctalia.package} msg caffeine-disable";
        };
      };
      timers.caffeine-off = {
        Unit = {
          Description = "Release Noctalia caffeine at 02:00";
          PartOf = ["graphical-session.target"];
        };
        Timer.OnCalendar = "*-*-* 02:00:00";
        Install.WantedBy = ["graphical-session.target"];
      };
    };

    home.persistence."/persist".directories = [".local/state/noctalia"];

    wayland.windowManager.hyprland.extraLuaFiles = {
      noctalia = ./noctalia.lua;
    };
  };
}
