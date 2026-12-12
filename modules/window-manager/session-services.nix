{ ... }:
{
  homeManager.modules.desktop =
    { config, pkgs, ... }:
    {
      services.network-manager-applet.enable = true;
      services.hyprpolkitagent.enable = true;
      services.cliphist.enable = true;
      services.playerctld.enable = true;

      systemd.user.services.waybar = {
        Unit = {
          Description = "Waybar status bar";
          PartOf = [ config.wayland.systemd.target ];
          After = [ config.wayland.systemd.target ];
        };
        Service = {
          ExecStart = "${pkgs.waybar}/bin/waybar";
          ExecReload = "${pkgs.coreutils}/bin/kill -SIGUSR2 $MAINPID";
          Restart = "on-failure";
        };
        Install.WantedBy = [ config.wayland.systemd.target ];
      };

      systemd.user.services.hyprland-canvas = {
        Unit = {
          Description = "Hyprland infinite canvas daemon";
          PartOf = [ "graphical-session.target" ];
          After = [ "graphical-session.target" ];
        };
        Service = {
          ExecStart = "${pkgs.hyprland-canvas}/bin/canvasd";
          Restart = "on-failure";
          RestartSec = 2;
        };
        Install.WantedBy = [ "graphical-session.target" ];
      };
    };
}
