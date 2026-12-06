#!/usr/bin/env python3
"""Old Tobin, round 4: the final clean-up pass on the round 3 layer build
(cell 96 x 80, anchor (48, 79)), against both round 3 critic verdicts.

What changed from round 3:
- One static BODY layer (coat, stool, both legs) drawn by hand in cell
  coordinates. The back is a stoop: from the back of the neck (row 50) the
  outline slopes out to a hump at x 33 over rows 56 to 59 and tucks in to
  x 37 by rows 66 to 70. The coat tail sags
  to row 74 at the back over a 2 px stool seat (W4 top, W2 under) that
  shows 2 px past the tail and again in front of the hem; two splayed
  stool legs; the front leg is split from the boots by a transparent gap.
  The knee sits 3 px lower (H5 knee rim on row 63). Everything ends on
  row 78 so the outline pass lays a solid Ink sole on row 79.
- Coat in four tones: H5 rim on the hump, L3 under it and along the sleeve
  top, L2 body, L1 back and lower third, N3 pockets under the lute.
  Patches are fixed brown 3 x 3 squares (W4 corner, W3, W2 bottom row).
- The coat never sways, so the back edge cannot notch; head, scarf and
  scarf tail sway. Head and scarf sit 1 px further forward and down.
- Lute body one step darker than the hands (W4 top with a 3 px W5 shine,
  W3, W2), sound hole moved to (49..50, 61..62) with the string through it.
- Strumming hand W5 with an H5 top and a W3 underside, a 1 px cast shadow
  on the lute, an L1 cuff at the wrist and, on downstrokes, an H5 top
  edge on the forearm with L1 under it. Longer strum travel.
- Flourish: a solid open palm (no gaps, no checker) and the hand-to-throat
  arm as a single sleeve.
"""
import json
import os
import sys

import numpy as np
from PIL import Image

PAL = {
    "K": "0E0A12",  # N1 Ink
    "e": "0E0A12",  # N1 Ink, the open eye's pupil (kept by every pass)
    "o": "1C1622",  # N2 Soot (sound hole, open eye)
    "r": "2E2536",  # N3 Umbra (coat pockets, trouser seam)
    "R": "463B4F",  # N4 Dusk (far shin, thigh underside)
    "q": "6A5E6E",  # N5 Ash (trousers)
    "g": "988C94",  # N6 Pewter (shin light, hair shadow, string)
    "h": "CBBFB8",  # N7 Bone (hair, brows, moustache)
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
    "G": "94B04A",  # L3 Lichen (coat light, under the rim only)
}
CELL = (96, 80)
ANCHOR = (48, 79)
HEAD0 = (1, 1)   # head, chin and scarf sit 1 px forward and down (stoop)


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


def S(segs):
    """Layer from absolute segments: {y: [(x, letters), ...]}."""
    pts = {}
    for y, row in segs.items():
        for x, s_ in row:
            for i, c in enumerate(s_):
                if c != ".":
                    pts[(x + i, y)] = c
    xs = [p[0] for p in pts]; ys = [p[1] for p in pts]
    x0, y0 = min(xs), min(ys)
    rows = ["".join(pts.get((x, y), ".") for x in range(x0, max(xs) + 1))
            for y in range(y0, max(ys) + 1)]
    return Layer(x0, y0, rows)


