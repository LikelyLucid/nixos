{ ... }:
{
  homeManager.modules.desktop =
    { lib, ... }:
    let
      text_types = [
        "application/json"
        "application/toml"
        "application/x-shellscript"
        "application/x-yaml"
        "text/markdown"
        "text/plain"
        "text/x-markdown"
        "text/x-c"
        "text/x-c++"
        "text/x-go"
        "text/x-lua"
        "text/x-nix"
        "text/x-python"
        "text/x-rust"
      ];
      archive_types = [
        "application/gzip"
        "application/vnd.rar"
        "application/x-7z-compressed"
        "application/x-bzip2"
        "application/x-compressed-tar"
        "application/x-tar"
        "application/x-xz"
        "application/zstd"
        "application/zip"
      ];
    in
    {
      ############################################
      # NEMO FILE MANAGER (riced with wallust)
      ############################################
      dconf.settings = {
        "org/nemo/preferences" = {
          default-folder-viewer = "icon-view";
          show-location-entry = true;
          enable-delete = true;
          date-format = "locale";
        };
        "org/nemo/icon-view" = {
          default-zoom-level = "standard";
        };
        "org/nemo/window-state" = {
          start-with-sidebar = true;
          geometry = "1200x800+100+100";
        };
      };

      # Nemo as default file manager; terminal Neovim for text-like files.
      xdg.desktopEntries.nvim = {
        name = "Neovim";
        genericName = "Text Editor";
        exec = "ghostty -e nvim %F";
        terminal = false;
        mimeType = text_types;
        categories = [
          "Development"
          "TextEditor"
        ];
      };

      xdg.mimeApps = {
        enable = true;
        defaultApplications = {
          "inode/directory" = "nemo.desktop";
        }
        // lib.genAttrs text_types (_: "nvim.desktop")
        // lib.genAttrs archive_types (_: "org.gnome.FileRoller.desktop");
      };
    };
}
