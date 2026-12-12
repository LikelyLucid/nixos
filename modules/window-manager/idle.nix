{ ... }:
{
  homeManager.modules.desktop = {
    services.hypridle = {
      enable = true;
      settings = {
        general = {
          lock_cmd = "pidof hyprlock || hyprlock";
          before_sleep_cmd = "loginctl lock-session";
        };
        listener = [
          {
            timeout = 300;
            on-timeout = "loginctl lock-session";
          }
          {
            timeout = 330;
            on-timeout = "hyprctl dispatch dpms off";
            on-resume = "hyprctl dispatch dpms on";
          }
          {
            timeout = 600;
            on-timeout = "systemctl suspend";
          }
        ];
      };
    };

    home.file.".config/hypr/scripts/caffinate.sh" = {
      text = ''
        #!/usr/bin/env bash
        if systemctl --user is-active hypridle &>/dev/null; then
          systemctl --user stop hypridle
          notify-send "☕ Caffinate ON" "System will not lock or sleep"
        else
          systemctl --user start hypridle
          notify-send "☕ Caffinate OFF" "Normal idle behavior restored"
        fi
      '';
      executable = true;
    };
  };
}
