# Ambience loops (assets/audio/sfx)

The rain and fire ambience reads two looping files from this folder. Until they
exist the game is silent here: no errors, no warnings.

| File | What it is | Played by |
|---|---|---|
| `rain_loop.ogg` | Steady rain, no thunder, no voices | `AudioDirector` (title, and muffled through the tavern windows) |
| `fire_loop.ogg` | A hearth fire: low roar with crackles | `PositionalAmbience` (the tavern's two hearths and the forge, and the Hearth campfire in the cellar) |

## Format

- Ogg Vorbis (`.ogg`), stereo, 44.1 or 48 kHz, quality about 5 (roughly
  128 to 160 kbps).
- 30 seconds, made as a seamless loop (the end runs straight into the start).
- Normalise each loop to about **-20 LUFS integrated**, true peak at or below
  -3 dBTP. The music tracks sit at about -15 to -16.5 LUFS; the levels in
  `data/balance/audio.json` (`audio.ambience`) assume -20 LUFS loops, so the
  ambience stays well under the music. Use a fixed gain, not a dynamic
  normaliser, so the loop seam is untouched: measure with
  `ffmpeg -i rain.mp3 -af ebur128 -f null -` (the `I:` line), then
  `ffmpeg -i rain.mp3 -af volume=<-20 minus I>dB -c:a libvorbis -q:a 5 rain_loop.ogg`.

## Import settings (`.import` next to each file)

- `loop=true`, `loop_offset=0` (the whole file loops).
- Leave `bpm`, `beat_count` and `bar_beats` at 0.

The code forces the loop flag on when it loads the stream, so a file imported
without it still loops, but set it in the import too so the editor preview
matches the game.

## Fallback

If only the raw download is here with an `.mp3` extension (`rain_loop.mp3`,
`fire_loop.mp3`), the game plays that instead (MP3 import, looped). The `.ogg`
wins when both exist.

## Paths and levels

The paths are `audio.ambience.rain.stream` and `audio.ambience.fire.stream` in
`data/balance/audio.json`, next to every level, fade and distance knob. Mix
notes: `production/qa/evidence/audio/ambience.md`.
