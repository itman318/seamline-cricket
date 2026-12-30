#!/bin/sh
# Launcher icons from a render of the ball: sh tool/icons.sh red.png   (needs ImageMagick; run from the repository root)
B=$1; G='#101213'
for e in mdpi:1 hdpi:1.5 xhdpi:2 xxhdpi:3 xxxhdpi:4; do
  d=${e%%:*}; k=${e##*:}; px() { awk "BEGIN{printf \"%d\", $1*$k+.5}"; }
  for o in tool/res app/android/app/src/main/res; do
    m=$o/mipmap-$d; mkdir -p $m
    convert -size $(px 108)x$(px 108) xc:"$G" -strip $m/ic_back.png
    convert "$B" -resize $(px 64)x$(px 64) -background none -gravity center -extent $(px 108)x$(px 108) -strip $m/ic_fore.png
    s=$(px 48); r=$(px 11)
    convert \( -size ${s}x${s} xc:none -fill "$G" -draw "roundrectangle 0,0 $((s-1)),$((s-1)) $r,$r" \) \( "$B" -resize $(px 38)x$(px 38) \) -gravity center -composite -strip $m/ic_launcher.png
  done
done
convert -size 512x512 xc:"$G" \( "$B" -resize 400x400 \) -gravity center -composite -strip tool/icon-512.png
