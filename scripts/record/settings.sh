#!/usr/bin/env bash
#
# The recorder's settings. Each one takes the value of the environment variable
# of its name where that is set, as in
#   RECORD_VIDEO=~/Videos/clip.mp4 bash scripts/record.sh 5-media
# docs/recording.md describes them.

# The monitor that is recorded, by its name in `hyprctl monitors`.
: "${RECORD_OUTPUT:=eDP-1}"

# Where the recordings go before they are converted, and where the lead video
# stays for its upload.
: "${RECORD_DIR:=$HOME/Videos/dotfiles}"

# The two wallpapers of the colours clip, by their keys in `skwd-helm list`,
# with a comma between them. Two whose colours differ show the most.
: "${RECORD_WALLPAPERS:=static:677357.png,static:Black Forest Germany.jpg}"

# The folder yazi shows in the media clip. Its last three files are stepped
# through, so they should be pictures or GIFs.
: "${RECORD_FOLDER:=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/assets/impressions}"

# The video of the media clip: a file by its full path, or a link yt-dlp knows.
# It has no default, and the media clip stops without it.
: "${RECORD_VIDEO:=}"

# ffmpeg's filters for a GIF: its frames a second and its width in pixels.
: "${RECORD_GIF:=fps=10,scale=480:-1}"

# The largest a GIF may be, in megabytes.
: "${RECORD_GIF_LIMIT:=6}"
