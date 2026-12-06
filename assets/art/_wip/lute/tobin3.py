#!/usr/bin/env python3
"""Old Tobin, round 3: continues the round 2 layer build, now authored in
cell coordinates (96 x 80 cell, anchor (48, 79)).

Every part is a hand-placed letter layer. Parts are painted back to front
with per-frame offsets; the Ink outline is then added outside the
silhouette only, so interior separations use local darks (W1, W2, H2, L1).
The lute neck is drawn as a 2 px rod (lit upper edge, dark under edge)
from the bowl to a bent-back pegbox, so it can be re-angled for the
flourish lift.
"""
import json
import os
import sys

import numpy as np
from PIL import Image

PAL = {
    "K": "0E0A12",  # N1 Ink
    "o": "1C1622",  # N2 Soot (sound hole)
    "r": "2E2536",  # N3 Umbra
    "R": "463B4F",  # N4 Dusk (trouser shadow, far shin)
    "q": "6A5E6E",  # N5 Ash (trousers)
    "g": "988C94",  # N6 Pewter (thigh light, hair shadow, string)
    "h": "CBBFB8",  # N7 Bone (hair, brows, moustache)
    "H": "F4EDE1",  # N8 Candle (moustache light)
    "n": "3A1F1A",  # W1 Char
    "w": "5C3324",  # W2 Dark oak
    "a": "85502F",  # W3 Oak
    "A": "B07444",  # W4 Tan
    "B": "D9A066",  # W5 Honey
    "1": "2A140F",  # H1
    "2": "5E2A12",  # H2
    "3": "A84A18",  # H3
    "4": "E07B23",  # H4
    "5": "FFB54D",  # H5 (patron rim)
    "c": "25381F",  # L1 Moss dark
    "C": "4F6B2E",  # L2 Moss
}
CELL = (96, 80)
ANCHOR = (48, 79)


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


class Layer:
    """Rows of letters with the top-left at cell (x0, y0); '.' is clear."""

    def __init__(self, x0, y0, rows):
        self.x0, self.y0, self.rows = x0, y0, rows

    def paint(self, g, dx=0, dy=0, shift=None, clip=None):
        for j, row in enumerate(self.rows):
            for i, c in enumerate(row):
                if c in ". ":
                    continue
                x, y = self.x0 + i, self.y0 + j
                if clip is not None and not clip(x, y):
                    continue
                sx, sy = shift(x, y) if shift else (0, 0)
                yy, xx = y + dy + sy, x + dx + sx
                if 0 <= yy < CELL[1] and 0 <= xx < CELL[0]:
                    g[yy, xx] = c


def L(x0, y0, text):
    return Layer(x0, y0, text.strip("\n").split("\n"))


# Parts
# Stool: seat plank (W2, W1 end grain) under the coat, splayed legs whose
# feet show below the coat hem; each leg is W3 lit side, W2, W1 shadow side
# so it sits against the far shin without an Ink seam.
STOOL = L(36, 68, """
..............
.wwwwwwwwwwwwn
.aw.........an
.aw........awn
.aw........awn
.aw........awn
.aw........awn
aw..........awn
aw..........awn
aw..........awn
aw..........awn
aw..........awn
""")
# The seat's front corner juts out past the coat skirt under the lute.
SEAT_FRONT = L(45, 68, """
aaaaa
wwwwn
""")

# Far leg: shin behind the near shin (N4, one step darker), boot set one
# pixel back with a W2 top so the two boots separate.
FAR_LEG = L(48, 63, """
..RRRRR
..RRRRR
..RRRRn
..RRRqn
..RRRqn
..RRRqn
..RRRqn
..RRRqn
..RRRqn
..RRRqn
..RRRqn
..RRRqn
.wwwww.
wwwwwww
wnnnnnn
nnnnnnn
nnnnnnn
""")

# Coat: stooped back with a hump at x 37..40, patched (H3 / H2, so brown
# means lute), L1 only down the back edge, under the strumming arm and on
# the hem. The skirt drapes over the stool.
COAT = L(35, 51, """
...555..........
..5CCC5.........
.5CCCCCC55......
.5CCCCCCCCCCCC..
.5CCCCCCCCCCCCC.
.cCCCCCCCCCCCCCc
.cCCCCCCCCCCCCCc
.cCCCCCCCCCCCCCc
.cC332CCCCCCCCCc
.cC322CCCCCCCCCc
.cC222CCCCCCCCc.
.cCCCCCCCCCCCc..
.cCCCCCCCCCCCc..
.cCCCCCCCCCCCc..
.cCCCCCCCCCCCc..
.cCCCCCCCCCCc...
.cCCCCC332CCc...
.cCCCCC322CCc...
.cCCCCC222CCc...
.cCCCCCCCCCCc...
.cCcCCCCCCCcc...
.ccccCCCCCccc...
..cccccccccc....
""")

