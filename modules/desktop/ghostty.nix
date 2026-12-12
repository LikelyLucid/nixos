{ ... }:
{
  homeManager.modules.desktop =
    { config, ... }:
    {
      ############################################
      # GHOSTTY TERMINAL (with wallust colors)
      ############################################
      programs.ghostty.enable = true;
      home.file.".config/ghostty/config" = {
        text = ''
          # Font
          font-family = JetBrains Mono Nerd Font
          font-size = 12

          # Window
          background-opacity = 0.9
          window-padding-x = 10
          window-padding-y = 10

          # Clipboard
          clipboard-read = allow
          clipboard-write = allow

          # Shell integration
          shell-integration = zsh

          # Wallust colors (auto-generated from wallpaper)
          config-file = ${config.home.homeDirectory}/.config/ghostty/colors.conf
        '';
      };

      # Note: wallust templates/config come from dotfiles
      # Add ghostty template to your dotfiles wallust/templates/ folder manually
    };
}
