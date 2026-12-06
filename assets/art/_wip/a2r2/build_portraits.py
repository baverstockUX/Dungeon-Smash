#!/usr/bin/env python3
"""Round 2 portraits (96 x 96, master palette plus Hearthlight, Ink outline).

Source: one cast sheet generated twice on flow 0uQMmtRHMO8AWBDih7Lp
(A = a0G9gDgIElJ7roLkOBy2, B = KSYG27BPlzG6lOjtx1Cf), same prompt, so the
six read as one cast; each character is taken from the variation that shows
its dominant trait best. Each crop is a square placed so the eye line lands
on rows 36 to 40 (bible 5.1); pixels of neighbouring cells are masked out.
"""
import os
import sys

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "asset-pipeline"))
import scenepix as sp  # noqa: E402

W = os.path.join(ROOT, "assets/art/_wip/a2r2")
SHEETS = {"A": "portraits_A_a0G9.jpg", "B": "portraits_B_KSYG.jpg"}
# id: (sheet, row, eye_y, x0, size, eye_frac)
CAST = {
    "mara": ("A", 0, 75, 15, 300, 0.40),
    "tobin": ("B", 0, 86, 352, 300, 0.40),
    "brenna": ("A", 0, 78, 705, 300, 0.40),
    "ysolde": ("A", 1, 408, 2, 310, 0.43),
    "pip": ("B", 1, 401, 372, 290, 0.41),
    "hal": ("A", 1, 363, 700, 300, 0.40),
}
MAGENTA = (255, 0, 255)
CHROMA = float(os.environ.get("CHROMA", "0.6"))
# Master plus Hearthlight, minus Ember red F3 (bible 4.3 keeps it for hostile
# tells) and minus Flame H4 (it turned cheeks into orange blotches).
ALLOW = [h for h in ("0E0A12 1C1622 2E2536 463B4F 6A5E6E 988C94 CBBFB8 F4EDE1 3A1F1A 5C3324 85502F "
                     "B07444 D9A066 F2CF8C 4A1420 7A1F2B E0602F F7A13B FFE27A 142033 1F3550 2F5470 "
                     "4C7F94 7FB3B8 C2E3DC 25381F 4F6B2E 94B04A 3D2459 6B3F8C A574C9 "
                     "2A140F 5E2A12 A84A18 FFB54D FFE8B0").split()]


def crop(sheet, row, eye_y, x0, size, frac):
    im = np.array(Image.open(os.path.join(W, SHEETS[sheet])).convert("RGB"))
    # mask the other row so a neighbour's arm never enters the crop
    if row == 0:
        im[282:] = MAGENTA
    else:
        im[:286] = MAGENTA
    y0 = int(round(eye_y - frac * size))
    out = np.zeros((size, size, 3), np.uint8)
    out[:] = MAGENTA
    sy0, sy1 = max(0, y0), min(im.shape[0], y0 + size)
    sx0, sx1 = max(0, x0), min(im.shape[1], x0 + size)
    out[sy0 - y0:sy1 - y0, sx0 - x0:sx1 - x0] = im[sy0:sy1, sx0:sx1]
    return Image.fromarray(out)


def build(name):
    sheet, row, eye_y, x0, size, frac = CAST[name]
    src = crop(sheet, row, eye_y, x0, size, frac)
    img, info = sp.process(src, 96, 96, "portrait", "H", key=True, min_size=2, median=3, allow=ALLOW,
                           outline=True, grow=1, chroma_w=CHROMA, lights_on=False)
    a = np.array(img)

    def remap(src_hex, dst_hex, rows=slice(None)):
        sub = a[rows]
        m = (sub[..., :3] == np.array(sp.rgb(src_hex))).all(-1) & (sub[..., 3] > 0)
        sub[m, :3] = sp.rgb(dst_hex)

    if name == "brenna":
        # copper hair: Blood read as pink; Hearthlight H3 is copper
        remap("7A1F2B", "A84A18", slice(0, 42))
    if name == "ysolde":
        # bible 5.3: her hood lining is exactly Velvet V3 and V4
        remap("7A1F2B", "8E2C6E")
        remap("4A1420", "631C55")
    # the bust is cut flat at the bottom edge: fill the bottom row gaps so the
    # cut is a straight line, not a ragged one
    return Image.fromarray(a, "RGBA"), info


if __name__ == "__main__":
    for n in CAST:
        img, info = build(n)
        img.save(os.path.join(W, f"portrait_{n}.png"))
        print(n, info)
