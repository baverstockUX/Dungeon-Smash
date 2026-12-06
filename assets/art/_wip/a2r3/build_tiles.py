#!/usr/bin/env python3
"""Round 3 tilesets (act1, tavern), drawn at 1:1. No generation.

Layout, 16 x 16 cells, 8 columns (rows 0 to 3 unchanged in position):
  row 0: 8 top-surface variants      row 1: 8 interior fill variants
  row 2: one-way left, middle, right, spikes (tavern: tankard), then 4 props
  row 3: top-left cap, top-right cap, single-width top, left face, right
         face, ceiling underside, ceiling left, ceiling right
  rows 4 to 9: the 47-tile blob terrain set (plus one spare fill in the
         48th cell), in ascending order of the 8-neighbour mask (see BLOB and
         tiles_blob47.json): bit N=1, NE=2, E=4, SE=8, S=16, SW=32, W=64,
         NW=128; a diagonal bit counts only when both orthogonals beside it
         are solid. Rows 0 and 1 are the 8 variants of the full-surround
         tiles (mask 255 with N open = top, all solid = fill).
  tavern only, rows 10 to 13: eight 32 x 32 props (2 x 2 cells each).
Run from the repo root: python3 assets/art/_wip/a2r3/build_tiles.py
"""
import json
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "assets/art/_wip/a2r2"))
import build_tiles_act1 as a1  # noqa: E402

S = 16
HX = dict(a1.H)
HX.update({"C1": "142033", "C2": "1F3550", "H1": "2A140F", "H2": "5E2A12", "H3": "A84A18", "W6": "F2CF8C", "F2": "7A1F2B", "C5": "7FB3B8"})
C = {k: np.array([int(v[i:i + 2], 16) for i in (0, 2, 4)] + [255], np.uint8) for k, v in HX.items()}
T = np.zeros(4, np.uint8)
N, NE, E, SE, SO, SW, WE, NW = 1, 2, 4, 8, 16, 32, 64, 128


def blob_masks():
    out = set()
    for m in range(256):
        k = m
        if not (k & N and k & E):
            k &= ~NE
        if not (k & SO and k & E):
            k &= ~SE
        if not (k & SO and k & WE):
            k &= ~SW
        if not (k & N and k & WE):
            k &= ~NW
        out.add(k)
    return sorted(out)


BLOB = blob_masks()
assert len(BLOB) == 47


def arr(t):
    """a2r2 list-of-rows tile -> uint8 array."""
    return np.array([[list(p) for p in row] for row in t], np.uint8)


def is_c(px, name):
    return px[3] > 0 and (px[:3] == C[name][:3]).all()


