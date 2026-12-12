{ ... }:
{
  homeManager.modules.desktop =
    { config, pkgs, ... }:
    {
      ############################################
      # SYNCTHING (desktop only)
      ############################################
      services.syncthing = {
        enable = true;
        package = pkgs.syncthing;
        guiAddress = "127.0.0.1:8384";
        overrideDevices = true;
        overrideFolders = true;
        settings = {
          devices = {
            lucid-server = {
              id = "6XWWGNN-R7HBLRL-CHGQSTV-BYLYWXP-YTIXXLG-EEXRZLN-2EDHEAF-JSRIDAP";
              name = "lucid-server";
            };
            bigboy = {
              id = "XHF4Y4B-QZM2XII-R7W5IG2-DXGQONP-DHPYDJH-OEGHNVR-7S6MXIL-R5LFQAY";
              name = "bigboy";
            };
          };
          folders."Vault-V2" = {
            id = "Vault-V2";
            path = "${config.home.homeDirectory}/Documents/Vault";
            label = "Vault-V2 - Obsidian";
            devices = [ "lucid-server" ];
            versioning = {
              type = "simple";
              params.keep = 10;
            };
          };
          gui.theme = "black";
        };
      };
    };
}
