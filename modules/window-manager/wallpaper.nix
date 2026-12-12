{ ... }:
{
  homeManager.modules.desktop =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      dotfiles_dir = "${config.home.homeDirectory}/dotfiles";
      wallpaper_path = "${dotfiles_dir}/media/wallpapers/wallpaper.jpg";
    in
    {
      ############################################
      # HYPRPAPER
      ############################################
      services.hyprpaper.enable = true;

      # Generate hyprpaper.conf directly (v0.8.4 uses block syntax)
      xdg.configFile."hypr/hyprpaper.conf" = {
        text = ''
          ipc=on
          splash=false
          preload=${wallpaper_path}
          wallpaper {
            monitor=
            path=${wallpaper_path}
            fit_mode=cover
          }
        '';
      };

      # Use the same image for the desktop and the lock screen.
      programs.hyprlock.enable = true;
      home.file = {
        ".config/hypr/scripts/wallust-apply.sh" = {
          text = ''
            #!/usr/bin/env bash
            set -euo pipefail
            wallpaper="${wallpaper_path}"
            wallust -d ${lib.escapeShellArg "${dotfiles_dir}/wallust"} run "$wallpaper"
            hyprctl hyprpaper wallpaper ",$wallpaper" 2>/dev/null || true
            pkill -SIGUSR2 -x .waybar-wrapped 2>/dev/null || pkill -SIGUSR2 -x waybar 2>/dev/null || true
            hyprctl reload 2>/dev/null || true
          '';
          executable = true;
        };

        ".local/bin/set-wallpaper" = {
          text = ''
            #!/usr/bin/env bash
            set -euo pipefail
            if [ "$#" -ne 1 ]; then
              echo "usage: set-wallpaper /path/to/image" >&2
              exit 2
            fi
            install -m 0644 "$1" ${lib.escapeShellArg wallpaper_path}
            ~/.config/hypr/scripts/wallust-apply.sh
          '';
          executable = true;
        };

        ".config/hypr/hyprlock.conf".text = ''
          source = ~/.config/hypr/wallust-hyprlock.conf

          background {
            monitor =
            path = ${wallpaper_path}
            blur_passes = 3
            blur_size = 8
            vibrancy = 0.12
          }

          input-field {
            monitor =
            size = 320, 56
            outline_thickness = 2
            rounding = 8
            dots_size = 0.18
            dots_spacing = 0.32
            outer_color = $wallust_accent
            inner_color = $wallust_bg_clear
            font_color = $wallust_fg
            fade_on_empty = false
            placeholder_text = <span>    password</span>
            fail_text = <span>  authentication failed</span>
            fail_color = $wallust_fail
            position = 0, -70
            halign = center
            valign = center
          }

          label {
            monitor =
            text = cmd[update:1000] date +"%H:%M"
            color = $wallust_fg
            font_size = 72
            font_family = JetBrains Mono Nerd Font
            position = 0, 120
            halign = center
            valign = center
          }

          label {
            monitor =
            text = cmd[update:60000] date +"%A  ·  %d %B"
            color = $wallust_accent
            font_size = 16
            font_family = JetBrains Mono Nerd Font
            position = 0, 48
            halign = center
            valign = center
          }

          label {
            monitor =
            text =   Arthur
            color = $wallust_fg
            font_size = 14
            font_family = JetBrains Mono Nerd Font
            position = 0, -135
            halign = center
            valign = center
          }

          label {
            monitor =
            text = cmd[update:5000] ${pkgs.runtimeShell} -c 'printf "󰁹  %s%%" "$(${pkgs.coreutils}/bin/cat /sys/class/power_supply/BAT0/capacity 2>/dev/null || echo --)"'
            color = $wallust_fg
            font_size = 14
            font_family = JetBrains Mono Nerd Font
            position = -28, -24
            halign = right
            valign = top
          }
        '';
      };
    };
}