def blob_tile(mask, top, fill, ed):
    """Render one blob tile. top/fill: 16 x 16 x 4 arrays (a top-surface and
    a fill variant). ed: dict with dark (open edge), shade (face beside it),
    lipc (lip colours top to bottom), lip_h, under (hang colours)."""
    t = (top if not (mask & N) else fill).copy()
    lip_h = ed["lip_h"] if not (mask & N) else 0
    if not (mask & WE):
        for y in range(lip_h, S):
            if t[y, 0, 3]:
                t[y, 0] = C[ed["dark"]]
                t[y, 1] = C[ed["shade"]]
    if not (mask & E):
        for y in range(lip_h, S):
            if t[y, S - 1, 3]:
                t[y, S - 1] = C[ed["dark"]]
                t[y, S - 2] = C[ed["shade"]]
    if not (mask & SO):
        for x in range(S):
            t[S - 1, x] = C[ed["dark"]]
            if t[S - 2, x, 3] and not (x == 0 and not mask & WE) and not (x == S - 1 and not mask & E):
                t[S - 2, x] = C[ed["shade"]]
        for (x, ln) in ed.get("hangs", []):
            for k in range(ln):
                if S - 1 + k < S:
                    pass
            t[S - 1, x] = C[ed["hang"]]
            t[S - 1, x + 1] = C[ed["hang"]]
    # rounded outer corners
    if not (mask & N) and not (mask & WE):
        t[0, 0] = T
        t[1, 0] = C[ed["lipc"][1]]
    if not (mask & N) and not (mask & E):
        t[0, S - 1] = T
        t[1, S - 1] = C[ed["lipc"][1]]
    if not (mask & SO) and not (mask & WE):
        t[S - 1, 0] = T
    if not (mask & SO) and not (mask & E):
        t[S - 1, S - 1] = T
    # inner corners: a dark notch where the open diagonal touches
    if mask & N and mask & WE and not (mask & NW):
        t[0, 0] = C[ed["dark"]]; t[1, 0] = C[ed["dark"]]; t[0, 1] = C[ed["dark"]]
        t[2, 0] = C[ed["shade"]]; t[0, 2] = C[ed["shade"]]
    if mask & N and mask & E and not (mask & NE):
        t[0, S - 1] = C[ed["dark"]]; t[1, S - 1] = C[ed["dark"]]; t[0, S - 2] = C[ed["dark"]]
        t[2, S - 1] = C[ed["shade"]]; t[0, S - 3] = C[ed["shade"]]
    if mask & SO and mask & WE and not (mask & SW):
        t[S - 1, 0] = C[ed["dark"]]; t[S - 2, 0] = C[ed["dark"]]; t[S - 1, 1] = C[ed["dark"]]
    if mask & SO and mask & E and not (mask & SE):
        t[S - 1, S - 1] = C[ed["dark"]]; t[S - 2, S - 1] = C[ed["dark"]]; t[S - 1, S - 2] = C[ed["dark"]]
    return t


def place(atlas, t, col, row, w=1, h=1):
    atlas[row * S:(row + h) * S, col * S:(col + w) * S] = t


def blob_rows(atlas, tops, fills, ed, row0=4):
    table = {}
    for i, m in enumerate(BLOB):
        col, row = i % 8, row0 + i // 8
        place(atlas, blob_tile(m, tops[i % 8], fills[(i * 3) % 8], ed), col, row)
        table[str(m)] = [col, row]
    place(atlas, fills[5], 7, row0 + 5)  # 48th cell: a spare fill
    return table


def edge_row(atlas, tops, fills, ed, row=3):
    """Row 3 from the blob renderer (same meaning as round 2)."""
    full = N | E | SO | WE | NE | SE | SW | NW
    masks = [E | SO | SE, WE | SO | SW, SO, N | E | SO | NE | SE, N | WE | SO | NW | SW,
             N | E | WE | NE | NW, N | E | NE, N | WE | NW]
    for i, m in enumerate(masks):
        place(atlas, blob_tile(m, tops[i], fills[i], ed), i, row)
    _ = full


# ----------------------------------------------------------------- Act 1

STEP_DOWN = {"N6": "N5", "N5": "N4", "N4": "N3", "N3": "N2", "C3": "N3", "C4": "N3"}


def step_down(t):
    """Critic round 2: the brick faces sat too close to the moss lip. Every
    stone tone drops one step (Pewter top rows to Ash, Ash bodies to Dusk,
    Dusk shadows to Umbra, Umbra mortar to Soot); then each block gets a 2 px
    Pewter highlight at its top-left corner, so a block is highlight, lit top,
    body, shadow (3 tones plus highlight) and the lip is the brightest band."""
    out = t.copy()
    for src, dst in STEP_DOWN.items():
        m = (t[..., :3] == C[src][:3]).all(-1) & (t[..., 3] > 0)
        out[m] = C[dst]
    h, w = out.shape[:2]
    for y in range(1, h):
        for x in range(1, w - 1):
            if is_c(out[y, x], "N5") and is_c(out[y - 1, x], "N2") and is_c(out[y, x - 1], "N2") \
                    and is_c(out[y, x + 1], "N5"):
                # the first two pixels of a block's lit top row
                out[y, x] = C["N6"]; out[y, x + 1] = C["N6"]
    return out


