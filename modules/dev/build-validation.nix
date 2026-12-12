{ ... }:
{
  perSystem =
    { lib, pkgs, ... }:
    let
      validation_tools = with pkgs; [
        nix
        nixfmt
        statix
        deadnix
        python3
      ];
    in
    {
      formatter = pkgs.nixfmt-tree;
      devShells.validation = pkgs.mkShellNoCC {
        packages = validation_tools;
      };

      checks.repository =
        pkgs.runCommand "repository-static-checks"
          {
            nativeBuildInputs = validation_tools;
            NIX_REMOTE = "dummy://";
            src = lib.fileset.toSource {
              root = ../..;
              fileset = lib.fileset.unions [
                (lib.fileset.fileFilter (file: file.hasExt "nix") ../..)
                ../../dendritic-policy.json
                ../../scripts/check-dendritic.py
                ../../statix.toml
              ];
            };
          }
          ''
            cd "$src"
            find . -type f -name '*.nix' -print0 | xargs -0 nixfmt --check
            python3 scripts/check-dendritic.py .
            statix check .
            deadnix --fail .
            touch "$out"
          '';
    };
}
