#!/usr/bin/env python3
"""Round 2 title background: edit of round 1 (flow p3LPBNTelvEgx8vqCB25,
gen tPL5Q4Xk7MA4XMtKJOXX): rain removed (the game animates rain), calm sky
upper right for the logo and menu, cleaner clouds and ground. Processed with
scenepix (full range: the title is not a parallax layer); the menu zone
(x 176 to 639, y 0 to 91, where the logo sits) is reduced to Deep C1 and Slate C2 only."""
import os
import sys

import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "asset-pipeline"))
import scenepix as sp  # noqa: E402

W = os.path.join(ROOT, "assets/art/_wip/a2r2")
ZONE = (176, 0, 640, 92)  # covers the logo (title_screen.gd draws it top centre) and the upper right

if __name__ == "__main__":
    img, info = sp.process(os.path.join(W, "title_tPL5.jpg"), 640, 360, "full", "H", min_size=3, median=3,
                           majority_passes=2)
    a = np.array(img)
    x0, y0, x1, y1 = ZONE
    z = a[y0:y1, x0:x1, :3].astype(float)
    L = sp.luma(z)
    thr = np.percentile(L, 70)
    c1, c2 = np.array(sp.rgb("142033")), np.array(sp.rgb("1F3550"))
    zz = np.where((L > thr)[..., None], c2, c1)
    # clean the C1/C2 split: majority then clusters under 6 px
    idx = (L > thr).astype(int)
    idx = sp.majority(idx, np.ones(idx.shape, bool), 2)
    idx, _ = sp.min_cluster(idx, np.ones(idx.shape, bool), 6)
    a[y0:y1, x0:x1, :3] = np.where(idx[..., None] == 1, c2, c1)
    # roof: the slate texture quantised to scattered Ink dots; merge clusters
    # under 7 px into the slate around them (windows and dormers are larger)
    rx0, ry0, rx1, ry1 = 120, 85, 425, 205
    ROOF_CLEAN = False  # tried: merging the slate dots erased the roof against the sky
    sub = a[ry0:ry1, rx0:rx1, :3]
    if not ROOF_CLEAN:
        sub = sub[:0]
    keys = sub[..., 0].astype(int) << 16 | sub[..., 1].astype(int) << 8 | sub[..., 2]
    uniq, inv = np.unique(keys, return_inverse=True)
    idx = inv.reshape(keys.shape)
    idx, _ = sp.min_cluster(idx, np.ones(idx.shape, bool), 7)
    cols = np.stack([(uniq >> 16) & 255, (uniq >> 8) & 255, uniq & 255], -1).astype(np.uint8)
    if ROOF_CLEAN:
        a[ry0:ry1, rx0:rx1, :3] = cols[idx]
    a[..., 3] = 255
    from PIL import Image
    Image.fromarray(a, "RGBA").convert("RGB").convert("RGBA").save(os.path.join(W, "title_far.png"))
    print(info)
