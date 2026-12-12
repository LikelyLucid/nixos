{ ... }:
{
  homeManager.modules.desktop =
    { config, ... }:
    {
      ############################################
      # KDE CONNECT (desktop only)
      ############################################
      services.kdeconnect = {
        enable = true;
        indicator = true;
      };

      xdg.configFile."kdeconnect/4f91b463981d4e788fe49fb277df446e/kdeconnect_share/config" = {
        force = true;
        text = ''
          [General]
          incoming_path=${config.home.homeDirectory}/Desktop
        '';
      };
    };
}
