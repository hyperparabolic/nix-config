{
  flake.modules.homeManager.desktop = {
    config,
    lib,
    ...
  }: {
    programs.noctalia = {
      enable = true;
      systemd.enable = true;

      settings = {
        shell = {
          font_family = "FiraCode Nerd Font";
          setup_wizard_enabled = false;
          # cliphist owns the wayland data-control seat
          clipboard_enabled = false;
        };

        theme = {
          mode = "dark";
          source = "builtin";
          builtin = "Catppuccin";
          # stylix themes applications
          templates = {
            enable_builtin_templates = false;
            enable_community_templates = false;
          };
        };

        # hyprpaper and hyprlock
        wallpaper.enabled = false;
        lockscreen.enabled = false;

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
          # a dismissed or activated toast leaves the control center history too
          keep_dismissed_in_history = false;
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
            start = ["workspaces"];
            center = [];
            end = ["battery" "clock" "notifications" "tray" "control-center"];
          };
        };
        widget = {
          battery.show_label = false;
          clock.format = "{:%I:%M %p %b %e}";
          workspaces.show_labels = false;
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
