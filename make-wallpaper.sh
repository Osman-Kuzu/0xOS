#!/usr/bin/env bash
# wallpaper üretici — logo.png ortalı, 1920x1080 koyu zemin
# ImageMagick ile: convert -size 1920x1080 xc:"#0a0a0c" logo.png -gravity center -composite wallpaper.png
set -e
LOGO="./0xOS/assets/logo.png"
OUT="./0xOS/airootfs/usr/share/0xOS/wallpaper.png"
echo "1) chatteki logoyu $LOGO olarak kaydet"
echo "2) Arch VMde calistir: convert -size 1920x1080 xc:'#0a0a0c' $LOGO -gravity center -resize 800x800 -composite $OUT"
echo "LOGO renormalization: kırmızı neon tahtada göz yormasın diye %90 brightness"
