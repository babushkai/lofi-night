#!/bin/bash
# SPDX-License-Identifier: CC0-1.0
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
ff=/opt/homebrew/bin/ffmpeg
c++ -O3 -std=c++17 animate-scenes.cpp -o "$tmp/animate"
if [ "$#" -eq 0 ]; then set -- last-train-platform ramen-yatai rooftop-skyline konbini-corner window-desk-rain; fi
for slug in "$@"; do
  "$ff" -y -v error -i "keyframes/$slug.png" -vf scale=1920:1080:flags=lanczos -pix_fmt rgb24 -f rawvideo "$tmp/base.rgb"
  "$tmp/animate" "$tmp/base.rgb" "$slug" | "$ff" -v error -f rawvideo -pixel_format rgb24 -video_size 1920x1080 -framerate 30 -i - -an -vf scale=out_color_matrix=bt709 -c:v libx264 -preset fast -crf 17 -maxrate 9M -bufsize 10M -pix_fmt yuv420p -colorspace bt709 -color_trc bt709 -color_primaries bt709 -movflags +faststart -metadata 'comment=Original illustration and animation. CC0-1.0.' "$tmp/scene.mp4"
"$ff" -v error -i "$tmp/scene.mp4" -frames:v 1 "$tmp/poster.png"
mv "$tmp/scene.mp4" "$slug.mp4"
mv "$tmp/poster.png" "$slug.png"
done
