#!/usr/bin/env python3
"""Round 3 Act 1 parallax layers, re-pixelled at 1:1 (see vault.py).

mid: composition from flow 2YBX3tZprPKYrDJHNlke gen gBVwDRgRX8ynOERaZhCK
     (three round vaults on squat piers, voussoir rings with keystones, lit
     ring tops, olive drips from the springers, a chain from the middle
     keystone). Wine racks are diamond-lattice racks with a pitched cap and
     no rungs, in Char, under the cap. Transparent openings. Cap N4.
far: composition from gen ObAXJJEwPD0qiCoEPDGU (a back arcade of five small
     arches over a front arcade of four, near-black openings, distant hanging
     lanterns). Opaque, Ink to Umbra with Umbra-lit ring tops; lanterns are
     the only light (Gold and Spark).
Run from the repo root: python3 assets/art/_wip/a2r3/build_act1.py
"""
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import vault as v  # noqa: E402

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out")


def build_mid():
    cv = v.Canvas(360)
    cols = dict(top="N4", body="N3", mortar="N2", lit="N4", soffit="N2", dtop="N3", dbody="N2", seed=11)
    centres = [640 / 6 + k * 640 / 3 for k in range(3)]
    r, ring, spring = 69, 20, 188
    v.arcade(cv, centres, r, ring, spring, cols=cols, reveal=4)
    v.ragged_top(cv, 22, max_courses=3, seed=5)
    # mould: drips from the springers (under each impost), on the pier faces
    for i, cx in enumerate(centres):
        for side in (-1, 1):
            x = int(round(cx + side * (r + 6)))
            ln = 14 + v.h3(i, side, 2) % 26
            v.drip(cv, x, spring + 6, ln)
            if v.h3(i, side, 9) % 2:
                v.drip(cv, x + side * 8, spring + 6, ln // 2 + 6)
        # clumps where water sits: on the haunch of each ring
        side = 1 if i % 2 else -1
        px = int(round(cx + side * (r + ring) * 0.62))
        py = int(spring - (r + ring) * 0.80)
        v.mould_patch(cv, px, py, 24, 8, seed=i, drips=2)
    # drips from the broken top
    for x in (64, 250, 371, 590):
        v.mould_patch(cv, x, 34, 16, 6, seed=x, drips=1)
    # chain from the middle keystone, inside the opening
    v.chain(cv, 320, spring - r + 1, 13)
    # wine racks: diamond lattice, low, Char under the cap; never a ladder
    v.lattice_rack(cv, 70, 142, 264, 336, seed=1)
    v.lattice_rack(cv, 508, 556, 282, 336, seed=2)
    return Image.fromarray(cv.a, "RGBA")


def lantern(cv, x, y_top, y_hang):
    """A distant lantern: chain, 4 x 5 body, 2 px flame (Gold, Spark core)."""
    for y in range(y_top, y_hang):
        cv.put(x + 1, y, "N3" if (y - y_top) % 3 == 0 else "N2")
    rows = [["N3", "N3", "N3", "N3"], ["N2", "F6", "F5", "N2"], ["N2", "F5", "F5", "N2"], ["N3", "N3", "N3", "N3"]]
    for j, row in enumerate(rows):
        for i, c in enumerate(row):
            cv.put(x + i - 1, y_hang + j, c)


def build_far():
    cv = v.Canvas(360, opaque_fill="N1")
    back = dict(top="N2", body="N2", mortar="N1", lit="N3", soffit="N1", dtop="N2", dbody="N1", seed=3, bw=8, bh=4)
    front = dict(top="N2", body="N2", mortar="N1", lit="N3", soffit="N1", dtop="N2", dbody="N1", seed=4)
    bc = [64 + k * 128 for k in range(5)]
    fc = [80 + k * 160 for k in range(4)]
    v.arcade(cv, bc, 44, 10, 78, cols=back, open_fill="N1", reveal=3, voussoirs=13, bottom=118)
    # string course between the arcades: lit top row, then body, then shadow
    for x in range(640):
        for y, c in ((116, "N3"), (117, "N2"), (118, "N2"), (119, "N1")):
            cv.put(x, y, c)
    v.arcade(cv, fc, 61, 14, 231, cols=front, open_fill="N1", reveal=3, voussoirs=15, top_y=120, bottom=316)
    # floor band: low courses, unlit
    for y in range(316, 360):
        for x in range(640):
            cv.put(x, y, v.brick_colour(x, y, 10, 5, "N2", "N2", "N1", "N2", "N1", seed=8, chip=False))
    for y in (316,):
        for x in range(640):
            cv.put(x, y, "N3")
    # distant lanterns hanging in four openings
    lantern(cv, bc[0], 78 - 44 + 1, 52)
    lantern(cv, bc[3], 78 - 44 + 1, 58)
    lantern(cv, fc[0], 231 - 61 + 1, 196)
    lantern(cv, fc[2], 231 - 61 + 1, 210)
    return Image.fromarray(cv.a, "RGBA").convert("RGB").convert("RGBA")


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    build_mid().save(os.path.join(OUT, "act1_mid.png"))
    build_far().save(os.path.join(OUT, "act1_far.png"))
    print("ok")
