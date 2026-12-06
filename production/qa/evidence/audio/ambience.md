# Ambience mix: rain and fire (2026-12-06)

Christian asked for rain and fire sound effects from ElevenLabs, "lower in the
mix. Higher when you go near the fire." The loops are not in the repo yet; the
code plays nothing until `assets/audio/sfx/rain_loop.ogg` and `fire_loop.ogg`
arrive (see `assets/audio/sfx/README.md`). Every number below lives in
`data/balance/audio.json` under `audio.ambience`.

## Reference loudness

| Track | File loudness | Cue level | Heard at |
|---|---|---|---|
| Title music | -15.0 LUFS | -1 dB | about -16 LUFS |
| Tavern lute (beside Tobin) | -16.5 LUFS | 0 dB, +5.9 dB 2D make-up | about -16.6 LUFS |
| Cellar music | -16.2 LUFS | -1.5 dB | about -17.7 LUFS |

The ambience levels assume the loops are normalised to **-20 LUFS** with a
fixed gain (README). Both the Music and Ambience sliders default to 70%, so
the bus volumes do not change the balance.

## Levels chosen

| Bed | Where | Level | Heard at (for a -20 LUFS loop) | Under the music by |
|---|---|---|---|---|
| Rain | Title, open air | -8 dB | about -28 LUFS | about 12 LU |
| Rain | Tavern, through the windows | -11 dB, low-pass 700 Hz | about -31 LUFS before the filter, much less after it (the hiss is gone, a dull patter is left) | about 15 LU or more |
| Rain | Cellar (map, rooms, events, Hearth, results) | off | | |
| Fire | Beside a tavern hearth | -6 dB | about -26 LUFS | about 10 LU under the lute |
| Fire | Beside Brenna's forge | -10 dB (forge weight -4 dB) | about -30 LUFS | |
| Fire | Across the room (floor) | about -20 to -22 dB | about -41 LUFS | |
| Campfire | The Hearth node in the cellar | -9 dB | about -29 LUFS | about 11 LU |

Tavern rain also eases with the rain seen on the windows (`rain_intensity_by_hands`
1.0, 0.4, 0.25, 0.1, then dawn), shaped by `intensity_exponent` 0.5 so light
rain stays audible: 0 Hands 0 dB, 1 Hand -4 dB, 2 Hands -6 dB, 3 Hands -10 dB,
after the Final Hand silent.

## How the fire is heard

One player for all three tavern fires (`PositionalAmbience` plus
`AmbienceField`): whichever fire is loudest for the Newcomer sets the level,
so the two hearths and the forge never sum into a roar. The distance curve is
the lute's (`MusicProximity`): full within 28 px (under two 16 px tiles) of a
fire, an inverse-distance fall with rolloff 1.5, settling on a floor 16 dB
down. The player glides to the fire being heard over 0.6 s so the stereo pan
(strength 0.6) moves smoothly when another fire takes over. A crackle pop on
the fire being heard adds a 1.5 dB swell that decays over 0.25 s (no pops
under Reduce motion). The 2D player's centre pan law costs 6.0 dB (measured
on a steady 441 Hz tone: a plain player peaked at -6.23 dBFS, the same stream
on an AudioStreamPlayer2D at the listener at -12.25 dBFS, at panning strength
1.0, 0.6 and 0.0 alike), so `makeup_db` is 6.0, the same correction the lute
uses.

## Fades and ducking

- Rain is one bed in `AudioDirector`, so it carries across scenes: title to
  tavern it walks indoors over 2.5 s (level and low-pass move together), into
  the cellar it fades out over 1.5 s, back to the title it fades in again.
- Fire fades in over 2 s in the tavern (1.5 s at the campfire) and out with
  the 0.25 s scene fade.
- Dialogue ducks the ambience by 3 dB (the music ducks 5 dB), with the
  music's attack and release.

## Measured in a run (temporary noise loops, since removed)

Probe through boot, title, tavern and the map, levels as set on the players
(fire values include the 6 dB make-up):

| Moment | Rain | Fire |
|---|---|---|
| Title, 1 s in | -18.9 dB, fading in, open | |
| Title, 3 s in | -8.0 dB, open, low-pass off | |
| Title, dialogue duck held | -10.9 dB | |
| Tavern, 0.8 s in | -9.9 dB, muffle 0.21 (cut-off 9.9 kHz) | -29.8 dB, fading in |
| Tavern, settled | -11.0 dB, muffle 1.0 (cut-off 700 Hz) | |
| Newcomer at the left hearth (x 370) | | -0.2 dB |
| x 486, Brenna's forge | | -4.0 dB, the forge |
| x 700, between the forge and the far hearth | | -14.7 dB |
| x 1010, the right hearth | | -0.2 dB |
| Map, 0.5 s in | -14.1 dB, fading out | gone |
| Map, 2.5 s in | silent, stopped | |
| The Hearth node (campfire) | silent | -3.0 dB (-9 dB plus make-up) |

An autoplay with the loops in place (title, tavern, map, a combat room) logged
0 SCRIPT ERRORs.

## When the real loops arrive

Listen for: rain on the title clearly under the music; in the tavern a dull,
faint patter behind the lute; the fire growing as you walk up to each hearth
and quiet but present between them; no jump when the nearest fire changes. If
the ElevenLabs loops come in hotter or quieter than -20 LUFS, normalise the
files rather than changing these numbers.

## Shipped loops (2026-12-06)

Christian downloaded one ElevenLabs take of each (sources in
`assets/audio/sfx/source/`, kept out of the export by `.gdignore`).

| Loop | Source | Shipped | Treatment |
|---|---|---|---|
| `rain_loop.ogg` | -41.2 LUFS, peak -24 dBFS | -20.4 LUFS, peak -3.3 dBFS | fixed +21 dB gain only, seam untouched |
| `fire_loop.ogg` | -46.3 LUFS, peak -11.5 dBFS (rare sharp pops) | -22.7 LUFS, peak -1.5 dBFS | +25 dB then a 5 ms peak limiter at -2.5 dBFS, run on three copies end to end so the kept middle copy loops with steady limiter state |

Both decode to exactly 1,323,000 samples (30.0 s at 44.1 kHz) and the end
sample meets the start (seam step 0.001 to 0.005, under the loops' own median
step). The fire sits 2.7 LU under the -20 LUFS the levels assumed, so
`fire.volume_db` went from -6 to -4 and `campfire.volume_db` from -9 to -7:
the fire stays under the music and rises as you walk up to a hearth.
