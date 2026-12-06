{ inputs, ... }:
{
  nixos.modules.desktop =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cua_driver_hermes = pkgs.writeShellScriptBin "cua-driver-hermes" ''
        # Hermes connects to the shared Cua Driver daemon so native Wayland
        # discovery and driver state are owned by one long-lived process.
        if [ "''${1:-}" = "mcp" ]; then
          shift
          exec ${pkgs.cua-driver}/bin/cua-driver mcp \
            --socket /home/lucid/.cache/cua-driver/cua-driver.sock "$@"
        fi
        exec ${pkgs.cua-driver}/bin/cua-driver "$@"
      '';

      # Upstream desktop.nix hardcodes a stale electron-headers hash. Our
      # pinned nixpkgs ships Electron 43.6.0 whose headers tarball has a
      # different hash. Override only that URL: changing every fetchurl in the
      # desktop package would corrupt unrelated source downloads.
      hermes_pkgs = pkgs.extend (
        _final: prev: {
          fetchurl =
            args:
            prev.fetchurl (
              args
              //
                lib.optionalAttrs
                  (
                    (args.url or null)
                    == "https://artifacts.electronjs.org/headers/dist/v43.6.0/node-v43.6.0-headers.tar.gz"
                  )
                  {
                    sha256 = "sha256-xDgc5PpkcLpWHnlqVcjBD3SxJKtkUoSGLnJaSSrxJtI=";
                  }
            );
        }
      );

      # Upstream patches patchelf because 0.19.2 corrupts rewritten executables
      # (NixOS/patchelf#674), and that patch is written against the 0.19.2
      # tree. Our nixpkgs pins patchelf 0.15.2, where it no longer applies, so
      # build the patched 0.19.2 for hermes only. Do not put this in an
      # overlay: patchelf is part of stdenv, and overriding it there drags the
      # whole bootstrap chain along.
      hermes_patchelf = pkgs.patchelf.overrideAttrs rec {
        version = "0.19.2";
        src = pkgs.fetchurl {
          url = "https://github.com/NixOS/patchelf/releases/download/${version}/patchelf-${version}.tar.bz2";
          hash = "sha256-1K2aTlxongkRnOLzCpSw6LT5jHhZASPqIWZeNMaSiAE=";
        };
      };

      # The prebuilt pm binaries (node, pnpm, ffmpeg, uv, ...) are the only
      # consumers of that patched patchelf, so hand them the 0.19.2 base.
      # Everything else keeps the system patchelf.
      hermes_pm_packages = pkgs.callPackage "${inputs.hermes-agent}/nix/pm-packages.nix" {
        patchelf = hermes_patchelf;
      };

      # The NixOS module defaults to the flake's `default` package, which is
      # built with the flake's own pmPackages; hand it the fixed set instead.
      hermes_agent = inputs.hermes-agent.packages.${pkgs.system}.default.override {
        pmPackages = hermes_pm_packages;
      };

      # The desktop's frontend builds with its own hermesNpmLib, which the
      # flake wired from the unfixed pmPackages; take the one from the fixed
      # agent package instead.
      hermes_desktop = inputs.hermes-agent.packages.${pkgs.system}.desktop.override {
        pkgs = hermes_pkgs;
        hermesAgent = hermes_agent;
        inherit (hermes_agent) hermesNpmLib;
      };

      hermes_home = "${config.services.hermes-agent.stateDir}/.hermes";
      hermes_env_snapshot = "/run/hermes-agent-env-before-activation";
      hermes_env_manifest = "${hermes_home}/.env-nix-managed-keys";
      hermes_env_merge = pkgs.writeText "hermes-env-merge.py" (
        builtins.readFile ../../scripts/merge_hermes_env.py
      );
    in
    {
      imports = [ inputs.hermes-agent.nixosModules.default ];

      environment.systemPackages = [
        cua_driver_hermes
        hermes_desktop
      ];

      sops.secrets.hermes-env = {
        owner = "lucid";
        group = "users";
      };

      # Hermes may have been initialized by an older service user. Normalize
      # the existing state tree before the gateway starts as lucid.
      systemd.tmpfiles.rules = [
        "Z /var/lib/hermes/.hermes - lucid users -"
      ];

      services.hermes-agent = {
        enable = true;
        package = hermes_agent;
        addToSystemPackages = true;
        user = "lucid";
        group = "users";
        createUser = false;
        extraPackages = [ pkgs.cua-driver ];
        environmentFiles = [ config.sops.secrets.hermes-env.path ];
        mcpServers.computer-use-linux = {
          command = "${pkgs.cua-driver}/bin/cua-driver";
          args = [
            "mcp"
            "--socket"
            "/home/lucid/.cache/cua-driver/cua-driver.sock"
          ];
          env = {
            CUA_DRIVER_RS_ENABLE_WAYLAND = "1";
            DBUS_SESSION_BUS_ADDRESS = "unix:path=/run/user/1000/bus";
            WAYLAND_DISPLAY = "wayland-1";
            XDG_RUNTIME_DIR = "/run/user/1000";
          };
        };
      };

      # Keep the user config writable. The upstream activation script deep-merges
      # declarative settings into it, so rebuilds preserve all other user choices.
      system.activationScripts.hermes-agent-user-config = lib.stringAfter [ "hermes-agent-setup" ] ''
        rm -f /var/lib/hermes/.hermes/.managed
      '';

      # The upstream setup script recreates .env from environmentFiles. Snapshot
      # the current file first, then carry forward keys not managed by Nix.
      # Nix-declared keys win, and the manifest prevents removed Nix keys from
      # being mistaken for user-managed values on later activations.
      system.activationScripts.hermes-agent-env-snapshot = ''
        rm -f "${hermes_env_snapshot}"
        if [ -f "${hermes_home}/.env" ]; then
          install -m 0600 -o root -g root "${hermes_home}/.env" "${hermes_env_snapshot}"
        fi
      '';
      system.activationScripts.hermes-agent-setup.deps = [ "hermes-agent-env-snapshot" ];

      system.activationScripts.hermes-agent-env-merge = lib.stringAfter [ "hermes-agent-user-config" ] ''
        if [ -f "${hermes_home}/.env" ]; then
          ${pkgs.python3}/bin/python3 "${hermes_env_merge}" \
            "${hermes_home}/.env" "${hermes_env_snapshot}" "${hermes_env_manifest}"
        fi
        rm -f "${hermes_env_snapshot}"
      '';

      systemd.services.hermes-agent.environment = {
        CUA_DRIVER_RS_ENABLE_WAYLAND = "1";
        DBUS_SESSION_BUS_ADDRESS = "unix:path=/run/user/1000/bus";
        HERMES_CUA_DRIVER_CMD = "${cua_driver_hermes}/bin/cua-driver-hermes";
        WAYLAND_DISPLAY = "wayland-1";
        XDG_RUNTIME_DIR = "/run/user/1000";
        HERMES_MANAGED = lib.mkForce "false";
      };

      systemd.services.hermes-agent.serviceConfig.UnsetEnvironment = [ "DISPLAY" ];

      environment.sessionVariables.HERMES_CUA_DRIVER_CMD = "${cua_driver_hermes}/bin/cua-driver-hermes";
    };

  homeManager.modules.desktop =
    { pkgs, ... }:
    {
      systemd.user.services.cua-driver = {
        Unit = {
          Description = "Cua Driver Wayland daemon";
          PartOf = [ "graphical-session.target" ];
          After = [ "graphical-session.target" ];
        };
        Service = {
          ExecStartPre = "${pkgs.coreutils}/bin/mkdir -p /home/lucid/.cache/cua-driver";
          ExecStart = "${pkgs.cua-driver}/bin/cua-driver serve --socket /home/lucid/.cache/cua-driver/cua-driver.sock --no-overlay";
          Environment = [
            "CUA_DRIVER_RS_ENABLE_WAYLAND=1"
            "DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus"
            "WAYLAND_DISPLAY=wayland-1"
            "XDG_RUNTIME_DIR=/run/user/1000"
          ];
          UnsetEnvironment = [ "DISPLAY" ];
          Restart = "on-failure";
          RestartSec = 2;
        };
        Install.WantedBy = [ "graphical-session.target" ];
      };
    };
}
