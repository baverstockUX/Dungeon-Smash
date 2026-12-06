#!/usr/bin/env python3
"""Round 2 Act 1 Cellars tileset, drawn at 1:1 (no generation).

Layout (contract, src/gameplay/rooms/room_tileset.gd), 16 x 16 cells:
  row 0: 8 top-surface variants   row 1: 8 interior fill variants
  row 2: one-way left, middle, right, spikes, bottles, candle, cobweb, cask
  row 3 (extra, not yet read by code): top-left cap, top-right cap, single
         top (both caps), left face, right face, ceiling underside,
         ceiling-left, ceiling-right.

Stone: irregular dressed blocks in two 8-row courses (mortar on rows 0 and
8). Joint rule that makes every fill tile with every other: the upper
course always has a joint at x = 0; the lower course always has a block
crossing the tile edge and a joint at x = 8 (running bond), other joints
vary per variant. Light from above (bible 4.6.1): each block's top row is
Pewter N6, body Ash N5, bottom row Dusk N4, mortar Umbra N3. Variation per
block: body tone, corner chips, cracks, pits, mould at the bottom edge,
damp streaks. Lip: 2 px Cellar Mould M5 over M4 with moss drips (M3, M2)
of varied length, so walkable tops read at a glance (bible 6).
"""
import os

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "..", ".."))
H = {
    "N1": "0E0A12", "N2": "1C1622", "N3": "2E2536", "N4": "463B4F", "N5": "6A5E6E", "N6": "988C94",
    "N7": "CBBFB8", "N8": "F4EDE1", "W1": "3A1F1A", "W2": "5C3324", "W3": "85502F", "W4": "B07444",
    "W5": "D9A066", "F1": "4A1420", "F3": "B3322F", "C3": "2F5470", "C4": "4C7F94", "C6": "C2E3DC",
    "L1": "25381F", "L2": "4F6B2E", "M1": "1B1A10", "M2": "36341C", "M3": "5C5A2A", "M4": "8A8638",
    "M5": "B8B254", "M6": "DCD98E", "F4": "E0602F", "F6": "FFE27A", "H4": "E07B23", "H5": "FFB54D", "H6": "FFE8B0", "F5": "F7A13B",
}
C = {k: tuple(int(v[i:i + 2], 16) for i in (0, 2, 4)) + (255,) for k, v in H.items()}
T = (0, 0, 0, 0)
S = 16


def new():
    return [[T] * S for _ in range(S)]


def course(t, y0, joints, rng, top_lit=True, variant=0, cross_edge=False):
    """Fill rows y0..y0+7 of tile t: mortar on y0, blocks below. joints: x
    positions of vertical mortar lines (x = 0 included when the course has an
    edge joint)."""
    for x in range(S):
        t[y0][x] = C["N3"]
    edges = sorted(set(joints))
    spans = []
    xs = [x for x in edges] + [S]
    start = 0
    for j in edges:
        if j > start:
            spans.append((start, j))
        start = j + 1
    if start < S:
        spans.append((start, S))
    for (a, b) in spans:
        dark = variant and rng.random() < 0.28
        top, body, low = ("N5", "N4", "N3") if dark else ("N6", "N5", "N4")
        w = b - a
        for y in range(y0 + 1, y0 + 8):
            for x in range(a, b):
                r = y - y0
                end = x in (a, b - 1)
                if r == 1:
                    c = body if end and w > 2 else top
                elif r == 7:
                    c = low
                elif r == 6 and end:
                    c = low
                else:
                    c = body
                t[y][x] = C[c]
        if w >= 6:
            # a worn highlight on the face, 2 or 3 px, under the top row
            hx = a + 1 + int(rng.integers(0, max(1, w - 4)))
            for x in range(hx, min(b - 1, hx + int(rng.integers(2, 4)))):
                t[y0 + 2][x] = C[top]
            # a pit (2 x 1) low on the face
            if rng.random() < 0.6:
                px_ = a + 1 + int(rng.integers(0, max(1, w - 3)))
                py_ = y0 + int(rng.integers(4, 6))
                t[py_][px_] = C[low]; t[py_][px_ + 1] = C[low]
        for j in edges:
            for y in range(y0 + 1, y0 + 8):
                t[y][j] = C["N3"]
    return spans


