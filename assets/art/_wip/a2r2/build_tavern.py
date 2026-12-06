#!/usr/bin/env python3
"""Round 2 build of the tavern layers, split as the art bible 6 layer table says.

near.png (NEW): back wall, shelves, hearth, forge (1.0, capped at Ash N5).
     Source: edit of the round 1 wall (flow CrjIC4ZInbKTZZRe64vH, gen
     8ZLWZKnlORjLbV3tLxgk): floor removed, window glass keyed out, glow halos
     removed, candles cut to five, tankard banner. Floor and window glass are
     transparent; windows get a clean 2 px oak cross mullion.
far.png: the night road seen through the windows (0.15, capped at Dusk N4,
     lantern exempt). Source: flow 0uQMmtRHMO8AWBDih7Lp, gen e5bW5x4R4Ze1kcJAxQOf.
     No rain: the game animates rain.
mid.png: the foreground (1.25): round 1 silhouettes with the corner barrel
     deleted, beam and braces flattened to Ink and Soot, lantern notches filled.
"""
import os
import sys

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "asset-pipeline"))
import scenepix as sp  # noqa: E402

W = os.path.join(ROOT, "assets/art/_wip/a2r2")
R = sp.rgb
NEAR_ALLOW = ("0E0A12,1C1622,2E2536,463B4F,6A5E6E,3A1F1A,5C3324,85502F,4A1420,7A1F2B,"
              "25381F,4F6B2E,2A140F,5E2A12,A84A18").split(",")
WINDOWS = [(42, 83, 85, 120), (548, 83, 592, 120)]  # measured holes (x0, y0, x1, y1), exclusive


def build_near():
    img, info = sp.process(os.path.join(W, "tavern_wall_B_8ZLW.jpg"), 640, 360, "near", "H", key=True,
                           allow=NEAR_ALLOW, min_size=3, median=1, black=1, grow=1)
    a = np.array(img)
    wine, blood = np.array(R("4A1420")), np.array(R("7A1F2B"))
    for (x0, y0, x1, y1) in WINDOWS:
        # glass and the magenta-stained lead cames become transparent
        sub = a[y0:y1, x0:x1]
        sub[..., 3] = 0
        # a clean 2 px Dark oak cross mullion with a Char shadow row under the transom
        cx, cy = (x0 + x1) // 2, (y0 + y1) // 2
        a[y0:y1, cx - 1:cx + 1, :3] = R("5C3324"); a[y0:y1, cx - 1:cx + 1, 3] = 255
        a[cy - 1:cy + 1, x0:x1, :3] = R("5C3324"); a[cy - 1:cy + 1, x0:x1, 3] = 255
        a[cy + 1, x0:x1, :3] = R("3A1F1A"); a[cy + 1, x0:x1, 3] = 255
        a[cy + 1, cx - 1:cx + 1, :3] = R("5C3324")
        # remaining stray Wine/Blood specks round the frame (magenta blends) go to Char
        ring = a[y0 - 3:y1 + 3, x0 - 3:x1 + 3]
        m = ((ring[..., :3] == wine).all(-1) | (ring[..., :3] == blood).all(-1))
        ring[m, :3] = R("3A1F1A")
    # the bottom edge: any Wine/Blood on the last 3 opaque rows is key contamination
    for y in range(250, 262):
        row = a[y]
        m = ((row[..., :3] == wine).all(-1) | (row[..., :3] == blood).all(-1)) & (row[..., 3] > 0)
        row[m, :3] = R("2E2536")
    # No painted glow (bible 4.6.5): lit pixels are kept only in the fire
    # bodies and the five candle flames; the fire-lit rims of the hearth and
    # forge arches go to Hearthlight H2 (runtime PointLight2D lights them).
    keep = [(340, 192, 396, 252), (468, 198, 506, 226),               # hearth fire, forge mouth
            (114, 84, 125, 97), (511, 91, 522, 104), (322, 136, 333, 149), (396, 135, 407, 148), (219, 196, 230, 209)]
    lights = [np.array(R(h)) for h in sp.LIGHTS]
    for y in range(360):
        for x in range(640):
            if a[y, x, 3] == 0 or any(x0 <= x < x1 and y0 <= y < y1 for (x0, y0, x1, y1) in keep):
                continue
            if any((a[y, x, :3] == c).all() for c in lights):
                lum = float(sp.luma(a[y, x, :3].astype(float)))
                if lum > 99.4:
                    a[y, x, :3] = R("5E2A12")
    # the arch rims round the fire were also painted in Rust H3: same treatment
    for (x0, y0, x1, y1) in [(318, 180, 420, 256), (455, 185, 520, 232)]:
        for y in range(y0, y1):
            for x in range(x0, x1):
                if any(k0 <= x < k1 and k2 <= y < k3 for (k0, k2, k1, k3) in keep[:2]):
                    continue
                if (a[y, x, :3] == np.array(R("A84A18"))).all():
                    a[y, x, :3] = R("5E2A12")
    a[a[..., 3] == 0] = 0
    return Image.fromarray(a, "RGBA"), info


