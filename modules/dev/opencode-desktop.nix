{ ... }:
{
  homeManager.modules.desktop =
    { pkgs, ... }:
    let
      pname = "opencode-rune";
      version = "0.0.0-dev-544";
      contents = pkgs.appimageTools.extract {
        inherit pname version;
        src = pkgs.fetchurl {
          url = "https://anoma.ly/release/opencode/files/bc238164d8f3142576577ea96154081a3c102321e8c49269bcee3511d2393bf9/OpenCode-Rune-${version}-linux-x64.AppImage";
          hash = "sha256-vCOBZNjzFCV2V36pYVQIGjwQIyHoxJJpvO41EdI5O/k=";
        };
      };
      opencode_rune = pkgs.appimageTools.wrapAppImage {
        inherit pname version contents;
        extraInstallCommands = ''
          mkdir -p $out/share
          cp -r ${contents}/usr/share/{applications,icons} $out/share/
        '';
      };
    in
    {
      home.packages = [ opencode_rune ];
    };
}
