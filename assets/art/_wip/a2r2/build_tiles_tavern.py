#!/usr/bin/env python3
"""Tavern floor tileset (NEW, round 2), drawn at 1:1 in the same 8 x 3 layout
as the dungeon tilesets so RoomTileset can load it unchanged:
  row 0: 8 floorboard top surfaces (2 px lit lip Honey W5 over Tan W4, board
         edge Oak W3, shadow under the board, joist ends below)
  row 1: 8 under-floor fills (Char and Dark oak, joists and gaps)
  row 2: bench top left, middle, right (6 px, one-way), empty (no hazards in
         the tavern), tankard, candle, stool, cask
Light from above; no Ink outline on tiles (bible 8.2); master palette plus
Hearthlight. Not yet loaded by tavern_view.gd (the floor there is a flat
Char rectangle): see the manifest's notes for code.
"""
import os

from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "..", ".."))
H = {"N1": "0E0A12", "N2": "1C1622", "N3": "2E2536", "N4": "463B4F", "N5": "6A5E6E", "N6": "988C94",
     "N7": "CBBFB8", "N8": "F4EDE1", "W1": "3A1F1A", "W2": "5C3324", "W3": "85502F", "W4": "B07444",
     "W5": "D9A066", "W6": "F2CF8C", "H1": "2A140F", "H2": "5E2A12", "H5": "FFB54D", "H6": "FFE8B0",
     "F5": "F7A13B", "F6": "FFE27A"}
C = {k: tuple(int(v[i:i + 2], 16) for i in (0, 2, 4)) + (255,) for k, v in H.items()}
T = (0, 0, 0, 0)
S = 16


def new():
    return [[T] * S for _ in range(S)]


def board(v):
    t = new()
    for x in range(S):
        t[0][x] = C["W5"]
        t[1][x] = C["W4"]
        for y in (2, 3, 4):
            t[y][x] = C["W3"]
        t[5][x] = C["W2"]
        t[6][x] = C["W1"]
        for y in range(7, S):
            t[y][x] = C["H1"]
    # board joint (end of a board) at a varied x, never at the tile edge
    j = {0: 11, 1: 5, 2: None, 3: 9, 4: 3, 5: None, 6: 13, 7: 7}[v]
    if j is not None:
        t[0][j] = C["W4"]
        for y in range(1, 6):
            t[y][j] = C["W2"]
    # knots and wear: 2 px clusters
    for (x, y, c) in {0: [(4, 3, "W2"), (5, 3, "W2")], 1: [(10, 2, "W4"), (11, 2, "W4")], 2: [(7, 4, "W2"), (8, 4, "W2")],
                      3: [(2, 2, "W4"), (3, 2, "W4")], 4: [(9, 3, "W2"), (10, 3, "W2")], 5: [(12, 2, "W4"), (13, 2, "W4")],
                      6: [(5, 4, "W2"), (6, 4, "W2")], 7: [(1, 3, "W2"), (2, 3, "W2")]}[v]:
        t[y][x] = C[c]
    # nail heads on some boards
    if v in (1, 4, 6):
        t[3][j + 2 if j and j < 13 else 2] = C["N5"]
    # below the board: the face of the floor platform, a stacked plank in shadow
    for x in range(S):
        t[7][x] = C["H1"]
        t[8][x] = C["W2"]
        for y in range(9, 15):
            t[y][x] = C["W1"]
        t[15][x] = C["H1"]
    k = (j + 5) % 14 + 1 if j is not None else 8
    for y in range(8, 15):
        t[y][k] = C["H1"]
    return t


