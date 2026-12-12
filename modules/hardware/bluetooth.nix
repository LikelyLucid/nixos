{ ... }:
{
  homeManager.modules.desktop =
    { lib, ... }:
    let
      auto_connect = [
        "3C:B0:ED:50:85:8A"
        "9C:FB:77:8A:67:D0"
        "EE:43:49:E1:10:8A"
        "24:11:53:F5:C8:DB"
      ];
    in
    {
      services.blueman-applet.enable = true;
      dconf.settings = {
        "org/blueman/general" = {
          # Keep Bluetooth auto-connect behavior without connection popups.
          plugin-list = [
            "!ConnectionNotifier"
            "NetUsage"
          ];
        };
        "org/blueman/plugins/autoconnect".services = map (
          address:
          lib.hm.gvariant.mkTuple [
            address
            "00000000-0000-0000-0000-000000000000"
          ]
        ) auto_connect;
      };
    };
}
