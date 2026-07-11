#!/usr/bin/env bash
#
# Convert full-song sources in original-media/ into web-friendly MP3s in
# public/audio/.
#
# Unlike the voice messages, these are music, so the pipeline is deliberately
# hands-off: it keeps stereo and the track's natural loudness/dynamics (no
# silence-trim, no loudnorm). It just strips any video track and encodes a
# compact VBR MP3 that's good quality but small enough for the web.
#
# It is safe to re-run: it always overwrites its own outputs and never touches
# the originals.
#
# Requirements: ffmpeg (with libmp3lame). Run: pnpm audio:songs
#
set -euo pipefail

# ---------------------------------------------------------------------------
# Tunables — tweak these and re-run to experiment.
# ---------------------------------------------------------------------------
SAMPLE_RATE="44100"   # output sample rate (Hz)
MP3_QUALITY="3"       # libmp3lame VBR quality: 0=best/big … 9=worst/small (~q3 ≈ 175kbps)
FADE="0"              # seconds of fade in/out (0 = off) — bump to soften an abrupt start/end

# ---------------------------------------------------------------------------
# The songs to convert.
#   "input_file | output_basename"
# input_file is the name in original-media/ *with its extension* (a song may
# arrive as a video); the result is public/audio/<output_basename>.mp3.
# ---------------------------------------------------------------------------
SONGS=(
  "cat-birthday.mp4 | chuc-mung-sinh-nhat"
  "happy.mp4        | neu-vui-thi-vo-tay"
  "see-you-later.mp4 | see-you-later"
)

# ---------------------------------------------------------------------------
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(dirname "$here")"
IN_DIR="$root/original-media"
OUT_DIR="$root/public/audio"
mkdir -p "$OUT_DIR"

echo "Converting songs → $OUT_DIR"
echo

for row in "${SONGS[@]}"; do
  IFS='|' read -r in out <<<"$row"
  in="$(echo "$in" | xargs)"; out="$(echo "$out" | xargs)"

  src="$IN_DIR/$in"
  dst="$OUT_DIR/$out.mp3"
  if [[ ! -f "$src" ]]; then
    echo "  ! skipping $in — $src not found"
    continue
  fi

  # Optional gentle fade in/out to guard against a click at either edge.
  af=()
  if [[ "$FADE" != "0" ]]; then
    total="$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$src")"
    fade_out_start="$(awk -v t="$total" -v f="$FADE" 'BEGIN{printf "%.3f", t-f}')"
    af=(-af "afade=t=in:st=0:d=${FADE},afade=t=out:st=${fade_out_start}:d=${FADE}")
  fi

  # -vn drops any video track; -map 0:a:0 takes the first audio stream.
  ffmpeg -hide_banner -loglevel error -y \
    -i "$src" -vn -map 0:a:0 "${af[@]}" \
    -ac 2 -ar "$SAMPLE_RATE" -c:a libmp3lame -q:a "$MP3_QUALITY" \
    "$dst"

  new_dur="$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$dst")"
  size="$(du -h "$dst" | cut -f1)"
  printf "  ✓ %-20s %6.2fs  %s\n" "$out.mp3" "$new_dur" "$size"
done

echo
echo "Done. Update SONGS in src/config.ts if you add, remove, or rename songs."