def no_orphans(t, keep=("M4", "M5", "M6", "M3", "M2")):
    """Single pixels with no same-colour 4-neighbour take the majority of
    their 4-neighbours (cracks and drips become 2 px clusters or go)."""
    out = t.copy()
    h, w = t.shape[:2]
    for y in range(h):
        for x in range(w):
            if not t[y, x, 3]:
                continue
            if any(is_c(t[y, x], k) for k in keep):
                continue
            nb = []
            for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                yy, xx = y + dy, x + dx
                if 0 <= yy < h and 0 <= xx < w and t[yy, xx, 3]:
                    nb.append(tuple(t[yy, xx]))
            if nb and tuple(t[y, x]) not in nb:
                vals, cnt = np.unique(np.array(nb), axis=0, return_counts=True)
                if cnt.max() >= 2:
                    out[y, x] = vals[cnt.argmax()]
    return out


def build_act1():
    tops = [no_orphans(step_down(arr(a1.top_tile(v)))) for v in range(8)]
    fills = [no_orphans(step_down(arr(a1.fill_tile(v)))) for v in range(8)]
    atlas = np.zeros((10 * S, 8 * S, 4), np.uint8)
    for i in range(8):
        place(atlas, tops[i], i, 0)
        place(atlas, fills[i], i, 1)
    props = [a1.plank("l"), a1.plank("m"), a1.plank("r"), a1.spikes(), a1.bottles(), a1.candle(), a1.cobweb(), a1.cask()]
    for i, p in enumerate(props):
        place(atlas, no_orphans(arr(p), keep=("M4", "M5", "M6", "F3", "F5", "F6", "F4", "N8", "N6", "N7")), i, 2)
    ed = {"dark": "N2", "shade": "N3", "lipc": ["M5", "M4"], "lip_h": 2, "hang": "M2", "hangs": [(4, 1), (11, 1)]}
    edge_row(atlas, tops, fills, ed)
    table = blob_rows(atlas, tops, fills, ed)
    return atlas, table


# ----------------------------------------------------------------- Tavern

def tile():
    return np.zeros((S, S, 4), np.uint8)


def px(t, x, y, c):
    if 0 <= y < t.shape[0] and 0 <= x < t.shape[1]:
        t[y, x] = C[c] if isinstance(c, str) else c


def rect(t, x0, y0, x1, y1, c):
    for y in range(y0, y1):
        for x in range(x0, x1):
            px(t, x, y, c)


def brick_course(t, y0, joints, v, top="W2", body="W1", hi="W3", mortar="H1", alt="H2"):
    """8-row course: mortar row y0, block rows y0+1..y0+7: highlight (2 px at
    the top-left), lit top row, body, shadow bottom row (mortar colour)."""
    rect(t, 0, y0, S, y0 + 1, mortar)
    js = sorted(set(joints))
    for x in range(S):
        if x in js:
            rect(t, x, y0 + 1, x + 1, y0 + 8, mortar)
            continue
        for y in range(y0 + 1, y0 + 8):
            ly = y - y0
            seg = sum(1 for j in js if j < x)
            b = alt if (v + seg + y0) % 7 == 0 else body
            c = top if ly == 1 else (mortar if ly == 7 else b)
            px(t, x, y, c)
    for j in [-1] + js:
        if j + 2 < S and (j + 1) not in js:
            px(t, j + 1, y0 + 1, hi)
            px(t, j + 2, y0 + 1, hi)


