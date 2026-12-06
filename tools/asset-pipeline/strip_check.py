#!/usr/bin/env python3
"""strip_check.py: observations on a sprite folder (sprite.json + strips).

Per animation and frame it reports: off-palette pixels (master palette plus
the given accent ramp), semi-transparent pixels, the canvas against
cell x frames, the figure's height and bottom row, and colour clusters of a
single pixel (8-connected, Ink N1 excluded: a 1 px Ink eye is a feature).
It also reports how far the figure's top and bottom move between frames.
Observations only: it does not pass or fail anything.

Usage: strip_check.py SPRITE_DIR [--ramp H|M|T|V]
"""
import argparse
import json
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pixelize  # noqa: E402

INK = (0x0E, 0x0A, 0x12)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("folder")
    ap.add_argument("--ramp", choices=["H", "M", "T", "V"])
    a = ap.parse_args()
    pal = set(pixelize.palette(a.ramp))
    spec = json.load(open(os.path.join(a.folder, "sprite.json")))
    cw, ch = spec["cell"]
    print(f"folder {a.folder}  cell {cw}x{ch}  anchor {spec.get('anchor')}  ramp {a.ramp}")
    seen = set()
    for name, an in spec["anims"].items():
        path = os.path.join(a.folder, an["file"])
        im = np.array(Image.open(path).convert("RGBA"))
        n = an["frames"]
        alpha = im[..., 3]
        semi = int(((alpha > 0) & (alpha < 255)).sum())
        op = alpha == 255
        cols = {tuple(int(v) for v in p) for p in im[op][:, :3]}
        off = sum(int((op & np.all(im[..., :3] == c, -1)).sum()) for c in cols if c not in pal)
        size_ok = im.shape[1] == cw * n and im.shape[0] == ch
        dup = " (same file as an earlier entry)" if an["file"] in seen else ""
        seen.add(an["file"])
        ms = an.get("frame_ms")
        print(f"\n{name}: {an['file']}{dup}  {im.shape[1]}x{im.shape[0]} (cell x frames {'matches' if size_ok else 'DIFFERS'})"
              f"  frames {n}  fps {an.get('fps')}  loop {an.get('loop')}  frame_ms {ms}")
        print(f"  off-palette {off}  semi-alpha {semi}  colours {len(cols)}")
        tops, bots = [], []
        for i in range(n):
            fr = im[:, i * cw:(i + 1) * cw]
            o = fr[..., 3] == 255
            ys, xs = np.where(o)
            if not len(ys):
                print(f"  frame {i}: empty")
                continue
            tops.append(ys.min()); bots.append(ys.max())
            lone = 0
            for c in {tuple(int(v) for v in p) for p in fr[o][:, :3]}:
                if c == INK:
                    continue
                m = o & np.all(fr[..., :3] == c, -1)
                lab, k = ndi.label(m, structure=np.ones((3, 3)))
                if k:
                    sz = ndi.sum(m, lab, range(1, k + 1))
                    lone += int((np.array(sz) < 2).sum())
            print(f"  frame {i}: height {ys.max() - ys.min() + 1}  bottom row {ys.max()}  x {xs.min()}..{xs.max()}  single-pixel clusters {lone}")
        if tops:
            print(f"  top row range {min(tops)}..{max(tops)}  bottom row range {min(bots)}..{max(bots)}")


if __name__ == "__main__":
    main()
