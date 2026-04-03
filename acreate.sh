
#ffmpeg -i ~/Downloads/miai_bg_remover-1775134719000.mp4 frame_%05d.png

out=1
for i in `seq 3 1607`; do
    mkdir out
    f1=$(printf "frame_%05d.png" $(($i - 1)))
    f2=$(printf "frame_%05d.png" $i)
    echo ../banim.sh $f1 $f2 out
    ../banim.sh $f1 $f2 out
    for o in $(ls -1 out/frame*.png | tac); do
	mv $o $(printf "output_frame_%05d.png" $out)
	out=$(($out + 1))
    done
    # Overwrite the overlapping images.
    out=$(($out - 1))
    rm -r out
done

for i in output_frame_*; do magick $i -colorspace sRGB -fill "#ffff00" -opaque "#FFFFFF" -filter Lanczos  -blur 0x1.5  -resize 1280x blur_$i; done

ffmpeg -f image2 -framerate 25 -i blur_output_frame_%05d.png -vcodec libx264 -crf 22 video.mp4