def chip(t, x, y, w=2, c="N3"):
    for dx in range(w):
        if 0 <= x + dx < S:
            t[y][x + dx] = C[c]


def fill_tile(v):
    rng = np.random.default_rng(100 + v)
    t = new()
    upper = [0] + {0: [], 1: [6], 2: [], 3: [10], 4: [], 5: [], 6: [5], 7: []}[v]
    lower = [8] + {0: [], 1: [], 2: [3], 3: [], 4: [13], 5: [], 6: [], 7: [3]}[v]
    course(t, 0, upper, rng, variant=v)
    course(t, 8, lower, rng, variant=v)
    # per-variant details (all clusters 2 px or more)
    if v == 1:  # diagonal crack in the upper course
        for i, (x, y) in enumerate([(3, 2), (4, 3), (4, 4), (5, 5), (6, 6)]):
            t[y][x] = C["N3"]
    if v == 2:  # mould creeping up from the lower mortar
        for (x, y) in [(4, 14), (5, 14), (5, 13), (6, 14), (6, 13), (6, 12), (7, 14)]:
            t[y][x] = C["M3"]
        for (x, y) in [(5, 15), (6, 15)]:
            t[y][x] = C["M2"]
    if v == 3:  # chipped corners
        chip(t, 1, 1, 2, "N4"); chip(t, 6, 9, 2, "N4"); t[10][6] = C["N4"]
    if v == 4:  # pitted block
        for (x, y) in [(9, 3), (10, 3), (12, 5), (13, 5), (10, 11), (11, 11)]:
            t[y][x] = C["N4"]
    if v == 5:  # damp streak (cold wet stone, Damp C4 over Steel C3)
        for y in range(3, 7):
            t[y][12] = C["N4"]; t[y][13] = C["C3"] if y < 5 else C["N4"]
    if v == 6:  # the smith's mark (Brenna's brother, bible 6): a hammer cut
        for (x, y) in [(6, 11), (7, 11), (8, 11), (7, 12), (7, 13)]:
            t[y][x] = C["N3"]
    if v == 7:  # missing chunk: a deep hole across two courses
        for y in range(5, 10):
            for x in range(10, 13):
                t[y][x] = C["N3"] if y < 8 else C["N2"]
        t[5][10] = C["N4"]; t[5][12] = C["N4"]
    return t


def lip(t, v, rng):
    """Rows 0-1: Cellar Mould lip; moss drips below of varied length."""
    for x in range(S):
        t[0][x] = C["M5"]
        t[1][x] = C["M4"]
    # highlights: 2 px clusters of M6 on the top row
    for x in {0: [3], 1: [9], 2: [5, 12], 3: [], 4: [1], 5: [10], 6: [6], 7: [13]}[v]:
        t[0][x] = C["M6"]; t[0][x + 1] = C["M6"]
    drips = {0: [(2, 2), (9, 3)], 1: [(5, 4), (12, 2)], 2: [(1, 2), (8, 2), (13, 3)], 3: [(6, 3)],
             4: [(3, 3), (10, 5)], 5: [(0, 2), (7, 3), (14, 2)], 6: [(11, 4)], 7: [(4, 2), (9, 4)]}[v]
    for (x, ln) in drips:
        for dy in range(ln):
            y = 2 + dy
            c = "M3" if dy < ln - 1 else "M2"
            t[y][x] = C[c]
            if x + 1 < S and dy < ln - 1:
                t[y][x + 1] = C[c]
    # moss clumps hanging over the edge (rows 2-3), so the lip reads as a
    # thick living edge rather than a painted line
    clumps = {0: [(5, 4), (12, 3)], 1: [(0, 3), (8, 5)], 2: [(3, 4), (10, 3)], 3: [(6, 6)],
              4: [(0, 2), (5, 3), (12, 4)], 5: [(2, 3), (9, 4)], 6: [(1, 5), (13, 3)], 7: [(6, 4), (14, 2)]}[v]
    for (x0, w) in clumps:
        for x in range(x0, min(S, x0 + w)):
            t[2][x] = C["M4"]
            if x0 < x < x0 + w - 1:
                t[3][x] = C["M3"]
                if w >= 5 and x0 + 1 < x < x0 + w - 2:
                    t[4][x] = C["M2"]


