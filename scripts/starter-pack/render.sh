#!/bin/bash
# SPDX-License-Identifier: CC0-1.0
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p work
export TMPDIR="$PWD/work"
python3 layers/make-vapor.py
python3 layers/extract-train.py
clang++ -O3 -std=c++17 animate.cpp $(pkg-config --cflags --libs cairo) -o work/animate.next
mv work/animate.next work/animate
render() {
  local slug="$1" base="work/$1.bgra"
  local plate="keyframes/$slug.png"
  if [[ "$slug" == retro-apartment-window-dawn ]]; then plate=layers/bedroom-clean.png; fi
  ffmpeg -nostdin -loglevel error -y -i "$plate" -vf scale=1920:1080:flags=lanczos -pix_fmt bgra -f rawvideo "$base"
  work/animate "$slug" "$base" | ffmpeg -nostdin -loglevel error -y -f rawvideo -pixel_format bgra -video_size 1920x1080 -framerate 30 -i - -an -vf 'scale=out_color_matrix=bt709,format=yuv420p' -colorspace bt709 -color_primaries bt709 -color_trc bt709 -c:v libx264 -threads 3 -g 600 -sc_threshold 0 -preset veryfast -crf 19 -maxrate 10M -bufsize 8M -movflags +faststart "../$slug.mp4"
  ffmpeg -nostdin -loglevel error -y -i "../$slug.mp4" -frames:v 1 "../$slug.png"
  rm "$base"
}
export -f render
if [[ $# -eq 0 ]]; then set -- keyframes/*.png; fi
for name in "$@"; do name=${name##*/}; echo "${name%.png}"; done | xargs -P 2 -I {} bash -e -o pipefail -c 'render "$1"' _ {}
