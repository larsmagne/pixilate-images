#!/bin/bash

input="$1"
output="$2"

if [ "$output" = "" ]; then
    echo "Usage: $0 input output"
    exit
fi

tiny=40
cell=12
border=1
size=$((tiny*cell))

drawcmd=$(
  magick "$input" \
    -colorspace gray \
    -threshold 3% \
    -type bilevel \
    -resize ${tiny}x${tiny}\! \
    txt:- |
  awk -v cell="$cell" -v border="$border" '
    BEGIN {
      print "fill white"
      print "stroke none"
    }
    /^[0-9]+,[0-9]+:/ {
      coords = $1
      hex = toupper($3)

      sub(/:$/, "", coords)
      split(coords, p, ",")
      x = p[1]
      y = p[2]

      fill = (hex == "#000000") ? "black" : "white"

      # black outer square = border
      printf "fill black\n"
      printf "rectangle %d,%d %d,%d\n",
             x*cell, y*cell, x*cell+cell-1, y*cell+cell-1

      # inner square = actual pixel
      printf "fill %s\n", fill
      printf "rectangle %d,%d %d,%d\n",
             x*cell+border, y*cell+border,
             x*cell+cell-border-1, y*cell+cell-border-1
    }
  '
)

magick -size ${size}x${size} xc:white -draw "$drawcmd" $output
