#!/usr/bin/env bash
#
# Convert the raw voice-message recordings in original-media/ into small,
# web-friendly MP3s in public/audio/.
#
# What it does to each clip, in order:
#   1. optional manual head/tail trim (per-clip, see the CLIPS table below)
#   2. auto-trim dead air from the start AND end (silenceremove)
#   3. normalise loudness so every message plays back at a similar volume
#   4. tiny fade in/out so trimming never leaves a click
#   5. downmix to mono + encode as a compact VBR MP3
#
# It is meant to be re-run freely while you dial things in — it always
# overwrites its own outputs and never touches the originals.
#
# Requirements: ffmpeg (with libmp3lame). Run: pnpm audio:convert
#
set -euo pipefail

# ---------------------------------------------------------------------------
# Tunables — tweak these and re-run to experiment.
# ---------------------------------------------------------------------------
SILENCE_THRESH="-35dB"  # anything quieter than this counts as "silence"
LEAD_KEEP="0.08"        # seconds of silence to leave before speech starts
TAIL_KEEP="0.12"        # seconds of silence to leave after speech ends
TARGET_LUFS="-16"       # integrated loudness target (EBU R128)
MP3_QUALITY="4"         # libmp3lame VBR quality: 0=best/big … 9=worst/small
AUTO_TRIM_SILENCE=1     # set to 0 to rely only on the manual trims below

# ---------------------------------------------------------------------------
# The clips to convert.
#   "input_basename | output_basename | head_trim_sec | tail_trim_sec"
# head/tail trims are EXTRA hard cuts applied before the automatic silence
# trimming — bump the head value if a clip still opens with dead air (or
# with a noise the auto-trimmer keeps), or to chop off an unwanted intro.
# ---------------------------------------------------------------------------
CLIPS=(
  "happy-birthday | happy-birthday | 0   | 0"
  "hello-lucy     | hello-lucy     | 0   | 0"
  "love-lucy      | love-lucy      | 0   | 0"
  "chuc-chito     | chuc-chito     | 0   | 0"
  "chu-chito      | chu-chito      | 0   | 0"
)

# ---------------------------------------------------------------------------
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(dirname "$here")"
IN_DIR="$root/original-media"
OUT_DIR="$root/public/audio"
mkdir -p "$OUT_DIR"

# Build the shared filter chain applied to every clip.
build_filter() {
  local chain=""
  if [[ "$AUTO_TRIM_SILENCE" == "1" ]]; then
    # Trim leading silence, then trim trailing silence via the reverse trick,
    # keeping a little padding on each side so nothing sounds clipped.
    chain+="silenceremove=start_periods=1:start_threshold=${SILENCE_THRESH}:start_silence=${LEAD_KEEP}:detection=peak,"
    chain+="areverse,"
    chain+="silenceremove=start_periods=1:start_threshold=${SILENCE_THRESH}:start_silence=${TAIL_KEEP}:detection=peak,"
    chain+="areverse,"
  fi
  chain+="loudnorm=I=${TARGET_LUFS}:TP=-1.5:LRA=11,"
  chain+="afade=t=in:st=0:d=0.03"
  echo "$chain"
}

filter="$(build_filter)"
echo "Converting voice messages → $OUT_DIR"
echo "  filter: $filter"
echo

for row in "${CLIPS[@]}"; do
  IFS='|' read -r in out head tail <<<"$row"
  in="$(echo "$in" | xargs)"; out="$(echo "$out" | xargs)"
  head="$(echo "$head" | xargs)"; tail="$(echo "$tail" | xargs)"

  src="$IN_DIR/$in.m4a"
  dst="$OUT_DIR/$out.mp3"
  if [[ ! -f "$src" ]]; then
    echo "  ! skipping $in — $src not found"
    continue
  fi

  # -ss before -i does a fast, accurate seek for the manual head trim.
  seek=()
  [[ "$head" != "0" ]] && seek+=(-ss "$head")
  # -t limits duration; convert an optional tail trim into a stop time.
  dur=()
  if [[ "$tail" != "0" ]]; then
    total="$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$src")"
    keep="$(awk -v t="$total" -v h="$head" -v tl="$tail" 'BEGIN{printf "%.3f", t-h-tl}')"
    dur+=(-t "$keep")
  fi

  ffmpeg -hide_banner -loglevel error -y \
    "${seek[@]}" -i "$src" "${dur[@]}" \
    -af "$filter" \
    -ac 1 -ar 44100 -c:a libmp3lame -q:a "$MP3_QUALITY" \
    "$dst"

  new_dur="$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$dst")"
  size="$(du -h "$dst" | cut -f1)"
  printf "  ✓ %-16s %5.2fs  %s\n" "$out.mp3" "$new_dur" "$size"
done

echo
echo "Done. Update src/config.ts if you add, remove, or rename clips."
