# Title screen: animated smoke, lights and New Rocker logo

Captured 2026-12-06 with Godot 4.7.2 (Compatibility, OpenGL 3 on llvmpipe under
Xvfb), 1920x1080 window (3x the 640x360 base) unless named 1x.

| File | What it shows |
|---|---|
| `title_1x.png` | Base resolution, 640x360, with a save (Continue shown) |
| `title_3x.png` | 1920x1080, first frame of the GIF run |
| `title_anim.gif` | 40 frames, 0.12 s apart, played back at 120 ms: 4.8 s of real time, downscaled to 640x360 |
| `title_smoke_3x.gif` | Chimney crop (art x 60 to 190, y 0 to 75) at 3x, same 4.8 s |
| `title_lights_walker_2x.gif` | Windows, door and road crop at 2x, run with `--title-walker` so a figure crosses the downstairs window |
| `title_reduce_motion.png` | Reduce motion on (fresh profile, so no Continue) |
| `font_options.png` | The logo fonts compared before New Rocker was chosen |

## What moves

- **Chimney smoke.** The painted static plume is gone from `far.png` (the old
  art is kept in `assets/art/_wip/title/`). Puffs leave both pots, rise, slow,
  swell and lean with the rain's wind, then thin out. The shader draws them at
  art resolution in three plume tones (Slate checker wisps, Steel body, Damp
  core) with a Dark oak and Dusk rim on the underside near the pot mouths.
  Lightning lifts the smoke one step towards Frost with the rest of the scene.
  It only draws on sky pixels, so it passes behind the roof and chimney.
- **Window firelight.** Each lit window and lamp has its own FireFlicker:
  layered value noise, smoothed, with an occasional soft dip. Lit glass pixels
  step up and down the Hearthlight ramp (no blending), with a slow grain
  climbing through the glass. The halos follow the same value.
- **Walker.** Every 10 to 25 s a dark H1 head and shoulders shape crosses one
  of the three downstairs windows, and its reflection darkens with it.
- **Door lamp and outbuilding lantern.** Faster, slightly deeper flicker than
  the windows. Neither sways: the hanging shape on the left is the painted pub
  sign and the lantern is wall mounted.
- **Road reflections.** The wet road rows ripple sideways by up to 1 art pixel
  and shimmer with their window's flicker.
- **Logo.** New Rocker at 54 px: gilt gradient fill (Spark `#FFE27A` at the top
  through Hearthlight H5 `#FFB54D` to Gold `#F7A13B`), Char keyline, Ink outer
  outline, Hearthlight H1 drop shadow. The
  candle glow behind it breathes slowly.

## Accessibility

- **Reduce motion:** smoke runs at half speed with 40% of the sideways drift;
  flicker rate and swing halved, no dips, no walkers, glass grain and road
  ripple at 40% pace; the logo glow slows to half rate. Applies live on
  `settings_changed`.
- **Reduce flashing:** flicker smoothing four times longer (fastest change
  under 4 palette steps per second and under a third of the default's) and dips at 60% depth.
  Applies live.
- Fastest light change at default tuning measures 0.91 Hz, under the 3 Hz limit.

## Tuning knobs

All in `data/balance/ui.json` under `ui.title`:

- `smoke`: `tick_hz`, `puff_s`, `life_s`, `rise_px_s`, `rise_keep`,
  `radius_px`, `swell_px_s`, `wind_px_s`, `catch_s`, `sway_px_s`,
  `reduced_speed_scale`, `reduced_sway_scale`.
- `lights`: `tick_hz`; `window` and `lamp` blocks (`rate_hz`, `smoothing_s`,
  `depth`, `swing_steps`, `dip_s`, `dip_steps`); `grain_steps`,
  `grain_rise_px_s`, `ripple_px`, `ripple_hz`, `ripple_steps`, `glow_alpha`,
  `glow_alpha_per_step`, `walk_s`, `walk_px_s`, `reduced_rate_scale`,
  `reduced_swing_scale`, `reduced_pace_scale`, `gentle_smoothing_scale`,
  `gentle_dip_scale`.
- `logo_glow`: `rate_hz`, `smoothing_s`, `depth`, `alpha`, `alpha_per_level`,
  `reduced_rate_scale`.

Shader look constants (tone thresholds, warm rim height, billow) are uniforms
on `canvas_vfx_chimney_smoke.gdshader` and `canvas_vfx_window_flicker.gdshader`.

## Performance

Script cost, headless, fixed 60 fps, 600 frames after a 60 frame warm up, two
runs:

| Part | µs per frame |
|---|---|
| Smoke `_process` (plume at 30 Hz, about 42 live puffs) | 12.0 to 12.8 |
| Lights `_process` (10 flickers at 30 Hz) | 13.6 to 15.6 |
| Lights `_draw` (18 regions) | 3.0 to 3.2 |
| Logo glow flicker | 2.1 to 2.2 |
| **Total** | **30.7 to 33.9** (budget 300) |

No per-frame allocations: the puff array is double buffered and the regions
redraw from constants. GPU side, the smoke shader runs on a 140x70 SubViewport
(9,800 fragments, 48 puff loop) that re-renders only on the 30 Hz ticks; the
flicker shader covers about 14,000 art pixels of glass and road. Windowed
timings under llvmpipe read about 120 µs per frame, inflated by the software
renderer's threads competing for the same CPU.

## Debug flags (debug builds only, after `--`)

- `--title-shot=<prefix>` and `--title-shot-frames=<n>`: save frames and quit.
- `--title-lightning`: strike at once.
- `--title-walker`: send a walker straight away.
