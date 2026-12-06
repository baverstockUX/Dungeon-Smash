#!/usr/bin/env python3
"""Round 2 build of the Act 1 parallax layers (far and mid).

far: round 1 raw (flow B, gen 0LJoZZT2IVbxdAVInzwF) re-run through scenepix
     (median, area downscale, levels to the N4 cap, material bands, cluster
     clean-up), mirror seam, lantern specks, 2 x 2 checker fog band.
mid: round 2 raw (flow 0uQMmtRHMO8AWBDih7Lp, gen zRerbiJjsttmk7aLYvWb), same
     pipeline, wine racks redrawn at 1:1 (the generator's racks melt at 640),
     mirror seam. No Ink anywhere (bible 8.2: parallax layers take no outlines).
Run from the repo root: python3 assets/art/_wip/a2r2/build_act1.py
"""
import os
import sys

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "asset-pipeline"))
import scenepix as sp  # noqa: E402

W = os.path.join(ROOT, "assets/art/_wip/a2r2")
EV = os.path.join(ROOT, "production/qa/evidence/art")
C = {k: sp.rgb(v) for k, v in {
    "N1": "0E0A12", "N2": "1C1622", "N3": "2E2536", "N4": "463B4F",
    "W1": "3A1F1A", "W2": "5C3324", "L1": "25381F", "M1": "1B1A10", "M2": "36341C", "M3": "5C5A2A",
    "H4": "E07B23", "H5": "FFB54D", "H6": "FFE8B0", "F5": "F7A13B", "F6": "FFE27A", "F4": "E0602F"}.items()}


def mirror_seam(a, w=24):
    """Right edge strip becomes the mirror of the left edge strip, so column
    639 continues into column 0 (the cut falls inside a pier)."""
    a[:, -w:] = a[:, :w][:, ::-1]
    return a


def put(a, x, y, c, alpha=True):
    if 0 <= x < a.shape[1] and 0 <= y < a.shape[0]:
        a[y, x, :3] = c
        if a.shape[2] == 4 and alpha:
            a[y, x, 3] = 255


def rect(a, x0, y0, x1, y1, c):
    for y in range(y0, y1):
        for x in range(x0, x1):
            put(a, x, y, c)


