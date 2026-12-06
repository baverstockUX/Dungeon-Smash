# lute_player: automated checks (observations)

Round 4 (`assets/art/_wip/lute/tobin4.py`, evidence by `evidence4.py`). Commands:
`pixelize.py check` per strip and `strip_check.py` on assets/art/sprites/lute_player, both with the
Hearthlight (H) ramp allowed; a colour census over all strips; and `assets/art/_wip/lute/orphans4.py` (per frame: single-pixel
same-colour clusters before and after the build's clean-up pass, interior Ink pixels, bounds and
sound-hole pixels). Observations only.

```
patron_lute-player_flourish_strip08.png: pixels 6252 off-palette 0 (0.00%) semi-alpha 0
patron_lute-player_idle-play_strip08.png: pixels 6178 off-palette 0 (0.00%) semi-alpha 0
patron_lute-player_nod_strip04.png: pixels 3083 off-palette 0 (0.00%) semi-alpha 0
patron_lute-player_pause_strip04.png: pixels 3084 off-palette 0 (0.00%) semi-alpha 0

folder assets/art/sprites/lute_player  cell 96x80  anchor [48, 79]  ramp H

idle_play: patron_lute-player_idle-play_strip08.png  768x80 (cell x frames matches)  frames 8  fps 6.67  loop True  frame_ms [150, 150, 150, 150, 150, 150, 150, 150]
  off-palette 0  semi-alpha 0  colours 19
  frame 0: height 36  bottom row 79  x 33..63  single-pixel clusters 0
  frame 1: height 36  bottom row 79  x 33..63  single-pixel clusters 0
  frame 2: height 35  bottom row 79  x 33..63  single-pixel clusters 0
  frame 3: height 36  bottom row 79  x 33..63  single-pixel clusters 0
  frame 4: height 36  bottom row 79  x 33..63  single-pixel clusters 0
  frame 5: height 36  bottom row 79  x 33..63  single-pixel clusters 0
  frame 6: height 35  bottom row 79  x 33..63  single-pixel clusters 0
  frame 7: height 36  bottom row 79  x 33..63  single-pixel clusters 0
  top row range 44..45  bottom row range 79..79

nod: patron_lute-player_nod_strip04.png  384x80 (cell x frames matches)  frames 4  fps 8.33  loop False  frame_ms [120, 120, 120, 120]
  off-palette 0  semi-alpha 0  colours 19
  frame 0: height 37  bottom row 79  x 33..63  single-pixel clusters 0
  frame 1: height 35  bottom row 79  x 33..63  single-pixel clusters 0
  frame 2: height 35  bottom row 79  x 33..63  single-pixel clusters 0
  frame 3: height 36  bottom row 79  x 33..63  single-pixel clusters 0
  top row range 43..45  bottom row range 79..79

pause: patron_lute-player_pause_strip04.png  384x80 (cell x frames matches)  frames 4  fps 2.7  loop True  frame_ms [120, 300, 900, 160]
  off-palette 0  semi-alpha 0  colours 19
  frame 0: height 36  bottom row 79  x 33..63  single-pixel clusters 0
  frame 1: height 36  bottom row 79  x 33..63  single-pixel clusters 0
  frame 2: height 35  bottom row 79  x 33..63  single-pixel clusters 0
  frame 3: height 36  bottom row 79  x 33..63  single-pixel clusters 0
  top row range 44..45  bottom row range 79..79

idle: patron_lute-player_idle-play_strip08.png (same file as an earlier entry)  768x80 (cell x frames matches)  frames 8  fps 6.67  loop True  frame_ms [150, 150, 150, 150, 150, 150, 150, 150]
  off-palette 0  semi-alpha 0  colours 19
  frame 0: height 36  bottom row 79  x 33..63  single-pixel clusters 0
  frame 1: height 36  bottom row 79  x 33..63  single-pixel clusters 0
  frame 2: height 35  bottom row 79  x 33..63  single-pixel clusters 0
  frame 3: height 36  bottom row 79  x 33..63  single-pixel clusters 0
  frame 4: height 36  bottom row 79  x 33..63  single-pixel clusters 0
  frame 5: height 36  bottom row 79  x 33..63  single-pixel clusters 0
  frame 6: height 35  bottom row 79  x 33..63  single-pixel clusters 0
  frame 7: height 36  bottom row 79  x 33..63  single-pixel clusters 0
  top row range 44..45  bottom row range 79..79

flourish: patron_lute-player_flourish_strip08.png  768x80 (cell x frames matches)  frames 8  fps 6.15  loop False  frame_ms [120, 80, 80, 240, 160, 360, 140, 120]
  off-palette 0  semi-alpha 0  colours 19
  frame 0: height 37  bottom row 79  x 33..63  single-pixel clusters 0
  frame 1: height 36  bottom row 79  x 33..63  single-pixel clusters 0
  frame 2: height 36  bottom row 79  x 33..63  single-pixel clusters 0
  frame 3: height 37  bottom row 79  x 33..63  single-pixel clusters 0
  frame 4: height 36  bottom row 79  x 33..63  single-pixel clusters 0
  frame 5: height 35  bottom row 79  x 33..63  single-pixel clusters 0
  frame 6: height 36  bottom row 79  x 33..63  single-pixel clusters 0
  frame 7: height 36  bottom row 79  x 33..63  single-pixel clusters 0
  top row range 43..45  bottom row range 79..79
```

