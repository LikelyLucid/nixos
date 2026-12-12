{ ... }:
{
  homeManager.modules.desktop =
    { config, ... }:
    {
      ############################################
      # HYPRLAND SESSION HELPERS
      ############################################
      xdg.configFile."hypr/hyprland.conf".text = ''
        # Managed by Home Manager. Hyprland 0.55+ uses hyprland.lua.
      '';

      # Keep the text mergeable so features such as Hex can append bindings.
      xdg.configFile."hypr/hyprland.lua".text =
        builtins.replaceStrings [ "@homeDirectory@" ] [ config.home.homeDirectory ]
          (builtins.readFile ./hyprland.lua);

      home.file = {
        ".config/hypr/scripts/cheatsheet.sh" = {
          text = ''
            #!/usr/bin/env bash
            notify-send -t 20000 "Hyprland Keybinds" "$(cat ~/.config/hypr/keybinds.txt)"
          '';
          executable = true;
        };

        ".config/hypr/keybinds.txt".text = ''
          HYPRLAND KEYBINDS (Corne 40%)
          ==============================

          FOCUS:
            Super + h/j/k/l        focus left/down/up/right

          WORKSPACES:
            Super + ,              previous workspace
            Super + .              next workspace
            Super Shift + ,        move window to prev workspace
            Super Shift + .        move window to next workspace

          WINDOW OPS:
            Super Shift + h/j/k/l  move window in direction
            Super + B              resize mode (hjkl to resize, ESC/Enter to exit)
            Super + T              toggle split layout
            Super + V              toggle floating
            Super + C              close window

          LAUNCH:
            Super + Q    terminal        Super + E    file manager
            Super + F    file search     Super + R    app launcher
            Super + X    control center  Super + S    scratchpad
            Super + N    notification settings
            Super Shift + N              toggle night light
            Super + /    show this cheatsheet

          CANVAS:
            Super Shift + LMB        pan canvas
            Super Shift + Left/Right  navigate to prev/next window
            Super Shift + C           toggle canvas floating mode
            Super Shift + G           invert pan direction

          SYSTEM:
            Super + M    exit Hyprland

        '';
      };
    };
}
