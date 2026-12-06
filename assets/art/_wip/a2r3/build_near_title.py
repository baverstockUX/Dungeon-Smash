#!/usr/bin/env python3
"""Round 3 tavern near (back wall) and title backdrop.

Both are edits of the round 2 images (same layout) asking for chunky,
hand-made pixel art on a coarse grid; the edits come out with real flat
clusters, so the downscale (768 -> 640) keeps them, and the cleanup stage
(tools/asset-pipeline/cleanpix.py) only merges what quantising breaks up.

near: flow CrjIC4ZInbKTZZRe64vH, gen DdpASBCF9IWYDPL9cJkJ (edit of
      8ZLWZKnlORjLbV3tLxgk). The floor band under the wall (rows 262 to 303,
      the "dead band" behind the patrons) is now floorboards seen from just
      above, a wall-foot shadow, a flagstone hearth apron and a rug. Cap Ash
      N5 (Hearthlight lights allowed only in the fire bodies and candle
      flames); the hearth fire is one step down (no H6 core) so the patrons
      in front of it stay the brightest figures. Window glass transparent.
title: flow p3LPBNTelvEgx8vqCB25, gen DEZ9RfAkbJYtuyAYYA6c (edit of
      tPL5Q4Xk7MA4XMtKJOXX): slate courses, clean sky, warm lanterns.
"""
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "asset-pipeline"))
import cleanpix as cp  # noqa: E402
import scenepix as sp  # noqa: E402

R = sp.rgb
OUT = os.path.join(HERE, "out")
MASTER_H = ("0E0A12 1C1622 2E2536 463B4F 6A5E6E 988C94 CBBFB8 F4EDE1 3A1F1A 5C3324 85502F B07444 D9A066 "
            "F2CF8C 4A1420 7A1F2B E0602F F7A13B FFE27A 142033 1F3550 2F5470 4C7F94 7FB3B8 C2E3DC 25381F "
            "4F6B2E 94B04A 3D2459 6B3F8C A574C9 2A140F 5E2A12 A84A18 E07B23 FFB54D FFE8B0").split()
# the near wall: warm shadows (bible 4.4: tavern shadows W1, W2, H1, H2), no
# Ember red (tells), no cold blues or greens except Moss for herbs and glass
NEAR_ALLOW = [h for h in MASTER_H if h not in ("B3322F", "4C7F94", "7FB3B8", "C2E3DC", "94B04A", "A574C9",
                                                "6B3F8C", "3D2459")]


def find_windows(raw):
    """Magenta glass boxes in the 640 x 360 frame (x0, y0, x1, y1)."""
    im = np.asarray(Image.open(raw).convert("RGB").resize((640, 360), Image.BOX)).astype(int)
    k = ((im[..., 0] + im[..., 2]) / 2 - im[..., 1] > 90) & (np.abs(im[..., 0] - im[..., 2]) < 90)
    boxes = []
    for half in (slice(0, 320), slice(320, 640)):
        ys, xs = np.nonzero(k[:, half])
        boxes.append((int(xs.min() + half.start), int(ys.min()), int(xs.max() + half.start + 1), int(ys.max() + 1)))
    return boxes, k


