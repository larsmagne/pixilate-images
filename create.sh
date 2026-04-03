
#ffmpeg -i ~/Downloads/miai_bg_remover-1775134719000.mp4 frame_%05d.png

for i in frame_*.png; do ../block.sh $i output_$i; done

for i in output_frame_*; do magick $i -colorspace sRGB -fill "#ffff00" -opaque "#FFFFFF" -filter Lanczos  -blur 0x1.5  -resize 1280x blur_$i; done

ffmpeg -f image2 -framerate 6 -i blur_output_frame_%05d.png -vcodec libx264 -crf 22 video.mp4
