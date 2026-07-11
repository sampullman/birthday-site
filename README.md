# 🎂 Chito's Birthday Site

A birthday site for my niece's 8th birthday, with some basic animations, voice messages, and songs. Built with Vite + TypeScript.

![Screenshot of the Chito birthday site](docs/preview.png)

## Commands

```sh
pnpm install              # install dependencies
pnpm dev                  # dev server
pnpm build                # type-check + production build (dist/)
pnpm preview              # serve the production build
pnpm audio:convert        # rebuild voice-message MP3s from original-media/
pnpm audio:songs          # rebuild songs from original-media/
```

## Deploying

`scripts/deploy.sh` builds the site and rsyncs `dist/` to a static host over ssh.

```sh
pnpm deploy:server        # build, then rsync dist/ -> host
```

Add `scripts/deploy.env` to deploy to a host (copy `scripts/deploy.env.example`) or environment variables. Pass `--no-build` to sync `dist/` as-is.

## Voice messages

Audio (clips and songs) come from `.m4a` files in `original-media/`.
`pnpm audio:convert` (which runs `scripts/convert-voice-messages.sh`, needs `ffmpeg`) turns them into mono MP3 in `public/audio/`, trims dead air, evens out loudness, and compresses.

To tweak them, edit the top of `scripts/convert-voice-messages.sh` and re-run:

- the tunables block controls silence threshold, loudness, and MP3 quality
- the `CLIPS` table maps each input to an output name plus an optional manual head/tail trim

Then update `VOICES` in `src/config.ts` if you changed a message (labels/emoji are placeholders, set them to match who recorded each one). `src/config.ts` has various other site data.

## How the audio works

- **Voice messages** (`VOICES`) are a grid of tap-to-play soundboard buttons (Web Audio, fire-and-forget).
- **Songs** (`SONGS`) use `HTMLAudioElement`, with play/stop state per button, and may overlap.
- The cake plays a short "pop" (`POP_SOUND`) via Web Audio API when tapped.
- If a file is missing or fails to decode, the button plays a synthesized "boop".

## License

[MIT](LICENSE) © Sam Pullman
