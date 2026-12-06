#!/usr/bin/env python3
"""Old Tobin, round 2: redrawn from scratch on a 30 x 38 grid at seated
scale (about 38 px with the stool, 28 px wide).

Every part is a hand-placed letter layer in grid coordinates (x 0..29,
y 0..37; grid row 37 is cell row 79, the anchor row). Parts are painted
back to front with per-frame offsets; the Ink outline is then added outside
the silhouette. Rims (H5) and interior lines are drawn by hand in the
layers, so they move with their part.
"""
import json
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "../../../.."))

PAL = {
    "K": "0E0A12",  # N1 Ink
    "o": "1C1622",  # N2 Soot (soundhole)
    "r": "2E2536",  # N3 Umbra
    "R": "463B4F",  # N4 Dusk (trousers)
    "q": "6A5E6E",  # N5 Ash (trousers top plane)
    "g": "988C94",  # N6 Pewter (hair shadow)
    "h": "CBBFB8",  # N7 Bone (hair, brows, moustache, pegs)
    "H": "F4EDE1",  # N8 Candle (moustache top)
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
    "6": "FFE8B0",  # H6
    "c": "25381F",  # L1 Moss dark
    "C": "4F6B2E",  # L2 Moss
    "v": "94B04A",  # L3 Lichen (shoulder light only)
}
GW, GH = 30, 39
BASE = 1  # spare top row so a lifted head keeps its outline
CELL = (96, 80)
ANCHOR = (48, 79)
OX = 33   # cell x of grid x 0
OY = 41   # cell y of grid y 0


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


class Layer:
    """Rows of letters placed at (x0, y0); '.' is transparent."""

    def __init__(self, x0, y0, rows):
        self.x0, self.y0, self.rows = x0, y0, rows

    def paint(self, g, dx=0, dy=0, rowshift=None, clip=None):
        for j, row in enumerate(self.rows):
            for i, c in enumerate(row):
                if c in ". ":
                    continue
                y = self.y0 + j
                x = self.x0 + i
                if clip is not None and not clip(x, y):
                    continue
                sx, sy = rowshift(x, y) if rowshift else (0, 0)
                yy, xx = y + dy + sy + BASE, x + dx + sx
                if 0 <= yy < GH and 0 <= xx < GW:
                    g[yy, xx] = c


def L(x0, y0, text):
    rows = [r for r in text.strip("\n").split("\n")]
    return Layer(x0, y0, rows)


# ------------------------------------------------------------------ parts
# Stool: seat front visible under the thigh, legs splayed, a rung.
STOOL = L(4, 24, """
.AAAAAAAAAAA
.wwwwwwwwwww
.aw.....aw.
.aw.....aw.
.aw.....aw.
.aw.....aw.
.aw.....aw.
.awwwwwwaw.
aw.......aw
aw.......aw
aw.......aw
aw.......aw
aw.......aw
""")

# Far leg: shin behind the near shin, boot planted.
FAR_LEG = L(15, 23, """
.RRRRR
..RRRR
..RRR.
..RRR.
..RRR.
..RRR.
..RRR.
..RRR.
..RRR.
..RRR.
.waaw.
.wwwww
wwwwww
nnnnnn
""")

# Coat: hunched back, waist tuck over the stool, flared hem. Patches are
# 3 x 3 (W4 top, W3 body, W2 bottom). L3 only on the shoulder peak.
COAT = L(3, 10, """
..555CCC.......
.5vvCCCCCCC....
5CCCCCCCCCCCcc.
5CCCCCCCCCCCcc.
5CCCCCCCCCCCccc
5CCCCCCCCCCCccc
5CCCCCcCCCCCccc
cCAAACcCCCCCccc
.caaaCCcCCCCcc.
.cwwwCCcCCCCc..
..cCCCCCcCCCc..
..cCCCCCcCCc...
..cCCCCCCcCc...
..cCCCCCCcc....
.cCCCCCCCc.....
.cCAAACCcc.....
cCCaaaCcc......
cCCwwwCc.......
cCcCCCCc.......
cccccccc.......
cc..ccc........
""")