def tav_fill(v):
    t = tile()
    brick_course(t, 0, [0] + {0: [], 1: [9], 2: [], 3: [6], 4: [], 5: [11], 6: [], 7: [4]}[v], v)
    brick_course(t, 8, [8] + {0: [], 1: [], 2: [3], 3: [], 4: [13], 5: [], 6: [2], 7: []}[v], v + 1)
    if v == 2:  # a chipped corner
        rect(t, 4, 9, 6, 11, "H1")
    if v == 4:  # spilt ale soaked into a brick
        rect(t, 9, 3, 12, 5, "H2")
    if v == 6:  # tally scratches
        for x in (5, 8, 11):
            rect(t, x, 10, x + 1, 13, "H1")
    return t


def tav_top(v):
    """Floorboard edge with a Hearthlight lip: H5 over Honey, then the board
    face (Tan top, Oak body, Dark oak bottom), a dark gap, then joist bricks."""
    t = tile()
    rect(t, 0, 0, S, 1, "H5")
    rect(t, 0, 1, S, 2, "W5")
    rect(t, 0, 2, S, 3, "W4")
    rect(t, 0, 3, S, 6, "W3")
    rect(t, 0, 6, S, 7, "W2")
    rect(t, 0, 7, S, 8, "H1")
    # board-end seams: dark joint with a lit pixel to its right
    seam = {0: [6], 1: [11], 2: [3, 13], 3: [8], 4: [], 5: [5], 6: [10], 7: [2, 12]}[v]
    for x in seam:
        rect(t, x, 2, x + 1, 7, "W2")
        px(t, x, 1, "W4")
        rect(t, x + 1, 3, x + 2, 6, "W4")
    # worn spots on the lip (2 px), nail heads (2 px Ash with Pewter top)
    for x in {0: [11], 1: [3], 2: [7], 3: [], 4: [5, 12], 5: [], 6: [2], 7: [7]}[v]:
        px(t, x, 0, "H6"); px(t, x + 1, 0, "H6")
    for x in {0: [2], 1: [8], 2: [9], 3: [4, 12], 4: [8], 5: [10], 6: [5, 13], 7: [5]}[v]:
        px(t, x, 4, "N6"); px(t, x + 1, 4, "N5")
    brick_course(t, 8, [8] + {0: [], 1: [3], 2: [], 3: [12], 4: [], 5: [], 6: [4], 7: []}[v], v,
                 top="W1", body="W1", hi="W2")
    return t


def bench(kind):
    t = tile()
    rect(t, 0, 0, S, 1, "H5")
    rect(t, 0, 1, S, 2, "W4")
    rect(t, 0, 2, S, 5, "W3")
    rect(t, 0, 5, S, 6, "W2")
    px(t, 4, 3, "W2"); px(t, 5, 3, "W2")
    if kind in ("l", "r"):
        x = 2 if kind == "l" else 11
        rect(t, x, 6, x + 3, 16, "W2")
        rect(t, x, 6, x + 1, 16, "W3")
        rect(t, x + 2, 6, x + 3, 16, "W1")
        rect(t, x - 1 if kind == "l" else x, 11, x + 4 if kind == "l" else x + 4, 12, "W1")
    if kind == "r":
        rect(t, S - 1, 0, S, 6, "W2")
    if kind == "l":
        rect(t, 0, 1, 1, 6, "W2")
    return t


def tankard(t=None, ox=0, oy=0):
    t = tile() if t is None else t
    # pewter body: Pewter lit left, Ash body, Dusk shadow right, Bone rim
    rect(t, ox + 3, oy + 6, ox + 11, oy + 16, "N5")
    rect(t, ox + 3, oy + 6, ox + 5, oy + 16, "N6")
    rect(t, ox + 9, oy + 6, ox + 11, oy + 16, "N4")
    rect(t, ox + 3, oy + 5, ox + 11, oy + 6, "N7")
    rect(t, ox + 3, oy + 8, ox + 11, oy + 9, "N4")
    rect(t, ox + 3, oy + 13, ox + 11, oy + 14, "N4")
    # foam
    rect(t, ox + 3, oy + 3, ox + 11, oy + 5, "N8")
    rect(t, ox + 4, oy + 2, ox + 9, oy + 3, "N8")
    rect(t, ox + 8, oy + 4, ox + 11, oy + 5, "N7")
    # handle
    rect(t, ox + 11, oy + 7, ox + 14, oy + 8, "N5")
    rect(t, ox + 13, oy + 8, ox + 14, oy + 12, "N4")
    rect(t, ox + 11, oy + 12, ox + 14, oy + 13, "N4")
    return t