# Static body: stooped coat, stool and both legs (frame-independent apart
# from the toe tap). Coat: H5 rim over the hump, L3 under it, L2 body, L1
# down the back and over the lower third, N3 under the lute. Patches: W4
# corner, W3, W2 bottom row. Stool seat W4 top / W2 under with a W5 front
# corner; legs W2 shadow side, W3 hearth side. Trousers N3 seam, N4, N5,
# N6 light column; far shin N3 / N4; boots W1 to W3.
BODY = S({
    51: [(41, "55"), (43, "CCCCCCCC")],
    52: [(39, "55GG"), (43, "CCCCCCCC")],
    53: [(37, "55GG"), (41, "CCCCCCCCCC")],
    54: [(36, "5GG"), (39, "CCCCCCCCCCCC")],
    55: [(35, "5G"), (37, "CCCCCCCCCCCCCC")],
    56: [(34, "5G"), (36, "CCCCCCCCCCCCCCC")],
    57: [(34, "5c"), (36, "CCCCCCCCCCCCCC")],
    58: [(34, "cc"), (36, "AAaCCCCCCCCCCC")],
    59: [(34, "cc"), (36, "aaaCCCCCCCCCCC")],
    60: [(35, "c"), (36, "wwwCCCCCCCCCCC")],
    61: [(35, "cc"), (37, "CCCCCCCCCCC")],
    62: [(36, "cc"), (38, "CCCCCCCCCC")],
    63: [(36, "cc"), (38, "CCCCCCCCCC")],
    64: [(37, "ccc"), (40, "CCCCCCCCCC")],
    65: [(37, "cccc"), (41, "CCCCCCCCC")],
    66: [(38, "cccccc"), (44, "CCCCCC"), (50, "rRRR"), (53, "RRrrqq")],
    67: [(38, "cc"), (40, "AAa"), (43, "cccccrr"), (50, "rRRR"), (54, "rRqgq")],
    68: [(38, "cc"), (40, "aaa"), (43, "crrrrrr"), (50, "rRRR"), (54, "rRqgq")],
    69: [(38, "cc"), (40, "www"), (43, "ccrrrrc"), (50, "rRRR"), (54, "rRqgq")],
    70: [(38, "cCccccccccc"), (50, "rRRRR"), (55, "rRqgq")],
    71: [(35, "AA"), (37, "cCcccccc"), (45, "AAABB"), (50, "rRRRR"), (55, "rRqgq")],
    72: [(35, "ww"), (37, "cCccccc"), (44, "wwwwww"), (50, "rRRRR"), (55, "rRqgq")],
    73: [(37, "cCcrr"), (45, "wa"), (50, "rRRRR"), (55, "rRqgq")],
    74: [(37, "crr"), (45, "wa"), (50, "wwwwn"), (55, "waaaw")],
    75: [(38, "wa"), (45, "wa"), (49, "wwwwnn"), (55, "waaaaAA")],
    76: [(38, "wa"), (46, "wa"), (49, "nnnnnn"), (55, "wwwaaaaa")],
    77: [(37, "wa"), (46, "wa"), (49, "nnnnnn"), (55, "wwwwwwww")],
    78: [(37, "wa"), (46, "wa"), (49, "nnnnnn"), (55, "nnnnnnnn")],
})
# Near thigh rising to the knee (drawn over the far shin): N6 top plane,
# N5, H5 knee rim on the hearth side, N3 crease behind the knee.
THIGH = S({
    63: [(55, "gg55")],
    64: [(53, "qqgqq5")],
    65: [(53, "qqqqqq")],
    66: [(53, "RRrrqq")],
})
TOE_X = 59   # near boot pixels at x >= TOE_X lift on the toe tap

# Lute bowl: pear tilted 45 degrees on the lap, a step darker than skin.
# W4 top plane with a 3 px W5 shine, W3 middle, W2 lower plane, W1 where it
# turns under; H5 rim on the upper edges. N2 sound hole at (49..50,
# 61..62); one N6 string from the W1 bridge through the hole to the neck.
BOWL = L(43, 57, """
......5555n..
....55BBBAgw.
...5aAAAAgawn
..5aaAAAgAaw.
.5aaaaooAawn.
5aaaaaooaawn.
5awwwgaawwwn.
nwwwgwwwwwn..
nwwnnwwwwwn..
.nwwwwwwwn...
..nnnnnnn....
""")
LUTE_BODY = set("BAaw")   # letters a hand can cast a shadow onto
SHADOW = {"B": "a", "A": "w", "a": "w", "w": "n"}

PEGBOX = [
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
    "base": neck_layer(54, 57, "dddddd"),
    "lift": neck_layer(54, 57, "ddudduud"),
}

# Far (fretting) arm: green sleeve from behind the chest to a small hand on
# the neck. H5 rim on the sleeve top, L1 underside.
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

# Scarf, wound high round the throat (drawn at the round 3 place; painted
# with the HEAD0 offset). H4 fill, H3 folds, H2 under the jaw, H5 on the
# lit top edge at the back of the neck.
SCARF = L(40, 50, """
..555..........
.54444.........
5444422........
443444434432222
.33433343332...
""")
# Scarf tail: knotted at the back of the neck, hanging 2 px wide down the
# hump. H4 lit side, H3 shade side, H2 tip. Painted one frame behind the
# head (sway and dip), so it trails.
TAIL = L(38, 54, """
.43
43.
22.
""")

# Head: bald crown (H5 rim, a 2 px W5 shine, W4 mass), grey side hair,
# Bone brow, closed W1 eye, nose, moustache (N7, no N8) over a closed mouth.
HEAD = L(42, 44, """
....55555....
...5AABBA55..
..5AAAAAAAA5.
..hgAAAAhhhA.
.hhgaAAAnnAA.
.hggaAAAaaAAA
gggaaAAhhhhhA
...aaAhhhhhhh
....aaAhhggg.
""")
CHIN = L(46, 52, """
22222222
222.....
""")

