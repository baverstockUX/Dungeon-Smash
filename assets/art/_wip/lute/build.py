#!/usr/bin/env python3
"""Lute player (Old Tobin) build: hand-authored fill grids -> frames.

Grids hold palette letters (no outline). Per frame: part transforms (sway,
nod, strum arm, foot tap) are applied to the letter grid, then the Ink
outline is added outside the silhouette and the H5 hearth rim inside it on
top-facing and right-facing (hearth side) edges. Everything is code, so the
volumes are locked between frames.
"""
import json, os, sys
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "../../../.."))

PAL = {
    "K": "0E0A12",
    # skin W3 W4 W5 W6
    "a": "85502F", "A": "B07444", "B": "D9A066", "b": "F2CF8C",
    # hair / moustache N6 N7 N8
    "g": "988C94", "h": "CBBFB8", "H": "F4EDE1",
    # scarf H3 F5 F6
    "y": "A84A18", "Y": "F7A13B", "z": "FFE27A",
    # coat L1 L2 L3
    "c": "25381F", "C": "4F6B2E", "v": "94B04A",
    # patch W2 W3
    "p": "5C3324", "P": "85502F",
    # lute H2 H3 H4 H5
    "l": "5E2A12", "L": "A84A18", "m": "E07B23", "M": "FFB54D",
    # soundhole N2
    "o": "1C1622",
    # neck and pegbox W1 W2 W3
    "n": "3A1F1A", "N": "5C3324", "e": "85502F",
    # trousers N3 N4 N5
    "r": "2E2536", "R": "463B4F", "q": "6A5E6E",
    # boots N2 W1 W2 W3
    "d": "1C1622", "D": "3A1F1A", "f": "5C3324", "F": "85502F",
    # stool W2 W3 W4
    "w": "5C3324", "W": "85502F", "x": "B07444",
    # rim H5
    "*": "FFB54D",
}
RIM = "*"
NO_RIM = set("o")
THIN = set("nNewWx")
NO_SIDE = set("ghH")


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def read_grid(name):
    rows = [r.rstrip("\n") for r in open(os.path.join(HERE, name)) if not r.startswith("#")]
    rows = [r for r in rows if r.strip()]
    w = max(len(r) for r in rows)
    return np.array([list(r.ljust(w, ".")) for r in rows])


