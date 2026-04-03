#!/usr/bin/env bash
set -u

in1="${1:?need first input image}"
in2="${2:?need second input image}"
outdir="${3:-frames}"

max=200
cell=12
border=1
threshold=5
steps=10

mkdir -p "$outdir"

tmpdir=$(mktemp -d)
trap 'rm -rf "$tmpdir"' EXIT

tiny1="$tmpdir/tiny1.png"
tiny2="$tmpdir/tiny2.png"

# Use the first image to define the tiny geometry, preserving aspect ratio
read tw th < <(
  magick "$in1" -ping -format "%w %h" info: |
  awk -v max="$max" '{
    w=$1; h=$2
    if (w >= h) {
      tw=max
      th=int(h*max/w + 0.5)
    } else {
      th=max
      tw=int(w*max/h + 0.5)
    }
    print tw, th
  }'
)

# IMPORTANT: preprocess both images the same way
magick "$in1" \
  -colorspace gray \
  -sample "${tw}x${th}!" \
  "$tiny1"

magick "$in2" \
  -colorspace gray \
  -sample "${tw}x${th}!" \
  "$tiny2"

render_grid() {
  local tiny="$1"
  local out="$2"

  local bw draw w h W H
  bw=$(mktemp "$tmpdir/bw_XXXX.png")
  draw=$(mktemp "$tmpdir/draw_XXXX.mvg")

  magick "$tiny" -threshold "${threshold}%" "$bw"

  read w h < <(magick identify -format "%w %h" "$bw")
  W=$((w * cell))
  H=$((h * cell))

  magick "$bw" txt:- | awk -v cell="$cell" -v border="$border" '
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
  rm -f "$bw" "$draw"
}

# start + in-betweens + end
for i in $(seq 0 $((steps + 1))); do
  p1=$(( (steps + 1 - i) * 100 / (steps + 1) ))
  p2=$(( 100 - p1 ))

  blend="$tmpdir/blend_$(printf '%03d' "$i").png"

  magick "$tiny1" "$tiny2" \
    -compose blend -define compose:args="${p1},${p2}" \
    -composite \
    "$blend"

  render_grid "$blend" "$outdir/frame_$(printf '%03d' "$i").png"
done
