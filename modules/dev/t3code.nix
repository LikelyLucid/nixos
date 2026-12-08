{ inputs, ... }:
{
  nixos.modules.desktop =
    { config, pkgs, ... }:
    let
      flake = config.programs.nh.flake;
      nh = pkgs.writeShellScriptBin "nh" ''
        if [[ $# == 3 && $1 == os && $2 == switch && ( $3 == --update || $3 == -u ) ]] &&
          [[ "''${NH_OS_FLAKE:-''${NH_FLAKE:-}}" == ${pkgs.lib.escapeShellArg flake} ]] &&
          [[ -z "''${NH_FILE:-}" ]]; then
          (
            export PATH=${
              pkgs.lib.makeBinPath [
                pkgs.curl
                pkgs.python3
              ]
            }:"$PATH"
            ${pkgs.bash}/bin/bash ${pkgs.lib.escapeShellArg "${flake}/scripts/update-t3code.sh"}
          ) || exit "$?"
        fi
        exec ${pkgs.nh}/bin/nh "$@"
      '';
    in
    {
      programs.nh.package = pkgs.symlinkJoin {
        name = pkgs.nh.name;
        paths = [
          nh
          pkgs.nh
        ];
        inherit (pkgs.nh) meta;
      };
    };

  homeManager.modules.desktop =
    { pkgs, ... }:
    {
      home.packages = [
        (pkgs.callPackage "${inputs.t3code}/nix/package.nix" {
          release = builtins.fromJSON (builtins.readFile ./t3code-nightly.json);
        })
      ];
    };
}
