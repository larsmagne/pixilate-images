#!/usr/bin/env bash

in="${1:-input.png}"
out="${2:-output.png}"

max=200
cell=12
border=1

tmp=$(mktemp --suffix=.png)
draw=$(mktemp --suffix=.mvg)

trap 'rm -f "$tmp" "$draw"' EXIT

magick "$in" \
  -colorspace gray \
  -threshold 1% \
  -sample "${max}x${max}" \
  "$tmp"

read w h < <(magick identify -format "%w %h" "$tmp")
W=$((w * cell))
H=$((h * cell))

magick "$tmp" txt:- | awk -v cell="$cell" -v border="$border" '
  /^[[:space:]]*[0-9]+,[0-9]+:/ {
    line = $0
    sub(/^[[:space:]]*/, "", line)

    split(line, a, /[[:space:]]+/)
    coords = a[1]
    hex    = toupper(a[3])

    sub(/:$/, "", coords)
    split(coords, p, ",")
    x = p[1]
    y = p[2]

    fill = (hex == "#000000") ? "black" : "white"

    printf "fill black\n"
    printf "rectangle %d,%d %d,%d\n",
           x*cell, y*cell, x*cell+cell-1, y*cell+cell-1

    printf "fill %s\n", fill
    printf "rectangle %d,%d %d,%d\n",
           x*cell+border, y*cell+border,
           x*cell+cell-border-1, y*cell+cell-border-1
  }
' > "$draw"

magick -size "${W}x${H}" xc:white -draw @"$draw" \
  -crop 763x1356+1200+0 +repage \
  "$out"