def candle_t():
    t = tile()
    rect(t, 4, 14, 12, 16, "N5"); rect(t, 4, 14, 12, 15, "N6")
    rect(t, 6, 8, 10, 14, "N7"); rect(t, 6, 8, 7, 14, "N8"); rect(t, 9, 8, 10, 14, "N6")
    rect(t, 7, 7, 9, 8, "N2")
    rect(t, 7, 3, 9, 7, "H5"); rect(t, 7, 4, 9, 6, "H6"); px(t, 7, 2, "H4"); px(t, 8, 2, "H4")
    rect(t, 9, 9, 11, 11, "N7")  # a wax drip
    return t


def stool():
    t = tile()
    rect(t, 1, 4, 15, 5, "W5"); rect(t, 1, 5, 15, 7, "W4"); rect(t, 1, 7, 15, 8, "W2")
    for x in (2, 12):
        rect(t, x, 8, x + 2, 16, "W3"); rect(t, x + 1, 8, x + 2, 16, "W2")
    rect(t, 4, 12, 12, 13, "W2")
    return t


def cask_t():
    t = tile()
    for y in range(2, 16):
        bulge = 1 if 5 <= y <= 12 else 0
        rect(t, 3 - bulge, y, 13 + bulge, y + 1, "W3")
        px(t, 3 - bulge, y, "W2"); px(t, 12 + bulge, y, "W2")
        rect(t, 5, y, 7, y + 1, "W4")
        px(t, 9, y, "W2")
    rect(t, 3, 1, 13, 2, "W2"); rect(t, 4, 1, 12, 2, "W4")
    for y in (4, 12):
        rect(t, 2, y, 14, y + 2, "N4"); rect(t, 2, y, 14, y + 1, "N5")
    rect(t, 6, 8, 8, 10, "W1")  # bung
    return t


# --- 32 x 32 props (bible 6: the tavern wants 20 to 30 props per screen)

def big():
    return np.zeros((32, 32, 4), np.uint8)


def prop_round_table():
    t = big()
    rect(t, 1, 12, 31, 13, "W5"); rect(t, 1, 13, 31, 15, "W4"); rect(t, 1, 15, 31, 16, "W2")
    rect(t, 0, 13, 1, 15, "W2"); rect(t, 31, 13, 32, 15, "W2")
    rect(t, 14, 16, 18, 29, "W3"); rect(t, 14, 16, 15, 29, "W4"); rect(t, 17, 16, 18, 29, "W2")
    rect(t, 8, 29, 24, 30, "W3"); rect(t, 7, 30, 25, 32, "W2"); rect(t, 8, 29, 12, 30, "W4")
    tankard(t, 3, -4)
    # a die left on the table (Bone with Soot pips)
    rect(t, 22, 8, 27, 12, "N7"); rect(t, 22, 8, 27, 9, "N8"); px(t, 23, 10, "N2"); px(t, 25, 10, "N2")
    return t


def prop_bar_stool():
    t = big()
    rect(t, 7, 8, 25, 9, "W5"); rect(t, 7, 9, 25, 11, "W4"); rect(t, 7, 11, 25, 12, "W2")
    for x in (9, 21):
        rect(t, x, 12, x + 2, 32, "W3"); rect(t, x + 1, 12, x + 2, 32, "W2")
    rect(t, 11, 22, 21, 23, "W3"); rect(t, 11, 23, 21, 24, "W2")
    return t


