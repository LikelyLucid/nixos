{ ... }:
{
  homeManager.modules.desktop =
    { pkgs, ... }:
    {
      ############################################
      # DESKTOP PACKAGES
      ############################################
      home.packages = with pkgs; [
        # Desktop Linux GUI packages
        cua-driver # Native Wayland computer-use MCP
        noto-fonts
        noto-fonts-cjk-sans
        usbutils
        cava
        hyprpaper
        (nemo-with-extensions.override {
          extensions = [
            nemo-preview
            nemo-seahorse
          ];
        })
        file-roller
        libnotify
        pavucontrol
        rofi
        (spotify-player.override { withAudioBackend = "pulseaudio"; })
        wallust
        waybar
        eww
        pkgs.hyprland-canvas
        beeper
      ];
    };
}