# Near (strumming) upper arm: static, from under the scarf to the elbow.
# L3 along the sleeve top, L2, L1 down its back and under the elbow.
UPPER_ARM = S({
    55: [(40, "GGGG")],
    56: [(39, "cGGGGG")],
    57: [(39, "cCCCCCc")],
    58: [(39, "cCCCCc")],
    59: [(39, "cCCCc")],
    60: [(40, "ccc")],
})
ELBOW = (41, 58)

# Strumming hand: H5 knuckle rim, W5, W3 underside (every tone a 2 px or
# larger cluster, so the clean-up pass leaves the hand alone).
FIST = ["55.", "BBB", "aaa"]
ARM_POSES = {
    # name: (hand x, hand y, downstroke?)
    "U2": (42, 56, False),   # wind-up, hand lifted back over the sleeve
    "U": (43, 57, False),    # up-strum, above the bowl's top-left rim
    "M": (45, 59, False),
    "D": (46, 61, True),     # down-strum across the strings
    "L": (48, 63, True),     # follow-through past the strings
}


def strum_arm(name):
    """Forearm from the elbow to an L1 cuff, then the fist. The forearm is
    a 3 px band: top edge (H5 on downstrokes, L3 on the up-strum), L2, L1
    underside. It enters the bowl over its top-left rim, so the lute's
    left edge (x 43) stays uncovered."""
    hx, hy, down = ARM_POSES[name]
    g = {}
    cx, cy = hx - 1, hy + 1          # cuff column, top row of the cuff
    ex, ey = ELBOW
    n = max(1, cx - ex)
    prev = None
    for i in range(n):
        x = ex + i
        yc = round(ey + (cy - ey) * i / n)
        top = yc - 1 if prev is None else min(prev, yc) - 1
        for y in range(top, yc + 2):
            g[(x, y)] = "C"
        g[(x, top)] = "5" if down else "G"
        g[(x, yc + 1)] = "c"
        prev = yc
    g[(cx, cy)] = "c"
    g[(cx, cy + 1)] = "c"
    for j, row in enumerate(FIST):
        for i, c in enumerate(row):
            if c != ".":
                g[(hx + i, hy + j)] = c
    xs = [p[0] for p in g]; ys = [p[1] for p in g]
    x0, y0 = min(xs), min(ys)
    rows = ["".join(g.get((x, y), ".") for x in range(x0, max(xs) + 1))
            for y in range(y0, max(ys) + 1)]
    return Layer(x0, y0, rows)


ARMS = {k: strum_arm(k) for k in ARM_POSES}

# Pause: the strum hand lifts off the strings and opens, palm out ("wait").
# Solid hand, fingers as one 2 px cluster, W3 under.
PALM = {
    "P0": S({
        55: [(44, "55")],
        56: [(43, "cBB5")],
        57: [(42, "CcBBA")],
        58: [(41, "CCc"), (44, "aaw")],
        59: [(41, "CC")],
    }),
    "P1": S({
        54: [(44, "55")],
        55: [(43, "cBB5")],
        56: [(42, "CcBBA")],
        57: [(41, "CCc"), (44, "aaw")],
        58: [(41, "CC")],
    }),
    "P2": S({
        54: [(45, "55")],
        55: [(43, "cBBB5")],
        56: [(42, "CcBBBA")],
        57: [(41, "CCc"), (44, "aaaw")],
        58: [(41, "CC")],
    }),
}
ARMS.update(PALM)

# Flourish fling: the near arm thrown straight out over the top of the bowl
# (painted with the shoulder lean), L1 cuff, and a solid open palm-up hand:
# a 2 px thumb, an H5 finger edge, W5 palm, W3 under. No gaps.
ARMS["fling"] = S({
    53: [(42, "555"), (56, "55")],
    54: [(41, "5GGG5555555555c"), (56, "BB555")],
    55: [(41, "cCCCCCCCCCCCCCc"), (56, "BBBBBB")],
    56: [(42, "ccccccccccccc"), (55, "c"), (56, "aaaaa")],
})
# The frame before: the hand mid-swing with a 2-row W5 smear trailing back
# along the top of the arm.
ARMS["flingsmear"] = S({
    53: [(42, "555")],
    54: [(41, "5GGG5555555"), (52, "BBBB55")],
    55: [(41, "cCCCCCCCCCCc"), (53, "BBBBBB")],
    56: [(42, "cccccccccc"), (55, "aaaa")],
})
# Hand to the throat: one sleeve from the elbow, L3 top edge (so it does
# not run parallel to the lute's H5 rim), L2, a single L1 underside; the
# hand on the scarf with an H5 top and a W3 edge under it.
ARMS["T"] = S({
    53: [(47, "555")],
    54: [(46, "5BBBA")],
    55: [(45, "GcBBAa")],
    56: [(44, "GCCcaa")],
    57: [(43, "GCCc")],
    58: [(42, "GCCc")],
    59: [(41, "GCCc")],
    60: [(40, "cCc")],
})