# Near leg: thigh rising to the knee (a low stool), N6 top plane, N5, N4
# underside, H5 knee rim; shin (W1 split against the far shin, N4 back,
# N5 front); boot (W3 top).
NEAR_LEG = L(44, 60, """
...........gg55
.qqqqqqqqqqgqq5
.qqqqqqqqqqqqqq
.RRRRRRRRRqqqqq
..........nRqqq
..........nRqqq
..........nRqqq
..........nRqqq
..........nRqqq
..........nRqqq
..........nRqqq
..........nRqqq
..........nRqqq
..........nRqqq
..........nRqqq
...........waaaw
...........waaaaaa
...........wwwwwaaa
...........wwwwwwww
...........nnnnnnnn
""")
TOE_X = 59   # near boot pixels at x >= TOE_X lift on the toe tap

# Lute bowl: pear tilted 45 degrees on the lap, pushed out over the thigh.
# Soundboard lit from the top: W5 top plane, W4 middle, W3 lower plane
# (where the strum lands, so the hand reads against it), H5 rim on the
# upper edges, W2 / W1 where the bowl turns under. N2 sound hole, W1
# bridge, one N6 string line from the bridge through the hole to the neck.
BOWL = L(43, 57, """
......5555n..
....55BBBBAw.
...5ABBBooAwn
..5AABBBooAw.
.5AAAABgBAan.
5AAAAAgAAAan.
5AaaagAAaawn.
naaagaaaawn..
naannaaawwn..
.nwaaaawwn...
..nnnnnnn....
""")

# Lute neck: a 2 px rod, H5 lit upper edge (the rim on the top of the
# instrument) and W2 under edge, from the bowl's narrow end to a bent-back
# W1 / W2 pegbox with two small W4 pegs. NECKS[k] = neck_layer(start x,
# start y, steps).
PEGBOX = [
    # bent back: the head kinks off the 45 degree neck to near vertical,
    # W2 / W1, with two W4 wooden pegs on its back edge (one 2 px cluster,
    # deliberately not the brightest pixels on the figure).
    "Aw",
    "An",
    "wn",
]


def neck_layer(x0, y0, steps, lit="5", dark="w"):
    """Neck rod from (x0, y0): each step is 'd' (one column right and one
    row up, 45 degrees) or 'u' (one row up only, steeper). Two pixels per
    row, lit on the upper-left edge. The pegbox sits on the last row."""
    g = {}
    x, y = x0, y0
    for k, s in enumerate(steps):
        g[(x, y)] = lit
        g[(x + 1, y)] = dark
        if s == "d":
            x += 1
        y -= 1
    tx, ty = x - 1 + (1 if steps[-1] == "d" else 0), y
    for j, row in enumerate(PEGBOX):
        for i, c in enumerate(row):
            if c != ".":
                g[(tx + i, ty - len(PEGBOX) + 1 + j)] = c
    xs = [p[0] for p in g]; ys = [p[1] for p in g]
    xa, ya = min(xs), min(ys)
    out = []
    for yy in range(ya, max(ys) + 1):
        out.append("".join(g.get((xx, yy), ".") for xx in range(xa, max(xs) + 1)))
    return Layer(xa, ya, out)


NECKS = {
    # 45 degrees from the bowl to the pegbox (pegbox top row 49)
    "base": neck_layer(54, 57, "dddddd"),
    # flourish lift: the neck tilts steeper, pegbox 2 px higher (top row 47)
    "lift": neck_layer(54, 57, "ddudduud"),
}

# Far (fretting) arm: a green coat sleeve from behind the chest to a small
# hand gripping the neck. H5 rim on the sleeve top, L1 underside. The
# sleeve follows the hand up the neck on the chord change.
FAR_SLEEVE = {
    0: L(50, 54, """
.555C
CCCCC
.cccc
"""),
    1: L(50, 53, """
...555
.5555C
CCCCCC
.cccc.
"""),
    "lift": L(50, 53, """
...55.
.5555C
CCCCCC
.cccc.
"""),
}
FRET = {
    # fingers over the neck (front): W5 knuckles over W4. Two chord
    # positions on the base neck, one on the lifted neck.
    0: L(55, 54, """
BB
AA
"""),
    1: L(56, 53, """
BB
AA
"""),
    "lift": L(56, 53, """
BB
AA
"""),
}

