{ ... }:
{
  homeManager.modules.desktop =
    { lib, ... }:
    let
      item = label: command: { inherit label command; };
      after_rofi = command: "pkill -x rofi 2>/dev/null; (${command}) &";

      # The order here is the order shown by Super + X.
      items = [
        (item "File Search" "fsearch")
        (item "Network" "nm-connection-editor")
        (item "Wi-Fi Quick Connect" (after_rofi "networkmanager_dmenu"))
        (item "Bluetooth" "blueman-manager")
        (item "Bluetooth Quick Connect" (after_rofi "rofi-bluetooth"))
        (item "Audio" "pavucontrol")
        (item "Displays" "nwg-displays")
        (item "Power Mode" "power-profile-menu")
        (item "Power & Battery" "power-profile-details")
        (item "Tailscale Route" "tailscale-route-menu")
        (item "Printers" "system-config-printer")
        (item "Storage" "gnome-disks")
        (item "Disk Usage" "baobab")
        (item "System Monitor" "resources")
        (item "Passwords & Keys" "seahorse")
        (item "Night Light" "night-light-toggle")
        (item "Dark / Light Theme" "desktop-theme-toggle")
        (item "Screenshot Area" (after_rofi ''grim -g "$(slurp)" - | swappy -f -''))
        (item "Screenshot Full Screen" (after_rofi "grim - | swappy -f -"))
        (item "Clipboard" (
          after_rofi "cliphist list | rofi -dmenu -p Clipboard | cliphist decode | wl-copy"
        ))
        (item "Notifications" "hokum")
        (item "Do Not Disturb" "hokum dnd toggle >/dev/null")
        (item "Lock" "hyprlock")
        (item "Sleep" "systemctl suspend")
        (item "Log Out" "hyprctl dispatch exit")
        (item "Restart" "systemctl reboot")
        (item "Shut Down" "systemctl poweroff")
      ];

      labels = map (entry: entry.label) items;
      cases = lib.concatMapStringsSep "\n    " (
        entry: "${lib.escapeShellArg entry.label}) ${entry.command} ;;"
      ) items;
    in
    {
      assertions = [
        {
          assertion = lib.allUnique labels;
          message = "Each Rofi system menu item needs a unique label.";
        }
      ];

      # Rofi system mode script (switched via Ctrl+Tab inside rofi)
      home.file.".config/hypr/scripts/rofi-system.sh" = {
        executable = true;
        text = ''
          #!/usr/bin/env bash
          if [ -n "$1" ]; then
            case "$1" in
              ${cases}
            esac
          else
            printf '%s\n' ${lib.escapeShellArgs labels}
          fi
        '';
      };
    };
}