def blank():
    return np.full((CELL[1], CELL[0]), ".", dtype="<U1")


def compose(f):
    """f: dict(sh=lean dx of head and scarf, hd=(dx, dy) head, arm pose,
    fret (0 or 1), toe lift, tl=(dx, dy) scarf tail offset (one frame
    behind the head), neck (base or lift), tilt (bow), eye_open)"""
    g = blank()
    sh = f.get("sh", 0)
    hx, hy = f.get("hd", (0, 0))
    hx, hy = hx + HEAD0[0], hy + HEAD0[1]
    arm = f.get("arm", "U")
    toe = f.get("toe", 0)
    BODY.paint(g, shift=lambda x, y: (0, -min(toe, (x - TOE_X) // 2 + 1))
               if toe and y >= 74 and x >= TOE_X else (0, 0))
    THIGH.paint(g)
    neck = f.get("neck", "base")
    fret = "lift" if neck == "lift" else f.get("fret", 0)
    FAR_SLEEVE[fret].paint(g)
    BOWL.paint(g)
    NECKS[neck].paint(g)
    FRET[fret].paint(g)
    if arm not in ("fling", "flingsmear"):
        UPPER_ARM.paint(g)
    tdx, tdy = f.get("tl", (sh, 0))
    TAIL.paint(g, dx=tdx, dy=tdy)
    SCARF.paint(g, dx=sh + HEAD0[0], dy=HEAD0[1])
    if arm in ARM_POSES:
        before = g.copy()
        ARMS[arm].paint(g)
        # 1 px cast shadow on the lute under the hand's bottom row
        hx_, hy_, _ = ARM_POSES[arm]
        for i in range(3):
            x, y = hx_ + i, hy_ + 3
            if before[y, x] in LUTE_BODY:
                g[y, x] = SHADOW[before[y, x]]
    elif arm in PALM:
        ARMS[arm].paint(g)
    tilt = f.get("tilt", 0)
    CHIN.paint(g, dx=hx, dy=HEAD0[1])
    if arm in ("fling", "flingsmear"):   # the flung arm passes over the throat
        ARMS[arm].paint(g, dx=sh)
    HEAD.paint(g, dx=hx, dy=hy)
    if tilt:
        HEAD.paint(g, dx=hx, dy=hy + tilt, clip=lambda x, y: x >= 49 and y >= 47)
    if f.get("eye_open"):
        g[48 + hy + tilt, 50 + hx] = "a"
        g[48 + hy + tilt, 51 + hx] = "e"
    if arm == "T":
        ARMS["T"].paint(g)
    return g


def fill_holes(g):
    """Transparent pixels cut off from the outside of the cell would become
    interior Ink in the outline pass; give them the most common
    neighbouring fill instead."""
    H, W = g.shape
    ext = np.zeros((H, W), bool)
    stack = [(y, x) for y in range(H) for x in (0, W - 1)] + \
            [(y, x) for x in range(W) for y in (0, H - 1)]
    while stack:
        y, x = stack.pop()
        if not (0 <= y < H and 0 <= x < W) or ext[y, x] or g[y, x] != ".":
            continue
        ext[y, x] = True
        stack += [(y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)]
    out = g.copy()
    for y in range(H):
        for x in range(W):
            if g[y, x] == "." and not ext[y, x]:
                nb = [g[y + dy, x + dx] for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))
                      if 0 <= y + dy < H and 0 <= x + dx < W and g[y + dy, x + dx] != "."]
                if nb:
                    out[y, x] = max(sorted(set(nb)), key=nb.count)
    return out


def merge_orphans(g):
    """Clean-up pass: a pixel whose colour no 8-neighbour shares (Ink
    excluded) takes the most common neighbouring fill colour."""
    out = g.copy()
    H, W = g.shape
    for y in range(H):
        for x in range(W):
            c = g[y, x]
            if c in ".Ke":
                continue
            nb = [g[y + dy, x + dx] for dx in (-1, 0, 1) for dy in (-1, 0, 1)
                  if (dx or dy) and 0 <= y + dy < H and 0 <= x + dx < W]
            if any(PAL.get(n) == PAL.get(c) for n in nb if n not in ".Ke"):
                continue
            fills = [n for n in nb if n not in ".Ke"]
            if fills:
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


