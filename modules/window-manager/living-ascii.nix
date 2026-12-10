{ ... }:
{
  nixos.modules.artsxps.home-manager.users.lucid =
    { lib, pkgs, ... }:
    let
      assets = ./living-ascii;
      theme = pkgs.writeShellApplication {
        name = "living-ascii-theme";
        runtimeInputs = [
          pkgs.hyprland
          pkgs.systemd
        ];
        text = ''exec ${pkgs.python3}/bin/python3 ${assets}/theme.py "$@" ${assets}'';
      };
    in
    {
      # Apply the normal Wallust colors first so the service can restore them.
      home.file.".config/hypr/scripts/wallust-apply.sh".text = lib.mkAfter ''
        if [[ ''${1:-} == --startup ]]; then
          systemctl --user start living-ascii-wallpaper.service
        elif systemctl --user is-active --quiet living-ascii-wallpaper.service; then
          systemctl --user stop living-ascii-wallpaper.service
        fi
      '';

      systemd.user.services.living-ascii-wallpaper = {
        Unit = {
          Description = "Living ASCII wallpaper on the ViewSonic";
          PartOf = [ "graphical-session.target" ];
          After = [
            "graphical-session.target"
            "hyprpaper.service"
            "runebar-artsxps.service"
          ];
        };
        Service = {
          RuntimeDirectory = "living-ascii-wallpaper";
          Environment = "LIBVA_DRIVERS_PATH=/run/opengl-driver/lib/dri";
          ExecCondition = "${pkgs.bash}/bin/bash -c '${pkgs.hyprland}/bin/hyprctl -j monitors | ${pkgs.jq}/bin/jq -e \"any(.[]; .name == \\\"DP-2\\\")\"'";
          ExecStartPre = "${theme}/bin/living-ascii-theme apply";
          ExecStart = "${pkgs.mpvpaper}/bin/mpvpaper -p -a full -l bottom -o 'no-config no-audio loop-file=inf hwdec=vaapi cache=no' DP-2 ${assets}/grass-ascii.mp4";
          ExecStopPost = "${theme}/bin/living-ascii-theme restore";
        };
      };
    };
}