def build_near():
    raw = os.path.join(HERE, "raw/tavern_near_B_Ddpa.jpg")
    boxes, key = find_windows(raw)
    img, info = sp.process(raw, 640, 360, "near", "H", key=False, allow=NEAR_ALLOW, min_size=3, median=1,
                           black=1)
    img, cinfo = cp.clean(img, ramp="H", posterise_on=False, min_cluster=3, min_region=8, passes=1,
                          mat_passes=1, mat_size=3, label_passes=0, max_same=0)
    a = np.array(img)
    # window glass: transparent inside the measured boxes, with the leading
    # (diagonal lattice) kept as Dark oak where the source had it
    for (x0, y0, x1, y1) in boxes:
        sub = a[y0:y1, x0:x1]
        kk = key[y0:y1, x0:x1]
        sub[kk] = 0
        lead = ~kk
        sub[lead, :3] = R("3A1F1A")
        sub[lead, 3] = 255
    info["windows"] = boxes
    # hearth one step down: no Candle-hot core anywhere in the fire, and
    # the fire-lit stone round it drops one step (H3 -> H2)
    fire = (300, 200, 440, 262)
    x0, y0, x1, y1 = fire
    sub = a[y0:y1, x0:x1]
    for s, d in (("FFE8B0", "FFB54D"), ("FFE27A", "F7A13B"), ("FFB54D", "E07B23"), ("F4EDE1", "CBBFB8")):
        m = (sub[..., :3] == np.array(R(s))).all(-1)
        sub[m, :3] = R(d)
    m = (sub[..., :3] == np.array(R("A84A18"))).all(-1)
    sub[m, :3] = R("5E2A12")
    # light colours are allowed only in the fire bodies and the small candle
    # flames; larger pale areas the generator painted bright (clock face,
    # notice papers) go under the Ash cap: N5 for the palest, Oak for the rest
    from scipy import ndimage
    lightset = np.zeros(a.shape[:2], bool)
    for h in sp.LIGHTS + ["F4EDE1", "FFE8B0", "CBBFB8"]:
        lightset |= (a[..., :3] == np.array(R(h))).all(-1) & (a[..., 3] > 0)
    comp, n = ndimage.label(lightset, structure=np.ones((3, 3)))
    boxes_ok = [(330, 205, 410, 256), (465, 200, 505, 235)]
    remapped = 0
    for ci in range(1, n + 1):
        m = comp == ci
        ys, xs = np.nonzero(m)
        cy, cx = ys.mean(), xs.mean()
        flame = (xs.max() - xs.min() + 1) <= 4 and (ys.max() - ys.min() + 1) >= 2 and m.sum() <= 14 \
            and not (200 <= cx < 250 and 30 <= cy < 75) and not (540 <= cx < 600 and 125 <= cy < 175)  # clock face, notice papers
        if flame or any(b0 <= cx < b2 and b1 <= cy < b3 for (b0, b1, b2, b3) in boxes_ok):
            continue
        L = sp.luma(a[m][:, :3].astype(float))
        a[m, :3] = np.where((L > np.percentile(L, 50))[:, None], np.array(R("6A5E6E")), np.array(R("85502F")))
        remapped += int(m.sum())
    info["light_px_remapped"] = remapped
    a[..., 3] = np.where(a[..., 3] > 0, 255, 0)
    info.update(cinfo)
    return Image.fromarray(a, "RGBA"), info


def build_title():
    raw = os.path.join(HERE, "raw/title_A_DEZ9.jpg")
    # no Arcane: the generator's saturated navy quantised to purple clouds
    allow = [h for h in MASTER_H if h not in ("3D2459", "6B3F8C", "A574C9", "B3322F")]
    img, info = sp.process(raw, 640, 360, "full", "H", min_size=3, median=1, majority_passes=1, allow=allow)
    img, cinfo = cp.clean(img, ramp="H", posterise_on=False, min_cluster=4, min_region=10, passes=1,
                          mat_passes=1, mat_size=3, label_passes=1, mode_size=3, max_same=0)
    a = np.array(img)
    # logo and menu zone (x 176-639, y 0-91): Deep and Slate only, big shapes
    zx0, zy0, zx1, zy1 = 176, 0, 640, 92
    z = a[zy0:zy1, zx0:zx1, :3]
    deep, slate = np.array(R("142033")), np.array(R("1F3550"))
    keep = (z == slate).all(-1) | (z == deep).all(-1)
    z[~keep] = deep
    a[..., 3] = 255
    info.update(cinfo)
    return Image.fromarray(a, "RGBA"), info


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    n, ni = build_near()
    n.save(os.path.join(OUT, "tavern_near.png"))
    t, ti = build_title()
    t.save(os.path.join(OUT, "title_far.png"))
    print("near", ni)
    print("title", ti)
