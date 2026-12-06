# Web build had no sound (fixed 2026-12-06)

Christian heard nothing on the live build after PR 14.

## Cause

`AudioDirector._ready` created the Music, SFX, Ambience and AmbienceRain buses
with `AudioServer.add_bus()` at run time. The web export has no thread
support, so Godot uses sample playback and mirrors the bus layout into Web
Audio. A bus added at run time breaks that mirror and every sound goes silent,
even players on Master. Desktop runs here use the dummy audio driver, so the
problem never showed in tests or autoplay.

Reproduced in a 10-line Godot project exported to the web and measured in
headless Chromium (an AnalyserNode tapped on every node feeding the
destination):

| Minimal build | RMS at the output |
|---|---|
| One player on Master | 0.05 to 0.16 |
| Bus added at run time, player on it, then a player on Master | 0.00000 (both) |
| Volume ramp from -80 dB on Master | 0.11 to 0.22 |
| Buses declared in `default_bus_layout.tres` | 0.05 and 0.13 |

## Fix

The buses (and the rain low-pass, disabled by default) are declared in
`res://default_bus_layout.tres`; the run-time code is now only a fallback and
never runs. `tests/unit/audio/bus_layout_test.gd` guards the layout.

## Measured in the real web build after the fix

- Title screen: RMS 0.11 to 0.14 (silent before).
- Tavern, walking right from the door (`web_walk_strip.png`, top to bottom):
  0.033 standing, 0.045, 0.063 beside Tobin and the hearth, then 0.033 and
  0.016 walking away, 0.029 by the second hearth. Tobin's lute and the fire
  rise and fall with distance in the browser as intended.

Note: web sample playback does not run bus effects, so the rain's low-pass
muffle in the tavern only applies on desktop; in the browser the indoor rain
is just quieter.