def fill(v):
    """Under-floor face: two stacked planks per tile in shadow, top-lit row
    Dark oak, body Char, gaps Hearthlight H1; joints vary per variant."""
    t = new()
    for y0 in (0, 8):
        for x in range(S):
            t[y0][x] = C["W2"]
            for y in range(y0 + 1, y0 + 7):
                t[y][x] = C["W1"]
            t[y0 + 7][x] = C["H1"]
        j = {0: (4, 12), 1: (9, 2), 2: (13, 6), 3: (3, 10), 4: (7, 14), 5: (11, 5), 6: (1, 8), 7: (10, 3)}[v][y0 // 8]
        for y in range(y0, y0 + 7):
            t[y][j] = C["H1"]
    if v in (2, 5):
        t[4][8] = C["H2"]; t[4][9] = C["H2"]
    return t


def bench(kind):
    t = new()
    for x in range(S):
        if (kind == "l" and x < 1) or (kind == "r" and x > 14):
            continue
        t[0][x] = C["W5"]; t[1][x] = C["W4"]
        for y in (2, 3, 4):
            t[y][x] = C["W3"]
        t[5][x] = C["W2"]
    if kind in ("l", "r"):
        lx = 2 if kind == "l" else 12
        for y in range(6, S):
            t[y][lx] = C["W2"]; t[y][lx + 1] = C["W1"]
    return t


def tankard():
    t = new()
    for y in range(8, 16):
        for x in range(4, 10):
            t[y][x] = C["N6"] if x < 7 else C["N5"]
    for x in range(4, 10):
        t[8][x] = C["N7"]; t[15][x] = C["N4"]
    for x in range(5, 9):
        t[7][x] = C["N8"]; t[6][x] = C["N7"]   # foam
    for y in (10, 11, 12, 13):
        t[y][10] = C["N5"]; t[y][11] = C["N5"] if y in (10, 13) else T
    t[11][12] = C["N5"]; t[12][12] = C["N5"]
    return t


def candle():
    t = new()
    for x in range(5, 11):
        t[15][x] = C["W2"]; t[14][x] = C["W3"]
    for y in range(9, 14):
        for x in range(7, 9):
            t[y][x] = C["N7"] if x == 7 else C["N6"]
    t[8][7] = C["N2"]
    for (x, y, c) in [(7, 7, "H5"), (8, 7, "H5"), (7, 6, "H6"), (8, 6, "H5"), (7, 5, "H6"), (7, 4, "H5")]:
        t[y][x] = C[c]
    return t


def stool():
    t = new()
    for x in range(3, 13):
        t[6][x] = C["W5"]; t[7][x] = C["W3"]; t[8][x] = C["W2"]
    for y in range(9, 16):
        t[y][4] = C["W3"]; t[y][5] = C["W2"]
        t[y][10] = C["W3"]; t[y][11] = C["W2"]
    for x in range(5, 11):
        t[12][x] = C["W2"]
    return t


def cask():
    t = new()
    for y in range(2, 16):
        bulge = 1 if 5 <= y <= 12 else 0
        for x in range(2 - bulge, 14 + bulge):
            edge = x in (2 - bulge, 13 + bulge)
            t[y][x] = C["W1"] if edge else (C["W2"] if x in (3 - bulge, 12 + bulge, 6, 10) else C["W3"])
    for x in range(2, 14):
        t[2][x] = C["W4"]; t[3][x] = C["W5"] if 4 <= x <= 11 else C["W4"]
    for hy in (5, 12):
        for x in range(1, 15):
            if t[hy][x] != T:
                t[hy][x] = C["N5"]; t[hy + 1][x] = C["N4"]
    for x in range(2, 14):
        t[15][x] = C["W1"]
    return t


def main():
    tiles = [board(v) for v in range(8)] + [fill(v) for v in range(8)]
    tiles += [bench("l"), bench("m"), bench("r"), new(), tankard(), candle(), stool(), cask()]
    atlas = Image.new("RGBA", (S * 8, S * 3), T)
    for i, t in enumerate(tiles):
        for y in range(S):
            for x in range(S):
                atlas.putpixel(((i % 8) * S + x, (i // 8) * S + y), t[y][x])
    out = os.path.join(ROOT, "assets/art/_wip/a2r2/tiles_tavern.png")
    atlas.save(out)
    print("wrote", out)


if __name__ == "__main__":
    main()