# Scarf: wound high round the throat, the front tucked under the beard,
# a tail hanging from the knot down the chest. H4 fill, H3 folds, H2 under
# the jaw, H5 only on the lit top edge at the back of the neck. Its top
# row sits under the head's hair and only shows when the head lifts.
SCARF = L(40, 50, """
..555..........
.54444.........
5444422........
443444434432222
.33433343332...
""")
TAIL = {
    "N": L(47, 55, """
43
33
2.
"""),
    "L": L(47, 55, """
43
.3
.2
"""),
    "R": L(46, 55, """
.4
33
2.
"""),
}

# Head: bald crown (H5 rim, a 2 px W5 shine, W4 mass), grey side hair,
# Bone brow, closed W1 eye, nose, moustache over a closed mouth (N6).
HEAD = L(42, 44, """
....55555....
...5AABBA55..
..5AAAAAAAA5.
..hgAAAAhhhA.
.hhgaAAAnnAA.
.hggaAAAaaAAA
gggaaAAhhhHHA
...aaAhhhhhhh
....aaAhhggg.
""")
# Throat under the jaw (shows when the head lifts).
CHIN = L(46, 52, """
22222222
222.....
""")

# Near (strumming) arm: shoulder and upper arm, then a forearm drawn from
# the elbow to the wrist, then the hand.
UPPER_ARM = L(39, 53, """
.555..
5CCCC.
cCCCCC
cCCCCC
cCCCCC
cCCCCc
cCCCc.
.cCCc.
..cc..
""")
ELBOW = (40, 61)        # forearm start (core row)
HANDS = {
    # compact strumming hand: H5 rim on the knuckles, W5, W4, and a W1
    # cast shadow under it, so it reads over coat and soundboard alike
    "fist": ["55.", "BBA", "nnw"],
    # on the strings after the stroke: the same cluster, shadow on the board
    "low": ["55.", "BBA", "nnw"],
    # open palm, fingers up ("wait"), and the same tilted back a pixel
    # open hand lifted off the strings, fingers spread up ("wait")
    "palm": ["5.5.", "B5B5", "BBBA", ".AAw"],
    "palm2": [".5.5", "5B5B", "BBBA", ".AAw"],
}
ARM_POSES = {
    # name: (wrist x, wrist core row, hand, hand x, hand y)
    "U2": (42, 58, "fist", 43, 56),
    "U": (42, 59, "fist", 43, 57),
    "M": (42, 59, "fist", 43, 57),
    "D": (45, 63, "low", 46, 62),
    "L": (46, 64, "low", 47, 63),
    "P0": (42, 59, "palm", 43, 56),
    "P1": (42, 58, "palm", 43, 55),
    "P2": (42, 58, "palm2", 43, 55),
}


def arm_layer(name):
    wx, wy, hand, hx, hy = ARM_POSES[name]
    g = {}
    ex, ey = ELBOW
    n = max(1, abs(wx - ex))
    prev = None
    for i in range(n + 1):
        x = ex + i
        yc = round(ey + (wy - ey) * i / n)
        lo = yc if prev is None else min(prev, yc)
        hi = yc if prev is None else max(prev, yc)
        for y in range(lo - 1, hi + 1):
            g[(x, y)] = "C"
        g[(x, hi + 1)] = "c"
        prev = yc
    for j, row in enumerate(HANDS[hand]):
        for i, c in enumerate(row):
            if c != ".":
                g[(hx + i, hy + j)] = c
    xs = [p[0] for p in g]; ys = [p[1] for p in g]
    x0, y0 = min(xs), min(ys)
    rows = []
    for y in range(y0, max(ys) + 1):
        rows.append("".join(g.get((x, y), ".") for x in range(x0, max(xs) + 1)))
    return Layer(x0, y0, rows)


ARMS = {k: arm_layer(k) for k in ARM_POSES}