def outline_and_rim(g, rim=True, rim_rows=None, side_rows=None):
    """Pad by 1, add Ink outside the silhouette, then the H5 hearth rim:
    top-facing edge pixels in the upper part of the figure, and right-facing
    (hearth side) edge pixels where the material is at least 3 px deep, so
    thin parts (lute neck, stool legs) keep their own colour."""
    h, w = g.shape
    G = np.full((h + 2, w + 2), ".", dtype="<U1")
    G[1:-1, 1:-1] = g
    solid = G != "."
    out = G.copy()
    H, W = G.shape
    for y in range(H):
        for x in range(W):
            if solid[y, x]:
                continue
            if any(0 <= y + dy < H and 0 <= x + dx < W and solid[y + dy, x + dx]
                   for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                out[y, x] = "K"
    if rim:
        lim = rim_rows if rim_rows is not None else int(H * 0.62)
        slim = side_rows if side_rows is not None else H - 3
        for y in range(1, H - 1):
            for x in range(1, W - 1):
                c = G[y, x]
                if c == "." or c in NO_RIM:
                    continue
                up = G[y - 1, x] == "."
                right = not solid[y, x + 1:].any()
                deep = x >= 3 and all(G[y, x - k] != "." for k in (1, 2))
                if (up and y <= lim and c not in THIN) or (right and y <= slim and deep and c not in THIN and c not in NO_SIDE):
                    out[y, x] = RIM
        # a rim pixel with no rim neighbour (8-way) is an orphan: drop it
        rim_m = (out == RIM) & (G != RIM)
        for y, x in zip(*np.where(rim_m)):
            if not any(rim_m[y + dy, x + dx] for dx in (-1, 0, 1) for dy in (-1, 0, 1)
                       if (dx or dy) and 0 <= y + dy < H and 0 <= x + dx < W):
                out[y, x] = G[y, x]
    return out


def to_img(g):
    h, w = g.shape
    a = np.zeros((h, w, 4), np.uint8)
    for y in range(h):
        for x in range(w):
            c = g[y, x]
            if c != ".":
                a[y, x] = rgb(PAL[c]) + (255,)
    return Image.fromarray(a)


# ---------------------------------------------------------------- frames
import pose as P  # noqa: E402

CELL = (96, 80)
ANCHOR = (48, 79)
GW, GH = 33, 42  # fill grid (guide row 1 -> grid row 0)
WAIST = 21       # BODY rows (guide) at or above this sway with the torso

ARMS = {"A": P.ARM_A, "M": P.ARM_M, "D": P.ARM_D, "P0": P.ARM_P0, "P1": P.ARM_P1}

# idle_play: two strums per loop (A up, M, D down, M), the upper body sways
# 1 px towards the hearth and back, the head dips on each down-strum and
# the front toe lifts before each down-strum and taps on it.
ANIMS = {
    "idle_play": {
        "loop": True, "frame_ms": [150] * 8,
        "frames": [dict(arm=a, dxt=t, hd=(0, hy), toe=k, eye=False) for a, t, hy, k in zip(
            "AMDMAMDM", [0, 0, 0, 1, 1, 1, 1, 0], [0, 0, 1, 0, 0, 0, 1, 0], [1, 2, 0, 0, 1, 2, 0, 0])],
    },
    "nod": {
        "loop": False, "frame_ms": [120, 120, 240, 160],
        "frames": [dict(arm="M", dxt=0, hd=hd, toe=0, eye=True) for hd in [(0, 0), (1, 1), (1, 2), (0, 1)]],
    },
    "pause": {
        "loop": True, "frame_ms": [420, 420],
        "frames": [dict(arm="P0", dxt=0, hd=(0, 0), toe=0, eye=True), dict(arm="P1", dxt=0, hd=(0, 1), toe=0, eye=True)],
    },
}
FILES = {"idle_play": "patron_lute-player_idle-play_strip08.png",
         "nod": "patron_lute-player_nod_strip04.png",
         "pause": "patron_lute-player_pause_strip02.png"}


def paint(g, layer, dx=0, dy=0, rows=None, toe=0):
    """Paint span layer onto grid g (guide coords -> grid row y - 1)."""
    for y, spans in layer.items():
        if rows is not None and not rows(y):
            continue
        for x0, s in spans:
            for i, c in enumerate(s):
                if c == "_":
                    continue
                x = x0 + i
                lift = 0
                if toe and y >= 37 and x >= P.TOE_X:
                    lift = min(toe, (x - P.TOE_X) // 2 + 1)
                yy, xx = y - 1 + dy - lift, x + dx
                if 0 <= yy < GH and 0 <= xx < GW:
                    g[yy, xx] = c


def compose(f):
    g = np.full((GH, GW), ".", dtype="<U1")
    t = f["dxt"]
    hx, hy = f["hd"]
    paint(g, P.BODY, rows=lambda y: y > WAIST, toe=f["toe"])
    paint(g, P.BODY, dx=t, rows=lambda y: y <= WAIST)
    paint(g, P.HEAD, dx=t + hx, dy=hy)
    if f["eye"]:
        paint(g, P.EYE_OPEN, dx=t + hx, dy=hy)
    paint(g, P.NECK, dx=t)
    paint(g, P.LUTE, dx=t)
    paint(g, ARMS[f["arm"]], dx=t)
    return g


def frame_image(f):
    return to_img(outline_and_rim(compose(f)))


def base_offset():
    """Cell offset for the figure: frame 0 of idle_play centred on the anchor
    x, boot soles on the anchor row; the same offset for every frame."""
    im = frame_image(ANIMS["idle_play"]["frames"][0])
    bb = im.getbbox()
    ox = ANCHOR[0] - (bb[0] + bb[2]) // 2
    oy = ANCHOR[1] + 1 - bb[3]
    return ox, oy, bb


def strips():
    ox, oy, _ = base_offset()
    out = {}
    for name, a in ANIMS.items():
        cells = []
        for f in a["frames"]:
            im = frame_image(f)
            cell = Image.new("RGBA", CELL, (0, 0, 0, 0))
            cell.alpha_composite(im, (ox, oy))
            cells.append(cell)
        s = Image.new("RGBA", (CELL[0] * len(cells), CELL[1]), (0, 0, 0, 0))
        for i, c in enumerate(cells):
            s.paste(c, (i * CELL[0], 0))
        out[name] = (s, cells)
    return out


def sprite_json():
    anims = {}
    for name, a in ANIMS.items():
        n = len(a["frames"])
        ms = a["frame_ms"]
        anims[name] = {"file": FILES[name], "frames": n, "fps": round(1000 * n / sum(ms), 2),
                       "loop": a["loop"], "frame_ms": ms}
    # alias so SpriteLibrary.make_sprite() starts the strum loop on its own
    anims["idle"] = dict(anims["idle_play"])
    return {"cell": list(CELL), "anchor": list(ANCHOR), "anims": anims}


if __name__ == "__main__":
    out_dir = sys.argv[1] if len(sys.argv) > 1 else "/tmp/lute/out"
    os.makedirs(out_dir, exist_ok=True)
    for name, (s, _) in strips().items():
        s.save(os.path.join(out_dir, FILES[name]))
    json.dump(sprite_json(), open(os.path.join(out_dir, "sprite.json"), "w"), indent=2)
    print("written", out_dir, base_offset())