def rack(a, x0, x1, ytop_l, ytop_r, ybot, lean=0, seed=1):
    """A wine rack at 1:1: posts, shelves every 12 px, bottle ends lying in
    rows. Light from above: tops of planks Dark oak W2, bodies Char W1,
    bottles Moss dark L1 with a Soot punt. Top is broken and sloped (never
    a flat ledge)."""
    rng = np.random.default_rng(seed)
    w = x1 - x0

    def sx(x, y):  # lean: shift by 1 px per `lean` rows above the base
        return x + (int((ybot - y) / lean) if lean else 0)

    for y in range(min(ytop_l, ytop_r), ybot):
        t = (y - min(ytop_l, ytop_r))
        # sloped broken top: per-column top line
        for x in range(x0, x1):
            top = ytop_l + (ytop_r - ytop_l) * (x - x0) / max(1, w)
            if y < top:
                continue
            post = (x - x0) < 3 or (x1 - x) <= 3 or abs(x - (x0 + w // 2)) <= 1
            if post:
                put(a, sx(x, y), y, C["W2"] if (x - x0) % (w // 2) == 0 or (x1 - x) == 3 else C["W1"])
    # shelves
    y = ybot - 2
    rows = []
    while y > min(ytop_l, ytop_r) + 6:
        for x in range(x0, x1):
            top = ytop_l + (ytop_r - ytop_l) * (x - x0) / max(1, w)
            if y - 1 < top:
                continue
            put(a, sx(x, y - 1), y - 1, C["W1"])
            put(a, sx(x, y), y, C["N2"])
        rows.append(y)
        y -= 12
    # bottles between shelves (end-on discs, 6 x 6, 2 rows of rounded corners)
    for ry in rows[:-1]:
        cy = ry - 7
        for half in (0, 1):
            bx0 = x0 + 4 if half == 0 else x0 + w // 2 + 2
            bx1 = x0 + w // 2 - 1 if half == 0 else x1 - 3
            bx = bx0
            while bx + 6 <= bx1:
                if rng.random() < 0.82:
                    for dy in range(6):
                        for dx in range(6):
                            if (dx in (0, 5)) and (dy in (0, 5)):
                                continue
                            yy = cy - 3 + dy
                            top = ytop_l + (ytop_r - ytop_l) * (bx + dx - x0) / max(1, w)
                            if yy < top + 2:
                                continue
                            col = C["N2"]
                            if dy <= 1:
                                col = C["L1"]
                            put(a, sx(bx + dx, yy), yy, col)
                bx += 7


def build_mid():
    mat = ("stone=1C1622,2E2536,463B4F;mould=36341C,5C5A2A@85-135/9")
    img, info = sp.process(os.path.join(W, "act1_mid_A_zRer.jpg"), 640, 360, "mid", "M", key=True,
                           min_size=3, median=3, black=2, materials=mat)
    a = np.array(img)
    # clear the generator's racks (they sit in arch openings) and redraw at 1:1
    a[108:342, 30:101, 3] = 0
    a[170:342, 526:612, 3] = 0
    # restore the pier faces the clear boxes overlapped (columns left of 34 and
    # right of 609 are pier in the source): re-take them from the processed image
    b = np.array(img)
    a[:, :34] = b[:, :34]
    a[:, 609:] = b[:, 609:]
    rack(a, 36, 98, 118, 126, 338, seed=3)
    rack(a, 532, 600, 190, 182, 338, seed=7)
    a = mirror_seam(a)
    a[~(a[..., 3] > 0)] = 0
    out = Image.fromarray(a, "RGBA")
    return out, info


def build_far():
    mat = "stone=0E0A12,1C1622,2E2536;mould=1B1A10,36341C@70-140/7"
    src = os.path.join(EV, "bg_act1_far", "raw.jpg")
    img, info = sp.process(src, 640, 360, "far", "M", key=False, min_size=5, median=5,
                           black=45, gamma=0.9, materials=mat, cap="N3")
    a = np.array(img)
    a = mirror_seam(a)
    # 2 x 2 checker fog band behind the lower arches (bible 6: far walls may
    # use a 2 x 2 ordered checker): Soot over Ink only, rows 250 to 296.
    n1, n2 = np.array(C["N1"]), np.array(C["N2"])
    for y in range(0, 0, 2):  # fog band tried and dropped: it read as a hard rectangle
        for x in range(0, 640, 2):
            if ((x // 2) + (y // 2)) % 2 == 0 and (a[y, x, :3] == n1).all() and (a[y + 1, x + 1, :3] == n1).all():
                a[y:y + 2, x:x + 2, :3] = n2
    # distant lantern specks: 2 x 2 Hearthlight with a 1 px core, deep in the
    # upper arcade openings (bible 6 "distant lantern specks")
    specks = [(66, 182), (150, 204), (296, 170), (356, 210), (508, 188), (570, 176)]
    for (x, y) in specks:
        a[y:y + 2, x:x + 2, :3] = C["F5"]   # master Gold: Act 1 carries the M ramp, not H
        a[y, x, :3] = C["F6"]
        a[y + 2, x, :3] = C["N2"]  # 1 px hook shadow under the lantern keeps it from floating
    # remove the round 1 lantern dots the source carries (they sit off the grid of specks)
    for y in range(0, 360):
        for x in range(0, 640):
            c = tuple(a[y, x, :3])
            if c in (C["H4"], C["H5"], C["F5"], C["F6"], C["F4"]) and not any(abs(x - sx_) <= 2 and abs(y - sy_) <= 2 for sx_, sy_ in specks):
                a[y, x, :3] = C["N2"]
    a[..., 3] = 255
    return Image.fromarray(a, "RGBA").convert("RGB").convert("RGBA"), info


if __name__ == "__main__":
    mid, mi = build_mid()
    mid.save(os.path.join(W, "act1_mid.png"))
    far, fi = build_far()
    far.save(os.path.join(W, "act1_far.png"))
    print("mid", mi, "far", fi)
