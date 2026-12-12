{ ... }:
{
  homeManager.modules.desktop =
    { lib, pkgs, ... }:
    let
      image_types = [
        "image/apng"
        "image/avif"
        "image/bmp"
        "image/gif"
        "image/heic"
        "image/jpeg"
        "image/jxl"
        "image/png"
        "image/qoi"
        "image/svg+xml"
        "image/tiff"
        "image/vnd.microsoft.icon"
        "image/webp"
        "image/x-exr"
        "image/x-tga"
      ];

      video_types = [
        "application/mxf"
        "application/ogg"
        "application/x-flash-video"
        "application/x-matroska"
        "video/3gpp"
        "video/3gpp2"
        "video/mp2t"
        "video/mp4"
        "video/mpeg"
        "video/ogg"
        "video/quicktime"
        "video/webm"
        "video/x-flv"
        "video/x-m4v"
        "video/x-matroska"
        "video/x-msvideo"
        "video/x-theora"
        "x-content/video-dvd"
      ];

      audio_types = [
        "audio/aac"
        "audio/flac"
        "audio/m4a"
        "audio/mp3"
        "audio/mp4"
        "audio/mpeg"
        "audio/ogg"
        "audio/opus"
        "audio/wav"
        "audio/webm"
        "audio/x-flac"
        "audio/x-m4a"
        "audio/x-wav"
        "x-content/audio-cdda"
        "x-content/audio-player"
      ];

      document_types = [
        "application/illustrator"
        "application/vnd.comicbook+zip"
        "application/vnd.comicbook-rar"
        "application/x-cb7"
        "application/x-cbr"
        "application/x-cbt"
        "application/x-cbz"
        "image/vnd.djvu"
        "image/vnd.djvu+multipage"
      ];
    in
    {
      home.packages = with pkgs; [
        celluloid
        ffmpegthumbnailer
        glycin-loaders
        loupe
        papers
        webp-pixbuf-loader
      ];

      xdg.mimeApps = {
        enable = true;
        defaultApplications =
          lib.genAttrs image_types (_: "org.gnome.Loupe.desktop")
          // lib.genAttrs (video_types ++ audio_types) (_: "io.github.celluloid_player.Celluloid.desktop")
          // lib.genAttrs document_types (_: "org.gnome.Papers.desktop");
      };
    };
}
