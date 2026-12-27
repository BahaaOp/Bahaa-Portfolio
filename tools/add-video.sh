#!/usr/bin/env bash
# Prepare a video for the portfolio: 1080p WebM + MP4 and a cover image.
#
# Usage:   tools/add-video.sh <video-file> <id> [cover-second]
# Example: tools/add-video.sh ~/Downloads/Porsche.mp4 porsche-911-gt3-rs 14
#
# Writes assets/videos/<id>.webm, assets/videos/<id>.mp4 and assets/covers/<id>.jpg,
# then prints the entry to paste into data/videos.json. Needs ffmpeg installed.
set -euo pipefail
in="$1"; id="$2"; at="${3:-2}"
here="$(cd "$(dirname "$0")/.." && pwd)"
mkdir -p "$here/assets/videos" "$here/assets/covers"

read -r w h < <(ffprobe -v error -select_streams v:0 -show_entries stream=width,height -of csv=p=0:s=' ' "$in")
if [ "$w" -gt "$h" ]; then size="1920:1080"; orientation="landscape"; else size="1080:1920"; orientation="portrait"; fi
secs=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$in")
duration=$(printf '%d:%02d' $(( ${secs%.*} / 60 )) $(( ${secs%.*} % 60 )))

ffmpeg -v error -y -i "$in" -vf "scale=$size:flags=lanczos,fps=30" -c:v libx264 -crf 23 -preset slow \
  -profile:v high -pix_fmt yuv420p -movflags +faststart -c:a aac -b:a 160k "$here/assets/videos/$id.mp4"
ffmpeg -v error -y -i "$in" -vf "scale=$size:flags=lanczos,fps=30" -c:v libvpx-vp9 -crf 33 -b:v 0 \
  -row-mt 1 -deadline good -cpu-used 3 -c:a libopus -b:a 128k "$here/assets/videos/$id.webm"
ffmpeg -v error -y -ss "$at" -i "$in" -frames:v 1 -vf "scale=$size:flags=lanczos" -q:v 3 "$here/assets/covers/$id.jpg"

ls -lh "$here/assets/videos/$id.mp4" "$here/assets/videos/$id.webm" "$here/assets/covers/$id.jpg"
cat <<EOF

Add this to the "videos" list in data/videos.json (fill in the titles):

    {
      "id": "$id",
      "orientation": "$orientation",
      "duration": "$duration",
      "category": { "en": "AI Commercial", "ar": "إعلان بالذكاء الاصطناعي" },
      "title": { "en": "TITLE", "ar": "العنوان" },
      "poster": "assets/covers/$id.jpg",
      "posterFallback": "assets/covers/$id.jpg",
      "sources": { "webm": "assets/videos/$id.webm", "mp4": "assets/videos/$id.mp4" }
    }
EOF