def prop_big_cask():
    t = big()
    for y in range(4, 32):
        bulge = 2 if 10 <= y <= 25 else (1 if 7 <= y <= 28 else 0)
        rect(t, 5 - bulge, y, 27 + bulge, y + 1, "W3")
        px(t, 5 - bulge, y, "W2"); px(t, 26 + bulge, y, "W1"); px(t, 25 + bulge, y, "W2")
        rect(t, 9, y, 12, y + 1, "W4")
        for sx in (15, 21):
            px(t, sx, y, "W2")
    rect(t, 6, 3, 26, 4, "W2"); rect(t, 7, 3, 25, 4, "W4"); rect(t, 7, 2, 25, 3, "W5")
    for y in (7, 27):
        rect(t, 4, y, 28, y + 2, "N4"); rect(t, 4, y, 28, y + 1, "N5")
    for y in (13, 21):
        rect(t, 3, y, 29, y + 2, "N4"); rect(t, 3, y, 29, y + 1, "N5")
    rect(t, 14, 17, 18, 20, "W1"); rect(t, 15, 16, 17, 17, "N5")  # tap
    rect(t, 15, 20, 17, 23, "N5"); rect(t, 15, 22, 17, 23, "N6")
    return t


def prop_crates():
    t = big()

    def crate(x0, y0, w, h):
        rect(t, x0, y0, x0 + w, y0 + h, "W3")
        rect(t, x0, y0, x0 + w, y0 + 1, "W5"); rect(t, x0, y0 + 1, x0 + w, y0 + 2, "W4")
        rect(t, x0, y0 + h - 1, x0 + w, y0 + h, "W1")
        rect(t, x0, y0, x0 + 1, y0 + h, "W2"); rect(t, x0 + w - 1, y0, x0 + w, y0 + h, "W1")
        rect(t, x0 + 1, y0 + h // 2, x0 + w - 1, y0 + h // 2 + 1, "W2")
        for k in range(1, w - 1):
            yy = y0 + 2 + int((k / (w - 2)) * (h - 4))
            px(t, x0 + k, yy, "W2")
    crate(1, 14, 18, 18)
    crate(14, 2, 14, 12)
    crate(20, 18, 11, 14)
    return t


def prop_coat_rack():
    t = big()
    rect(t, 15, 2, 17, 31, "W3"); rect(t, 16, 2, 17, 31, "W2")
    rect(t, 10, 30, 22, 32, "W2"); rect(t, 11, 30, 21, 31, "W3")
    rect(t, 11, 4, 21, 5, "W2"); rect(t, 14, 1, 18, 2, "W4")
    # a cloak hanging from the left peg (Slate wool, Steel lit top)
    for y in range(5, 24):
        w = 3 + (y - 5) // 3
        rect(t, 13 - w, y, 15, y + 1, "C2")
        px(t, 13 - w, y, "C1")
    rect(t, 9, 5, 15, 6, "C3"); rect(t, 10, 6, 14, 7, "C3")
    # a hat on the right peg (Dark oak felt, Oak lit brim)
    rect(t, 18, 6, 26, 7, "W3"); rect(t, 19, 2, 25, 6, "W2"); rect(t, 19, 2, 25, 3, "W3")
    rect(t, 19, 5, 25, 6, "F1")  # band
    return t


def prop_dog_bowl():
    t = big()
    # bowl: Ash with Pewter rim, a bone beside it
    rect(t, 4, 24, 20, 25, "N6"); rect(t, 4, 25, 20, 29, "N5"); rect(t, 5, 29, 19, 31, "N4")
    rect(t, 6, 23, 18, 24, "W3")  # stew in it
    rect(t, 22, 28, 30, 30, "N7"); rect(t, 21, 27, 23, 29, "N7"); rect(t, 29, 27, 31, 29, "N7")
    rect(t, 22, 29, 30, 30, "N6")
    # a mat under it
    rect(t, 1, 31, 31, 32, "F1"); rect(t, 2, 30, 4, 31, "F2"); rect(t, 28, 30, 30, 31, "F2")
    return t


def prop_tankard_tray():
    t = big()
    tankard(t, 0, 8); tankard(t, 10, 6); tankard(t, 18, 9)
    rect(t, 0, 24, 32, 25, "W4"); rect(t, 0, 25, 32, 27, "W3"); rect(t, 1, 27, 31, 28, "W2")
    return t


def prop_bucket_broom():
    t = big()
    # broom leaning
    for k in range(22):
        px(t, 6 + k // 3, 2 + k, "W3"); px(t, 7 + k // 3, 2 + k, "W2")
    for y in range(24, 32):
        w = (y - 22) // 2
        rect(t, 13 - w, y, 15 + w, y + 1, "W5" if y == 24 else ("W4" if y < 30 else "W3"))
    # bucket: Oak staves, Ash hoops
    for y in range(20, 32):
        rect(t, 18, y, 30, y + 1, "W3"); px(t, 18, y, "W2"); px(t, 29, y, "W1"); px(t, 20, y, "W4"); px(t, 21, y, "W4")
    rect(t, 17, 19, 31, 20, "W4")
    for y in (22, 29):
        rect(t, 17, y, 31, y + 1, "N5")
    for k in range(8):
        px(t, 18 + k + (1 if k > 3 else 0), 18 - min(k, 7 - k) // 2, "N4")
    return t


TAVERN_PROPS = [prop_round_table, prop_bar_stool, prop_big_cask, prop_crates, prop_coat_rack,
                prop_dog_bowl, prop_tankard_tray, prop_bucket_broom]


def build_tavern():
    tops = [tav_top(v) for v in range(8)]
    fills = [tav_fill(v) for v in range(8)]
    atlas = np.zeros((14 * S, 8 * S, 4), np.uint8)
    for i in range(8):
        place(atlas, tops[i], i, 0)
        place(atlas, fills[i], i, 1)
    for i, p in enumerate([bench("l"), bench("m"), bench("r"), tankard(), candle_t(), stool(), cask_t(), stool()]):
        place(atlas, p, i, 2)
    ed = {"dark": "H1", "shade": "W1", "lipc": ["H5", "W5"], "lip_h": 2, "hang": "H1"}
    edge_row(atlas, tops, fills, ed)
    table = blob_rows(atlas, tops, fills, ed)
    props = {}
    for i, f in enumerate(TAVERN_PROPS):
        col, row = (i % 4) * 2, 10 + (i // 4) * 2
        place(atlas, f(), col, row, 2, 2)
        props[f.__name__.replace("prop_", "")] = [col * S, row * S, 32, 32]
    return atlas, table, props


if __name__ == "__main__":
    out = os.path.join(HERE, "out")
    os.makedirs(out, exist_ok=True)
    a, ta = build_act1()
    Image.fromarray(a, "RGBA").save(os.path.join(out, "tiles_act1.png"))
    b, tb, props = build_tavern()
    Image.fromarray(b, "RGBA").save(os.path.join(out, "tiles_tavern.png"))
    json.dump({"cell": 16, "bits": {"N": 1, "NE": 2, "E": 4, "SE": 8, "S": 16, "SW": 32, "W": 64, "NW": 128},
               "first_row": 4, "mask_to_cell": ta}, open(os.path.join(out, "tiles_blob47.json"), "w"), indent=1)
    json.dump({"cell": 16, "bits": {"N": 1, "NE": 2, "E": 4, "SE": 8, "S": 16, "SW": 32, "W": 64, "NW": 128},
               "first_row": 4, "mask_to_cell": tb, "props_32": props},
              open(os.path.join(out, "tiles_tavern_blob47.json"), "w"), indent=1)
    print("ok", a.shape, b.shape)