def build_far():
    allow = "0E0A12,1C1622,2E2536,463B4F,142033,1F3550,3A1F1A,5C3324,25381F".split(",")
    img, info = sp.process(os.path.join(W, "tavern_road_e5bW.jpg"), 640, 360, "far", "H", key=False,
                           allow=allow, min_size=4, median=3, black=1)
    a = np.array(img)
    # The windows sit at y 83 to 120 on the near wall and the layer scrolls
    # only sideways, so the horizon band (hills, field wall, lamp) must sit in
    # those rows: lift the image by 112 px and repeat the road below.
    shift = 105
    a = np.concatenate([a[shift:], a[360 - shift:][::-1]], 0)
    # lamp: the lantern quantised dark; give it a lit 2 x 3 flame and a
    # 1 px Spark core (light source, exempt from the cap)
    ys, xs = 158 - shift, 143
    a[ys:ys + 3, xs - 1:xs + 1, :3] = R("FFB54D")
    a[ys + 1, xs - 1, :3] = R("FFE8B0")
    w = 24
    a[:, -w:] = a[:, :w][:, ::-1]
    a[..., 3] = 255
    return Image.fromarray(a, "RGBA"), info


def build_fg():
    src = np.array(Image.open(os.path.join(W, "tavern_mid_round1.png")).convert("RGBA"))
    a = src.copy()
    # delete the corner barrel (critic: it can hide the whole Newcomer)
    a[200:, :, :] = 0
    ink, soot = np.array(R("0E0A12")), np.array(R("1C1622"))
    lights = {R(h) for h in sp.LIGHTS} | {R("D9A066"), R("B07444"), R("F4EDE1"), R("85502F"), R("E0602F")}
    op = a[..., 3] > 0
    is_light = np.array([[tuple(c) in lights for c in row] for row in a[..., :3]]) & op
    # lantern notches: Ink pixels with 2 or more light neighbours become Hearthlight H5
    for _ in range(2):
        nb = np.zeros(op.shape, int)
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nb += np.roll(np.roll(is_light, dy, 0), dx, 1)
        fix = op & ~is_light & (nb >= 2)
        # only inside lantern bodies (rows 50 to 100)
        fix[:50] = False; fix[100:] = False
        a[fix, :3] = R("FFB54D")
        is_light |= fix
    # warm non-light pixels (round 1 rim specks) become Soot: foregrounds are Ink/Soot only
    nonlight = op & ~is_light
    warm = nonlight & ~((a[..., :3] == ink).all(-1) | (a[..., :3] == soot).all(-1))
    a[warm, :3] = soot
    # flatten: 3 x 3 majority on the Ink/Soot pair, then clusters under 4 px merge
    idx = np.where((a[..., :3] == ink).all(-1), 0, 1)
    idx = np.where(is_light, 2, idx)
    keep = is_light
    idx = sp.majority(idx, nonlight, 2, keep)
    idx, _ = sp.min_cluster(idx, op, 4, keep)
    a[(idx == 0) & nonlight, :3] = ink
    a[(idx == 1) & nonlight, :3] = soot
    # beam: Soot body, Ink bottom row (shadow under the beam, light from above)
    a[0:16, :, :3] = np.where((a[0:16, :, 3:] > 0) & ~is_light[0:16, :, None], soot, a[0:16, :, :3])
    a[16:18, :, :3] = np.where((a[16:18, :, 3:] > 0), ink, a[16:18, :, :3])
    hole = a[0:18, :, 3] == 0
    a[0:16][hole[0:16], :3] = soot
    a[16:18][hole[16:18], :3] = ink
    a[0:18, :, 3] = 255
    # seamless wrap: nothing but the beam may cross the left or right edge
    edge_cols = list(range(0, 4)) + list(range(636, 640))
    for x in edge_cols:
        a[18:, x] = 0
    a[a[..., 3] == 0] = 0
    return Image.fromarray(a, "RGBA")


if __name__ == "__main__":
    near, ni = build_near(); near.save(os.path.join(W, "tavern_near.png"))
    far, fi = build_far(); far.save(os.path.join(W, "tavern_far.png"))
    fg = build_fg(); fg.save(os.path.join(W, "tavern_mid.png"))
    print("near", ni, "far", fi)
