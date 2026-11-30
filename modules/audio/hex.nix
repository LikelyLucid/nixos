{ inputs, ... }:
{
  nixos.modules.desktop =
    { ... }:
    {
      imports = [ inputs.hex.nixosModules.hex ];
      programs.hex.enable = true;
    };

  homeManager.modules.desktop =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      hex_dictation_hotkey = "CTRL + SHIFT + SPACE";
      hex_paste_last_hotkey = "CTRL + ALT + V";
      hex_annotate_hotkey = "F9";
      hex_dictation_label =
        builtins.replaceStrings [ "CTRL" "SHIFT" ] [ "Ctrl" "Shift" ]
          hex_dictation_hotkey;
      hex_paste_last_label =
        builtins.replaceStrings [ "CTRL" "ALT" ] [ "Ctrl" "Alt" ]
          hex_paste_last_hotkey;

      # xdg-desktop-portal-hyprland opens a screen-selection window before a
      # shared capture. Annotate should start on the key press instead, so the
      # portal asks this script, which answers with the focused monitor.
      # Other requesters (browsers, screenshots) still get the real picker.
      hex_capture_picker = pkgs.writeShellApplication {
        name = "hex-capture-picker";
        runtimeInputs = [
          pkgs.coreutils
          pkgs.hyprland
          pkgs.jq
          config.programs.hex.package
        ];
        text = builtins.readFile ./hex-capture-picker.sh;
      };
    in
    {
      imports = [ inputs.hex.homeManagerModules.hex ];
      programs.hex = {
        enable = true;
        autostart = true;
        # Annotate: F9 records the screen while you draw and talk, writes the
        # capture bundle, and transcribes the narration with the local model.
        # Keys keep their literal dots, as `hex settings list` names them;
        # an unquoted `capture.enabled` would nest and `settings apply` rejects it.
        settings = {
          "capture.enabled" = true;
          "capture.hotkey" = "f9";
          "capture.transcriber" = "parakeet";
          "capture.media_days" = 7;
          "capture.bundle_days" = 30;
          "capture.show_overlays_in_recordings" = false;
          "labs.copy_capture_zip" = true;
          "labs.skip_pauses" = true;
          "labs.filler_words" = true;
        };
      };

      # The portal's own picker is a separate window that blocks the capture
      # until it is answered; replace it so nothing asks.
      xdg.configFile."hypr/xdph.conf".text = ''
        # Answer the share picker from a script instead of its window.
        screencopy:custom_picker_binary = ${hex_capture_picker}/bin/hex-capture-picker
        # Pre-check "allow a restore token" for any picker that still opens.
        screencopy:allow_token_by_default = 1
      '';

      # Keep the shortcuts alongside Hex; mkAfter appends them to the generated
      # Hyprland Lua configuration without hard-coding them in that feature.
      # Hyprland delivers the press and the release to the named shortcut, so
      # F9 starts a capture, holding it draws, and a second tap finishes.
      xdg.configFile."hypr/hyprland.lua".text = lib.mkAfter ''
        hl.bind(${builtins.toJSON hex_dictation_hotkey}, hl.dsp.global("anomaly.hex:dictation"))
        hl.bind(${builtins.toJSON hex_paste_last_hotkey}, hl.dsp.global("anomaly.hex:paste-last"))
        hl.bind(${builtins.toJSON hex_annotate_hotkey}, hl.dsp.global("anomaly.hex:capture"))
      '';

      home.file.".config/hypr/keybinds.txt".text = lib.mkAfter ''

        DICTATION:
          ${hex_dictation_label}  hold to dictate; release to transcribe
          ${hex_paste_last_label}      paste the last dictation again

        ANNOTATE:
          ${hex_annotate_hotkey}                    record the screen and narrate; hold to draw, tap again to finish
      '';
    };
}
