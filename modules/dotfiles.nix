{ ... }:
{
  homeManager.modules.common =
    {
      config,
      lib,
      osConfig,
      ...
    }:
    let
      is_wsl = osConfig.wsl.enable or false;
      mk_link = config.lib.file.mkOutOfStoreSymlink;
      dotfiles_dir = "${config.home.homeDirectory}/dotfiles";

      # Writable symlinks into the local dotfiles checkout.
      desktop_links = [
        "rofi"
        "waybar"
        "eww"
        "wallust"
        # Hokum rewrites its config when DND or the theme changes, so it needs a
        # writable out-of-store path like the wallust-generated files above.
        "hokum"
      ];
    in
    {
      xdg.configFile = lib.genAttrs (lib.optionals (!is_wsl) desktop_links) (name: {
        source = mk_link "${dotfiles_dir}/${name}";
      });
    };
}