LUM = {k: sum(w * c for w, c in zip((0.2126, 0.7152, 0.0722), rgb(v))) for k, v in PAL.items()}
GAP = {(48, y) for y in range(73, 79)}   # the Ink split between stool leg and boot


def pocket_ink(g):
    """Ink left in a 1 px pocket with no transparent 8-neighbour (outside
    the cell counts as transparent) is an interior line, not outline: it
    takes the darkest neighbouring fill instead (bible 8.2). The deliberate
    split between the front stool leg and the far boot stays Ink."""
    H, W = g.shape
    out = g.copy()
    for y, x in zip(*np.where(g == "K")):
        if (x, y) in GAP:
            continue
        nb = []
        open_ = False
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                if not (dx or dy):
                    continue
                yy, xx = y + dy, x + dx
                if not (0 <= yy < H and 0 <= xx < W) or g[yy, xx] == ".":
                    open_ = True
                elif g[yy, xx] != "K":
                    nb.append(g[yy, xx])
        if not open_ and nb:
            out[y, x] = min(sorted(set(nb)), key=lambda c: LUM[c])
    return out


def raw(f):
    return pocket_ink(outline(fill_holes(compose(f))))


def final(f):
    return merge_orphans(raw(f))


def cell(f, clean=True):
    return to_img(final(f) if clean else raw(f))


def F(**k):
    return k


_ARM = ["U", "U2", "D", "L", "M", "U2", "D", "L"]
_TOE = [1, 2, 0, 0, 1, 2, 0, 0]          # toe lifts, taps down on the strum
_SH = [0, 0, 0, 0, 1, 1, 1, 1]           # head and scarf sway to the hearth
_HY = [0, 0, 1, 0, 0, 0, 1, 0]           # head dips on each down-strum
_FR = [0, 0, 1, 1, 0, 0, 1, 1]           # chord change on the fret hand
IDLE = [F(arm=_ARM[i], toe=_TOE[i], sh=_SH[i], hd=(_SH[i], _HY[i]), fret=_FR[i],
          tl=(_SH[i - 1], _HY[i - 1])) for i in range(8)]

ANIMS = {
    "idle_play": {"loop": True, "frame_ms": [150] * 8, "frames": IDLE},
    "nod": {"loop": False, "frame_ms": [120, 120, 120, 120], "frames": [
        F(arm="U2", toe=2, hd=(0, -1), tl=(1, 0)),
        F(arm="D", toe=0, hd=(0, 1), tilt=1, fret=1, tl=(0, -1)),
        F(arm="L", toe=0, hd=(0, 1), tilt=1, fret=1, tl=(0, 1)),
        dict(IDLE[0])]},
    "pause": {"loop": True, "frame_ms": [120, 300, 900, 160], "frames": [
        F(arm="P0", eye_open=1, tl=(1, 0)),
        F(arm="P1", eye_open=1, tl=(0, 0)),
        F(arm="P2", eye_open=1, hd=(0, 1), tl=(0, 0)),
        F(arm="P0", eye_open=1, toe=1, tl=(0, 1))]},
    "flourish": {"loop": False, "frame_ms": [120, 80, 80, 240, 160, 360, 140, 120], "frames": [
        F(arm="U2", toe=2, hd=(0, -1), tl=(1, 0)),
        F(arm="L", toe=0, fret=1, tl=(0, -1)),
        F(arm="flingsmear", sh=1, toe=0, hd=(1, 0), neck="lift", tl=(0, -1)),
        F(arm="fling", sh=1, toe=0, hd=(1, -1), neck="lift", tl=(1, -1)),
        F(arm="T", toe=0, fret=1, tl=(1, 0)),
        F(arm="T", toe=0, hd=(0, 1), tilt=1, fret=1, tl=(0, 0)),
        F(arm="M", toe=1, tl=(0, 1)),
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
    out_dir = sys.argv[1] if len(sys.argv) > 1 else "/tmp/lute4/out"
    os.makedirs(out_dir, exist_ok=True)
    for name, (s_, cells) in strips().items():
        s_.save(os.path.join(out_dir, FILES[name]))
        for i, c in enumerate(cells):
            bb = c.getbbox()
            print(name, i, "bbox", bb, "height", bb[3] - bb[1], "width", bb[2] - bb[0])
    json.dump(sprite_json(), open(os.path.join(out_dir, "sprite.json"), "w"), indent=2)
    print("written", out_dir)
