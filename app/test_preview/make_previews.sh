#!/usr/bin/env bash
# Builds contact sheets and preview clips from test_preview/out/<motion>/frame_###.png.
# Run first, from app/: flutter test test_preview/render_frames.dart
set -euo pipefail
cd "$(dirname "$0")/.."
out=test_preview/out

# The character's area of a 780 x 1688 frame, with room for confetti.
crop=780:1200:0:250
# The face, for checking mouths and blinks frame by frame.
face=400:440:190:620

for dir in "$out"/*/; do
  name=$(basename "$dir")
  [ -f "$dir/frame_000.png" ] || continue
  frames=(-framerate 30 -i "$dir/frame_%03d.png")
  # Every 5th frame (6 a second), 6 x 3 = the first 3 seconds.
  ffmpeg -v error -y "${frames[@]}" \
    -vf "select=not(mod(n\,5)),crop=$crop,scale=260:-2,tile=6x3:padding=4:color=white" \
    -frames:v 1 "$out/${name}_sheet.png"
  # A silent clip of the whole frame.
  ffmpeg -v error -y "${frames[@]}" \
    -c:v libx264 -pix_fmt yuv420p -crf 18 -preset medium -movflags +faststart "$out/${name}.mp4"
done

# Every frame of the face for the first 1.5 s of talk and of idle.
for name in talk idle; do
  [ -f "$out/$name/frame_000.png" ] || continue
  ffmpeg -v error -y -framerate 30 -i "$out/$name/frame_%03d.png" \
    -vf "crop=$face,scale=220:-2,tile=15x3:padding=2:color=white" \
    -frames:v 1 "$out/${name}_face_sheet.png"
done

# Reduced motion's still poses: rest, then cheer and happy, then sad.
if [ -f "$out/reduced/frame_000.png" ]; then
  cp "$out/reduced/frame_010.png" "$out/still_rest.png"
  cp "$out/reduced/frame_030.png" "$out/still_happy.png"
  cp "$out/reduced/frame_060.png" "$out/still_sad.png"
fi

# The talk render over its clip's sound, to judge lip sync by eye and ear.
if [ -f "$out/talk/clip.txt" ]; then
  ffmpeg -v error -y -framerate 30 -i "$out/talk/frame_%03d.png" -i "$(cat "$out/talk/clip.txt")" \
    -map 0:v -map 1:a -c:v libx264 -pix_fmt yuv420p -crf 18 -preset medium \
    -af apad -c:a aac -b:a 96k -shortest -movflags +faststart "$out/talk_with_voice.mp4"
fi

ls -la "$out"/*.png "$out"/*.mp4