## Colour census (all strips)

```
N1   #0E0A12  3312
W2   #5C3324  2014
L1   #25381F  1933
L2   #4F6B2E  1468
W3   #85502F  1461
W4   #B07444  1403
W1   #3A1F1A  1229
H5   #FFB54D  1126
N4   #463B4F  792
N3   #2E2536  696
N6   #988C94  586
N5   #6A5E6E  566
N7   #CBBFB8  511
H4   #E07B23  325
L3   #94B04A  298
W5   #D9A066  284
H2   #5E2A12  257
H3   #A84A18  240
N2   #1C1622  96
colours used: 19
alpha values present: [0, 255]
F5 pixels: 0
F6 pixels: 0
W6 pixels: 0
L3 pixels: 298
(L3 is used on purpose in round 4: the coat's light tone under the H5 rim and along the sleeve top.)
```

## Per frame (cell coordinates; interior Ink = N1 with no transparent 8-neighbour, outside the cell counts as transparent)

Single-pixel clusters are counted before and after the build's clean-up pass; the shipped
strips are the 'after' state, which `strip_check.py` measures independently above.

```
idle_play 0: x 33..63 (width 31)  y 44..79 (height 36)  sound hole px 4  single-px before 9 after 0  interior Ink 2: (48,76) (48,77)
idle_play 1: x 33..63 (width 31)  y 44..79 (height 36)  sound hole px 4  single-px before 8 after 0  interior Ink 2: (48,76) (48,77)
idle_play 2: x 33..63 (width 31)  y 45..79 (height 35)  sound hole px 4  single-px before 9 after 0  interior Ink 2: (48,76) (48,77)
idle_play 3: x 33..63 (width 31)  y 44..79 (height 36)  sound hole px 4  single-px before 10 after 0  interior Ink 2: (48,76) (48,77)
idle_play 4: x 33..63 (width 31)  y 44..79 (height 36)  sound hole px 4  single-px before 9 after 0  interior Ink 2: (48,76) (48,77)
idle_play 5: x 33..63 (width 31)  y 44..79 (height 36)  sound hole px 4  single-px before 10 after 0  interior Ink 2: (48,76) (48,77)
idle_play 6: x 33..63 (width 31)  y 45..79 (height 35)  sound hole px 4  single-px before 13 after 0  interior Ink 2: (48,76) (48,77)
idle_play 7: x 33..63 (width 31)  y 44..79 (height 36)  sound hole px 4  single-px before 11 after 0  interior Ink 2: (48,76) (48,77)
nod 0: x 33..63 (width 31)  y 43..79 (height 37)  sound hole px 4  single-px before 9 after 0  interior Ink 2: (48,76) (48,77)
nod 1: x 33..63 (width 31)  y 45..79 (height 35)  sound hole px 4  single-px before 11 after 0  interior Ink 2: (48,76) (48,77)
nod 2: x 33..63 (width 31)  y 45..79 (height 35)  sound hole px 4  single-px before 10 after 0  interior Ink 2: (48,76) (48,77)
nod 3: x 33..63 (width 31)  y 44..79 (height 36)  sound hole px 4  single-px before 9 after 0  interior Ink 2: (48,76) (48,77)
pause 0: x 33..63 (width 31)  y 44..79 (height 36)  sound hole px 4  single-px before 10 after 0  interior Ink 2: (48,76) (48,77)
pause 1: x 33..63 (width 31)  y 44..79 (height 36)  sound hole px 4  single-px before 10 after 0  interior Ink 2: (48,76) (48,77)
pause 2: x 33..63 (width 31)  y 45..79 (height 35)  sound hole px 4  single-px before 10 after 0  interior Ink 2: (48,76) (48,77)
pause 3: x 33..63 (width 31)  y 44..79 (height 36)  sound hole px 4  single-px before 9 after 0  interior Ink 2: (48,76) (48,77)
flourish 0: x 33..63 (width 31)  y 43..79 (height 37)  sound hole px 4  single-px before 9 after 0  interior Ink 2: (48,76) (48,77)
flourish 1: x 33..63 (width 31)  y 44..79 (height 36)  sound hole px 4  single-px before 12 after 0  interior Ink 2: (48,76) (48,77)
flourish 2: x 33..63 (width 31)  y 44..79 (height 36)  sound hole px 4  single-px before 6 after 0  interior Ink 2: (48,76) (48,77)
flourish 3: x 33..63 (width 31)  y 43..79 (height 37)  sound hole px 4  single-px before 6 after 0  interior Ink 2: (48,76) (48,77)
flourish 4: x 33..63 (width 31)  y 44..79 (height 36)  sound hole px 4  single-px before 9 after 0  interior Ink 2: (48,76) (48,77)
flourish 5: x 33..63 (width 31)  y 45..79 (height 35)  sound hole px 4  single-px before 7 after 0  interior Ink 2: (48,76) (48,77)
flourish 6: x 33..63 (width 31)  y 44..79 (height 36)  sound hole px 4  single-px before 8 after 0  interior Ink 2: (48,76) (48,77)
flourish 7: x 33..63 (width 31)  y 44..79 (height 36)  sound hole px 4  single-px before 9 after 0  interior Ink 2: (48,76) (48,77)
```