# Flourish fling: the whole near arm thrown straight out over the top of the
# bowl, open hand beyond the knee line (outside the silhouette). Drawn with
# the shoulders leaned one pixel in. The neck passes behind the sleeve.
ARMS["fling"] = L(40, 53, """
..555...................
.5CCC55...........5.5.5.
.cCCCCCCCCCCCCCCCCB5B5B.
..cCCCCCCCCCCcccccBBBBA.
...cccccccccc......AAw..
""")
# The frame before: the hand already out, a W5 smear trailing back along
# the top of the bowl (one smear per swing).
ARMS["flingsmear"] = L(40, 53, """
..555...................
.5CCC55..........BB.....
.cCCCCCCCCCCCCBBBBBBB55.
..cCCCCCCCCCCc....BBBBBA
...cccccccccc......AAAw.
""")
# Hand to the throat: forearm a clean diagonal from the elbow (L2 upper
# half, L1 underside), the hand on the scarf with an H5 rim on its top and a
# W1 edge against the scarf.
ARMS["T"] = L(39, 52, """
......555n
.....5BBBn
....CCAAn.
...CCccn..
..CCcc....
.CCcc.....
CCcc......
Ccc.......
cc........
""")


def blank():
    return np.full((CELL[1], CELL[0]), ".", dtype="<U1")


