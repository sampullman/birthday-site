# CLAUDE.md

Guidance for working in this repo.

## What this is

A single-page birthday site for **Chito** (aka Lucy), an 8-year-old. Copy is in
(northern) **Vietnamese**. Built with **Vite + vanilla TypeScript** — no
framework. Keep it small, playful, and kid-friendly.

## Commands

```sh
pnpm dev                  # dev server (http://127.0.0.1:4015, fixed port)
pnpm build                # tsc type-check + vite build → dist/
pnpm preview              # serve the production build
pnpm audio:convert        # (re)build voice-message MP3s from original-media/
pnpm audio:songs          # (re)build full-song MP3s from original-media/
```

Requires `ffmpeg` (with `libmp3lame`) for `audio:convert` and `audio:songs`.

## Layout

- `index.html` — page shell + the three content sections.
- `src/config.ts` — the **content knobs**: `BIRTHDAY_NAME`/`BIRTHDAY_AGE`,
  `VOICES` (recorded messages), `SONGS`, and `POP_SOUND` (cake tap). Editing
  copy, labels, emoji, or the clip list should almost always happen here.
- `src/main.ts` — builds the DOM from config; headline, balloons, confetti,
  cake, voice-message list, song list.
- `src/audio.ts` — the audio engine. `playClip()` = fire-and-forget Web Audio
  (overlapping SFX); `Song` = `HTMLAudioElement` wrapper with play/stop/`stop()`.
- `src/style.css` — all styles. Sticker/pop-art look: thick `--ink` borders,
  hard offset shadows, `Baloo 2` display + `Quicksand` body.
- `scripts/` — `convert-voice-messages.sh` (real voice recordings) and
  `convert-songs.sh` (real songs → web MP3).
- `original-media/` — raw source recordings; **inputs only, never served**.
- `public/audio/` — the audio the site actually loads.

## Audio pipeline

The three sections play audio three different ways:

- **Voice messages** (`VOICES`) — real recordings; a compact grid of
  tap-to-play soundboard buttons (fire-and-forget via `playClip`, no play/stop
  state). Produced by `scripts/convert-voice-messages.sh`.
- **Songs** (`SONGS`) — stateful play/stop, may overlap. Real tracks converted
  from `original-media/` by `convert-songs.sh` (e.g. the "Hẹn gặp lại, cá sấu"
  clip).
- **Cake pop** (`POP_SOUND`) — a synthesized confetti pop on cake tap.

The hero + both boards are tuned to fit one screen on laptop/tablet (the two
boards sit side by side above the `46rem` breakpoint) and stack + scroll on
phones. Keep new content compact so that stays true.

`scripts/convert-voice-messages.sh` turns `original-media/*.m4a` into small mono
MP3s in `public/audio/`: it trims dead air off both ends, normalizes loudness,
and compresses. Tunables and a per-clip head/tail trim table live at the top of
the script — it's meant to be re-run while dialing clips in, and only ever
overwrites its own outputs.

`scripts/convert-songs.sh` is the song counterpart: it strips the audio out of a
source (including a video like `see-you-later.mp4`) and encodes a compact stereo
MP3, keeping the music's natural loudness — no trimming or loudnorm. Its `SONGS`
table maps each `original-media/` input to an output name; re-run with
`pnpm audio:songs`.

Every playable path in `src/audio.ts` falls back to a synthesized "boop" if a
file is missing, so buttons never fail silently.

## Conventions

- User-facing text is Vietnamese; keep it warm and simple.
- Prefer changing `src/config.ts` over touching `main.ts` for content edits.
- Match the existing sticker aesthetic (borders + hard shadows) for new UI.
- Respect `prefers-reduced-motion` — animated additions need a disable rule.