# Near leg: thigh (top plane N5, warm W1 underside), knee, shin, boot.
NEAR_LEG = L(10, 20, """
.qqqqqqqqqqqq55.
.qqqqqqqqqqqqq5.
.RRRRRRRRRRRRRq.
.nnnnnnnnnnRRRq.
..........nRRRq.
...........nRRq.
...........nRRq.
...........nRRq.
...........nRRq.
...........nRRq.
...........nRRq.
...........nRRq.
...........nRRq.
..........nwaaw..
..........nwwwwaa
..........nwwwwwwa
..........nnnnnnnn
""")
TOE_X = 24   # near boot pixels at grid x >= TOE_X lift on the toe tap

# Lute: soundboard W3 with W4 / W5 light upper left, W2 lower edge, W1
# where it sits on the thigh, N2 soundhole, W1 bridge. H5 only as the rim
# on its upper right edge. Neck at about 32 degrees, lit edge W5, underside
# W2; pegbox bent back (down and right) with N7 pegs.
LUTE = L(9, 9, """
...................
...............BBa.
..............Bwwahh
............BBw..wh.
..........BBww......
.......BBBww........
....AAAAwww.........
..BAAaaaa5..........
.BAaaaaaaa5.........
.Aaaaooaaaw.........
.aaaaooaaaw.........
.aaaaaaaaww.........
..annaaaww..........
...wwwwwn...........
""")

# Scarf: wound at the throat. Shadow (H2) under the jaw, H4 fill, H3
# diagonal stripes, H5 on the lit top edge at the back of the neck only.
SCARF = L(7, 8, """
..555.......
.54444222...
.4434443443.
.34434434433
..33333333..
""")
# Scarf tail at the knot, hanging down the back of the shoulder. It moves
# with the shoulders, but its tip trails one frame behind: "L" when the
# shoulders have just moved right, "R" when they have just moved back.
TAILS = {
    "N": L(4, 12, """
44
43
43
33
"""),
    "L": L(3, 12, """
.44
.43
43.
33.
"""),
    "R": L(4, 12, """
44.
43.
.43
.33
"""),
}

# Head: bald crown, grey side hair, Bone brow, closed W1 eye, nose,
# moustache over a closed mouth.
HEAD = L(9, 0, """
...55555...
..5BBBAA55.
.5BBAAAAAA5
.hgAAAAhhhA
hhgaAAAnnAA
hggaAAAaaAAA
.gaaAAhhHHHA
..aaAhhhhhhh
...aaAhh.gg.
""")

# Throat under the jaw (shows when the head lifts).
CHIN = L(12, 7, """
22222
2222.
""")

# Strum arm (near arm): a fixed upper arm and a forearm drawn from the
# elbow to the wrist (H5 rim on top, L2 core, L1 underside), then a hand.
UPPER_ARM = L(6, 11, """
.55...
5CCC5.
cCCCCC
cCCCCC
cCCCCC
.cCCCC
.cCCCC
..ccc.
""")
ELBOW = (9, 16)         # forearm start (core row)
HANDS = {
    # compact hand: W5 knuckles, W4 body, W1 underside against the lute
    "fist": [".BB", "BAA", ".nn"],
    # down-stroke smear (one per swing): 2 x 5 streak
    "smear": ["BB", "BA", "BA", "BA", "nn"],
    # open palm, fingers up, facing out ("wait")
    "palm": [".B.B", "BBBB", "BAAA", ".nnA"],
    # palm tilted back a pixel (pause hold)
    "palm2": ["B.B.", "BBBB", "BAAA", ".nnA"],
    # flung out after the flourish strum
    "fling": ["BBB", "AAA", "nn."],
}
ARM_POSES = {
    # name: (wrist x, wrist core row, hand, hand x, hand y)
    "U2": (14, 15, "fist", 15, 14),
    "U": (14, 16, "fist", 15, 15),
    "M": (14, 16, "fist", 15, 16),
    "L": (12, 18, "fist", 13, 18),
    "D": (13, 17, "smear", 14, 16),
    "P0": (17, 17, "palm", 18, 15),
    "P1": (20, 17, "palm", 21, 15),
    "P2": (20, 17, "palm2", 21, 15),
    "O": (20, 17, "fling", 21, 16),
    "OS": (18, 17, "smear", 19, 15),
    "T": (12, 12, "fist", 12, 10),
    "P3": (15, 17, "palm", 16, 15),
}