def compose(f):
    """f: dict(sh=shoulder lean dx, hd=(dx, dy) head, arm pose, fret
    (chord position 0 or 1), toe lift, tail (scarf tip N / L / R), neck
    (base or lift), tilt (bow), eye_open)"""
    g = blank()
    sh = f.get("sh", 0)
    hx, hy = f.get("hd", (0, 0))
    arm = f.get("arm", "U")
    STOOL.paint(g)
    FAR_LEG.paint(g)
    COAT.paint(g, shift=lambda x, y: (sh if y <= 57 else 0, 0))
    SEAT_FRONT.paint(g)
    toe = f.get("toe", 0)
    NEAR_LEG.paint(g, shift=lambda x, y: (0, -min(toe, (x - TOE_X) // 2 + 1))
                   if toe and y >= 75 and x >= TOE_X else (0, 0))
    neck = f.get("neck", "base")
    fret = "lift" if neck == "lift" else f.get("fret", 0)
    FAR_SLEEVE[fret].paint(g)
    TAIL[f.get("tail", "N")].paint(g, dx=sh)
    BOWL.paint(g)
    NECKS[neck].paint(g)
    FRET[fret].paint(g)
    if arm not in ("fling", "flingsmear"):
        UPPER_ARM.paint(g, shift=lambda x, y: (sh if y <= 56 else 0, 0))
    SCARF.paint(g, dx=sh)
    if arm in ("fling", "flingsmear"):
        ARMS[arm].paint(g, dx=sh)
    elif arm != "T":
        ARMS[arm].paint(g)
    tilt = f.get("tilt", 0)
    CHIN.paint(g, dx=hx)
    HEAD.paint(g, dx=hx, dy=hy)
    if tilt:
        HEAD.paint(g, dx=hx, dy=hy + tilt, clip=lambda x, y: x >= 49 and y >= 47)
    if f.get("eye_open"):
        g[48 + hy + tilt, 50 + hx] = "a"
        g[48 + hy + tilt, 51 + hx] = "K"
    if arm == "T":   # the hand rests on the scarf at his throat
        ARMS["T"].paint(g)
    return g


def merge_orphans(g):
    """Clean-up pass: a pixel whose colour no 8-neighbour shares (Ink
    excluded) takes the most common neighbouring fill colour."""
    out = g.copy()
    H, W = g.shape
    for y in range(H):
        for x in range(W):
            c = g[y, x]
            if c in ".K":
                continue
            nb = [g[y + dy, x + dx] for dx in (-1, 0, 1) for dy in (-1, 0, 1)
                  if (dx or dy) and 0 <= y + dy < H and 0 <= x + dx < W]
            if any(PAL.get(n) == PAL.get(c) for n in nb if n not in ".K"):
                continue
            fills = [n for n in nb if n not in ".K"]
            if fills:
                # ties break on the letter, so the build is deterministic
                out[y, x] = max(sorted(set(fills)), key=fills.count)
    return out


def outline(g):
    solid = g != "."
    out = g.copy()
    H, W = g.shape
    for y in range(H):
        for x in range(W):
            if solid[y, x]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                yy, xx = y + dy, x + dx
                if 0 <= yy < H and 0 <= xx < W and solid[yy, xx]:
                    out[y, x] = "K"
                    break
    return out


def to_img(g):
    H, W = g.shape
    a = np.zeros((H, W, 4), np.uint8)
    for y in range(H):
        for x in range(W):
            c = g[y, x]
            if c != ".":
                a[y, x] = rgb(PAL[c]) + (255,)
    return Image.fromarray(a)


def cell(f, clean=True):
    g = outline(compose(f))
    return to_img(merge_orphans(g) if clean else g)


def F(**k):
    return k


IDLE = [F(arm=a, toe=t, sh=s_, hd=(hx, hy), tail=tl, fret=fr) for a, t, s_, hx, hy, tl, fr in zip(
    ["U", "U2", "D", "L", "M", "U2", "D", "L"],
    [1, 2, 0, 0, 1, 2, 0, 0],          # toe lifts, taps down on the strum
    [0, 0, 0, 0, 1, 1, 1, 1],          # shoulders sway towards the hearth
    [0, 0, 0, 0, 1, 1, 1, 1],          # head sways with them (x moves alone)
    [0, 0, 1, 0, 0, 0, 1, 0],          # head dips on each down-strum (y alone)
    "RNNNLNNN",                        # scarf tail tip trails each sway
    [0, 0, 1, 1, 0, 0, 1, 1])]         # chord change on the fret hand

ANIMS = {
    "idle_play": {"loop": True, "frame_ms": [150] * 8, "frames": IDLE},
    # nod (his stand-in for talk): lift, bow with the face dropping more
    # than the crown, hold, then exactly idle frame 0.
    "nod": {"loop": False, "frame_ms": [120, 120, 120, 120], "frames": [
        F(arm="U2", toe=2, hd=(0, -1)),
        F(arm="D", toe=0, hd=(0, 1), tilt=1, fret=1),
        F(arm="L", toe=0, hd=(0, 1), tilt=1, fret=1),
        dict(IDLE[0])]},
    # pause: the strum hand lifts just off the strings and opens, palm out
    # (wait), eye open on the listener. Frame 0 starts where idle's hand is.
    "pause": {"loop": True, "frame_ms": [120, 300, 300, 160], "frames": [
        F(arm="P0", eye_open=1),
        F(arm="P1", eye_open=1),
        F(arm="P2", eye_open=1, hd=(0, 1)),
        F(arm="P0", eye_open=1, toe=1)]},
    # flourish (signature gesture): anticipation, a big strum, the hand flung
    # out past the knee with a smear while the neck lifts, a hold, then the
    # hand to the scarf at his throat and a bow (360 ms), back to the strings.
    "flourish": {"loop": False, "frame_ms": [120, 80, 80, 240, 160, 360, 140, 120], "frames": [
        F(arm="U2", toe=2, hd=(0, -1)),
        F(arm="L", toe=0, fret=1),
        F(arm="flingsmear", sh=1, toe=0, tail="L", hd=(1, 0), neck="lift"),
        F(arm="fling", sh=1, toe=0, hd=(1, -1), neck="lift"),
        F(arm="T", toe=0, tail="R", fret=1),
        F(arm="T", toe=0, hd=(0, 1), tilt=1, fret=1),
        F(arm="M", toe=1),
        dict(IDLE[0])]},
}
FILES = {"idle_play": "patron_lute-player_idle-play_strip08.png",
         "nod": "patron_lute-player_nod_strip04.png",
         "pause": "patron_lute-player_pause_strip04.png",
         "flourish": "patron_lute-player_flourish_strip08.png"}


def strips():
    out = {}
    for name, a in ANIMS.items():
        cells = [cell(f) for f in a["frames"]]
        s_ = Image.new("RGBA", (CELL[0] * len(cells), CELL[1]), (0, 0, 0, 0))
        for i, c in enumerate(cells):
            s_.paste(c, (i * CELL[0], 0))
        out[name] = (s_, cells)
    return out


def sprite_json():
    anims = {}
    for name, a in ANIMS.items():
        n = len(a["frames"])
        ms = a["frame_ms"]
        anims[name] = {"file": FILES[name], "frames": n, "fps": round(1000 * n / sum(ms), 2),
                       "loop": a["loop"], "frame_ms": ms}
    anims["idle"] = dict(anims["idle_play"])
    order = ["idle_play", "nod", "pause", "idle", "flourish"]
    return {"cell": list(CELL), "anchor": list(ANCHOR), "anims": {k: anims[k] for k in order}}


if __name__ == "__main__":
    out_dir = sys.argv[1] if len(sys.argv) > 1 else "/tmp/lute3/out"
    os.makedirs(out_dir, exist_ok=True)
    for name, (s_, cells) in strips().items():
        s_.save(os.path.join(out_dir, FILES[name]))
        for i, c in enumerate(cells):
            bb = c.getbbox()
            print(name, i, "bbox", bb, "height", bb[3] - bb[1], "width", bb[2] - bb[0])
    json.dump(sprite_json(), open(os.path.join(out_dir, "sprite.json"), "w"), indent=2)
    print("written", out_dir)