def top_tile(v):
    rng = np.random.default_rng(200 + v)
    t = new()
    # course A (rows 2-7) sits under the lip: no top-light row, body then shadow
    upper = [0] + {0: [], 1: [6], 2: [], 3: [11], 4: [], 5: [5], 6: [], 7: []}[v]
    for y in range(2, 8):
        for x in range(S):
            t[y][x] = C["N4"] if y in (2, 7) else C["N5"]
    for j in upper:
        for y in range(2, 8):
            t[y][j] = C["N3"]
    lower = [8] + {0: [], 1: [], 2: [4], 3: [], 4: [13], 5: [], 6: [], 7: []}[v]
    course(t, 8, lower, rng, variant=v)
    lip(t, v, rng)
    return t


def plank(kind):
    """One-way platform: 6 px plank (rows 0-5), lip rows 0-1, iron bracket
    under the end pieces, transparent elsewhere."""
    t = new()
    for x in range(S):
        if kind == "l" and x < 1:
            continue
        if kind == "r" and x > 14:
            continue
        t[0][x] = C["M5"]
        t[1][x] = C["W4"]
        for y in (2, 3, 4):
            t[y][x] = C["W3"]
        t[5][x] = C["W2"]
    # grain: 2 px dark streaks
    for (x, y) in {"l": [(5, 3), (6, 3), (11, 4), (12, 4)], "m": [(2, 3), (3, 3), (9, 4), (10, 4)], "r": [(4, 4), (5, 4), (10, 3), (11, 3)]}[kind]:
        t[y][x] = C["W2"]
    # plank joint in the middle piece
    if kind == "m":
        for y in range(1, 6):
            t[y][14] = C["W1"]
    if kind in ("l", "r"):
        e = 1 if kind == "l" else 14
        for y in range(1, 6):
            t[y][e] = C["W2"]
        t[0][e] = C["M4"]
        # bracket: an iron L under the plank, 2 px thick
        bx = 3 if kind == "l" else 11
        for y in range(6, 12):
            t[y][bx] = C["N5"]; t[y][bx + 1] = C["N4"]
        for dx in range(0, 5):
            xx = bx + dx if kind == "l" else bx - dx + 1
            if 0 <= xx < S:
                t[6][xx] = C["N5"]
        t[11][bx] = C["N4"]
        # bolts
        t[3][bx] = C["N6"]; t[3][bx + 1] = C["N6"]
    return t


def spikes():
    """Hazard: iron spikes with an Ember red F3 rim (bible 4.3), base plate
    rows 13-15, tips from row 3."""
    t = new()
    for x in range(S):
        t[13][x] = C["N6"]
        t[14][x] = C["N5"]
        t[15][x] = C["N4"]
    for cx in (2, 6, 10, 14):
        for y in range(3, 13):
            half = (y - 3) // 3
            for x in range(cx - half - 1, cx + half + 1):
                if 0 <= x < S:
                    inner = cx - half <= x <= cx + half - 1 and y > 4
                    t[y][x] = C["N6"] if inner and x < cx else (C["N5"] if inner else C["F3"])
        t[3][cx - 1] = C["F3"]
        t[4][cx - 1] = C["N7"]
        t[4][cx] = C["F3"]
    return t


def bottles():
    """Dusty bottles: Moss dark glass and one Wine bottle (no Ember red: bible
    4.3 reserves F3 for threats), Damp glint, cork."""
    t = new()
    specs = [(2, 6, "L1", "L2"), (6, 4, "F1", "W2"), (10, 7, "L1", "L2")]
    for (x0, top, body, lit) in specs:
        # neck
        for y in range(top, top + 3):
            t[y][x0 + 1] = C[body]; t[y][x0 + 2] = C[body]
        t[top - 1][x0 + 1] = C["W3"]; t[top - 1][x0 + 2] = C["W3"]
        for y in range(top + 3, 16):
            for x in range(x0, x0 + 4):
                t[y][x] = C[body]
        for x in range(x0, x0 + 4):
            t[top + 3][x] = C[lit]
        t[top + 5][x0 + 1] = C["C4"]; t[top + 6][x0 + 1] = C["C4"]
        for x in range(x0, x0 + 4):
            t[15][x] = C["N2"]
    return t