def arm_layer(name):
    wx, wy, hand, hx, hy = ARM_POSES[name]
    g = {}
    ex, ey = ELBOW
    n = max(1, wx - ex)
    prev = None
    for i in range(n + 1):
        x = ex + i
        yc = round(ey + (wy - ey) * i / n)
        lo = yc if prev is None else min(prev, yc)
        hi = yc if prev is None else max(prev, yc)
        for y in range(lo, hi + 1):
            g[(x, y)] = "C"
        top = lo - 1
        if g.get((x, top)) != "C":
            g[(x, top)] = "5" if i < 5 else "C"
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
# hand to the throat: drawn by hand, forearm raised in front of the chest
ARMS["T"] = L(7, 10, """
...BB.
..BBAA
.5CCnn
5CCCc.
cCCCc.
cCCc..
.cc...
""")

# Fret hand on the neck (far hand; forearm hidden behind the lute). Two
# chord positions along the neck.
FRET = {
    0: L(20, 11, """
.BB
BBAA
.aa
"""),
    1: L(19, 12, """
.BB
BBAA
.aa
"""),
}


def blank():
    return np.full((GH, GW), ".", dtype="<U1")


UPPER_DY = 1   # everything above the lap sits one row lower than authored


def compose(f):
    """f: dict(sh=shoulder dx, hd=(dx, dy) head, arm, fret, toe, tail)"""
    g = blank()
    sh = f.get("sh", 0)
    hx, hy = f.get("hd", (0, 0))
    U = UPPER_DY
    STOOL.paint(g)
    FAR_LEG.paint(g)
    # coat: rows above the waist lean with the shoulders
    COAT.paint(g, dy=U, rowshift=lambda x, y: (sh if y <= 15 else 0, 0))
    toe = f.get("toe", 0)
    NEAR_LEG.paint(g, rowshift=lambda x, y: (0, -min(toe, (x - TOE_X) // 2 + 1)) if toe and y >= 32 and x >= TOE_X else (0, 0))
    LUTE.paint(g, dy=U)
    UPPER_ARM.paint(g, dy=U, rowshift=lambda x, y: (sh if y <= 13 else 0, 0))
    TAILS[f.get("tail", "N")].paint(g, dx=sh, dy=U)
    arm = f.get("arm", "U")
    if arm != "T":
        ARMS[arm].paint(g, dy=U)
    FRET[f.get("fret", 0)].paint(g, dy=U)
    SCARF.paint(g, dx=sh, dy=U)
    if arm == "T":   # the hand rests on the scarf at his throat
        ARMS[arm].paint(g, dy=U)
    tilt = f.get("tilt", 0)
    CHIN.paint(g, dx=hx, dy=U)
    HEAD.paint(g, dx=hx, dy=hy + U)
    if tilt:
        # the face (brow down) drops one more row than the crown: a bow
        HEAD.paint(g, dx=hx, dy=hy + U + tilt, clip=lambda x, y: x >= 15 and y >= 3)
    if f.get("eye_open"):
        g[4 + hy + tilt + U + BASE, 16 + hx] = "a"
        g[4 + hy + tilt + U + BASE, 17 + hx] = "K"
    return g


def merge_orphans(g):
    """Clean-up pass: a pixel whose colour no 8-neighbour shares (Ink
    excluded) takes the most common neighbouring fill colour."""
    out = g.copy()
    col = lambda c: PAL.get(c)
    for y in range(GH):
        for x in range(GW):
            c = g[y, x]
            if c in ".K":
                continue
            nb = [g[y + dy, x + dx] for dx in (-1, 0, 1) for dy in (-1, 0, 1)
                  if (dx or dy) and 0 <= y + dy < GH and 0 <= x + dx < GW]
            if any(col(n) == col(c) for n in nb if n not in ".K"):
                continue
            fills = [n for n in nb if n not in ".K"]
            if fills:
                out[y, x] = max(set(fills), key=fills.count)
    return out


def outline(g):
    solid = g != "."
    out = g.copy()
    for y in range(GH):
        for x in range(GW):
            if solid[y, x]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                yy, xx = y + dy, x + dx
                if 0 <= yy < GH and 0 <= xx < GW and solid[yy, xx]:
                    out[y, x] = "K"
                    break
    return out


def to_img(g):
    a = np.zeros((GH, GW, 4), np.uint8)
    for y in range(GH):
        for x in range(GW):
            c = g[y, x]
            if c != ".":
                a[y, x] = rgb(PAL[c]) + (255,)
    return Image.fromarray(a)


def cell(f):
    c = Image.new("RGBA", CELL, (0, 0, 0, 0))
    c.alpha_composite(to_img(merge_orphans(outline(compose(f)))), (OX, OY))
    return c


# ------------------------------------------------------------ animations
def F(**k):
    return k


IDLE = [F(arm=a, toe=t, sh=s_, hd=(hx, hy), tail=tl, fret=fr) for a, t, s_, hx, hy, tl, fr in zip(
    ["U", "U2", "D", "L", "M", "U2", "D", "L"],
    [1, 2, 0, 0, 1, 2, 0, 0],
    [0, 0, 1, 1, 1, 1, 0, 0],          # shoulders lean on 2, back on 6
    [0, 0, 0, 1, 1, 1, 1, 0],          # head follows one frame late
    [0, 0, 1, 0, 0, 0, 1, 0],          # head dips on each down-strum
    "NNLNNNRN",                        # scarf tail tip trails the lean
    [0, 0, 1, 1, 0, 0, 1, 1])]         # chord change on the fret hand

ANIMS = {
    "idle_play": {"loop": True, "frame_ms": [150] * 8, "frames": IDLE},
    # nod (his stand-in for talk): lift, bow with the face dropping more
    # than the crown, hold, then exactly idle frame 0. Strum and toe go on.
    "nod": {"loop": False, "frame_ms": [120, 120, 120, 120], "frames": [
        F(arm="U2", toe=2, hd=(0, -1)),
        F(arm="D", toe=0, hd=(0, 1), tilt=1, fret=1),
        F(arm="L", toe=0, hd=(0, 1), tilt=1, fret=1),
        dict(IDLE[0])]},
    # pause: the strum hand leaves the strings, bent elbow, open palm out
    # (wait), eyes open on the listener.
    "pause": {"loop": True, "frame_ms": [120, 300, 300, 160], "frames": [
        F(arm="P0", eye_open=1),
        F(arm="P1", eye_open=1),
        F(arm="P2", eye_open=1, hd=(0, 1)),
        F(arm="P3", eye_open=1)]},
    # flourish (signature gesture): a big last strum flung out, a hold,
    # then the hand to the scarf at his throat and a small bow, back to
    # the strings. The voice he lost, told without it.
    "flourish": {"loop": False, "frame_ms": [120, 80, 80, 240, 160, 360, 140, 120], "frames": [
        F(arm="U2", toe=2, hd=(0, -1)),
        F(arm="D", toe=0, sh=1, tail="L"),
        F(arm="OS", toe=0, sh=1, tail="L", hd=(1, 0)),
        F(arm="O", toe=0, sh=1, hd=(1, -1)),
        F(arm="T", toe=0, tail="R", hd=(0, 0), fret=1),
        F(arm="T", toe=0, hd=(0, 1), tilt=1, fret=1),
        F(arm="M", toe=1, hd=(0, 0)),
        dict(IDLE[0])]},
}
FILES = {"idle_play": "patron_lute-player_idle-play_strip08.png",
         "nod": "patron_lute-player_nod_strip04.png",
         "pause": "patron_lute-player_pause_strip02.png",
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
    out_dir = sys.argv[1] if len(sys.argv) > 1 else "/tmp/lute/out"
    os.makedirs(out_dir, exist_ok=True)
    for name, (s_, cells) in strips().items():
        s_.save(os.path.join(out_dir, FILES[name]))
        for i, c in enumerate(cells):
            bb = c.getbbox()
            print(name, i, "bbox", bb, "height", bb[3] - bb[1], "width", bb[2] - bb[0])
    json.dump(sprite_json(), open(os.path.join(out_dir, "sprite.json"), "w"), indent=2)
    print("written", out_dir)
