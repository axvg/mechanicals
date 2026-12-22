#!/bin/sh
# Use: sh web/make-gif.sh 24
set -eu
cd "$(dirname "$0")/.."

mkdir -p build/frames web/gifs
rm -f build/frames/*.png
odin run . -out:mechanicals.exe -define:GIF=true -- "$1"
ffmpeg -v error -y -framerate 25 -i build/frames/%03d.png \
	-vf "scale=480:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=16[p];[b][p]paletteuse=dither=none" \
	"web/gifs/$1.gif"