def candle():
    t = new()
    # dish
    for x in range(4, 12):
        t[15][x] = C["N4"]
        t[14][x] = C["N5"]
    t[14][4] = T; t[14][11] = T
    # wax
    for y in range(8, 14):
        for x in range(6, 10):
            t[y][x] = C["N7"] if x < 8 else C["N6"]
    t[8][6] = C["N8"]; t[8][7] = C["N8"]
    for y in (10, 11):
        t[y][9] = C["N7"]
    # wick and flame (emissive, bible 4.6.6)
    t[7][7] = C["N2"]
    # master Flame, Gold and Spark (the tileset carries the M ramp, not H)
    for (x, y, c) in [(7, 6, "F5"), (8, 6, "F5"), (7, 5, "F6"), (8, 5, "F5"), (7, 4, "F6"), (7, 3, "F5"), (7, 2, "F4")]:
        t[y][x] = C[c]
    return t


def cobweb():
    t = new()
    pts = set()
    for i in range(12):
        pts.add((i, 0)); pts.add((0, i))
    for i in range(10):
        pts.add((i, i // 1 if i < 10 else 9))
    for (a, b) in [(6, 0), (0, 6)]:
        pass
    for x, y in [(4, 1), (5, 2), (6, 3), (7, 3), (3, 4), (2, 5), (1, 6), (8, 2), (9, 1), (10, 1), (1, 8), (1, 9), (2, 7)]:
        pts.add((x, y))
    for (x, y) in pts:
        if 0 <= x < S and 0 <= y < S:
            t[y][x] = C["N6"] if (x + y) % 3 else C["N5"]
    return t


def cask():
    t = new()
    for y in range(2, 16):
        bulge = 1 if 5 <= y <= 12 else 0
        for x in range(2 - bulge, 14 + bulge):
            t[y][x] = C["W3"]
            if x in (2 - bulge, 13 + bulge):
                t[y][x] = C["W1"]
            elif x in (3 - bulge, 12 + bulge):
                t[y][x] = C["W2"]
            elif x in (6, 10):
                t[y][x] = C["W2"]
    for x in range(2, 14):
        t[2][x] = C["W4"]
        t[3][x] = C["W5"] if 4 <= x <= 11 else C["W4"]
    for hy in (5, 12):
        for x in range(1, 15):
            if t[hy][x] != T:
                t[hy][x] = C["N5"]
                t[hy + 1][x] = C["N4"]
    for x in range(2, 14):
        t[15][x] = C["W1"]
    return t


def cap(t, side, ceiling=False):
    """Open side face: darkest stone tone on the open column, lip rounded."""
    xs = [0] if side == "l" else [S - 1]
    for x in xs:
        for y in range(S):
            if t[y][x] != T:
                t[y][x] = C["N3"]
        if not ceiling:
            t[0][x] = T
            t[1][x] = C["M4"]
            inner = 1 if side == "l" else S - 2
            t[0][inner] = C["M4"]
    return t


def ceiling():
    rng = np.random.default_rng(300)
    t = new()
    course(t, 0, [0, 9], rng)
    course(t, 8, [8, 3], rng)
    # underside: bottom row in shadow, mould hanging
    for x in range(S):
        t[15][x] = C["N3"]
        t[14][x] = C["N4"]
    for (x, ln) in [(3, 2), (10, 3)]:
        for dy in range(ln):
            t[14 + dy if 14 + dy < S else 15][x] = C["M2"]
    return t


def main():
    atlas = Image.new("RGBA", (S * 8, S * 4), T)
    tiles = [top_tile(v) for v in range(8)] + [fill_tile(v) for v in range(8)]
    tiles += [plank("l"), plank("m"), plank("r"), spikes(), bottles(), candle(), cobweb(), cask()]
    tiles += [cap(top_tile(0), "l"), cap(top_tile(2), "r"), cap(cap(top_tile(5), "l"), "r"),
              cap(fill_tile(0), "l", True), cap(fill_tile(3), "r", True), ceiling(),
              cap(ceiling(), "l", True), cap(ceiling(), "r", True)]
    for i, t in enumerate(tiles):
        ox, oy = (i % 8) * S, (i // 8) * S
        for y in range(S):
            for x in range(S):
                atlas.putpixel((ox + x, oy + y), t[y][x])
    out = os.path.join(ROOT, "assets/art/_wip/a2r2/tiles_act1.png")
    atlas.save(out)
    print("wrote", out, atlas.size)


if __name__ == "__main__":
    main()
