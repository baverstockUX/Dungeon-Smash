"""Observations on the round 4 Tobin build, per frame: single-pixel
same-colour clusters (8-connected, Ink excluded) before and after the
build's clean-up pass, interior Ink pixels (N1 with no transparent
4-neighbour), the silhouette bounds and the lute's sound hole visibility.
Cell coordinates."""
import os
import sys

import numpy as np
from scipy import ndimage as ndi

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tobin4 as T  # noqa: E402


def orphans(g):
    col = np.vectorize(lambda c: T.PAL.get(c, "-"))(g)
    res = []
    for h in sorted(set(col.ravel()) - {"-", T.PAL["K"]}):
        lab, n = ndi.label(col == h, structure=np.ones((3, 3)))
        for k in range(1, n + 1):
            ys, xs = np.where(lab == k)
            if len(ys) == 1:
                res.append((g[ys[0], xs[0]], int(xs[0]), int(ys[0])))
    return res


def interior_ink(g):
    """N1 pixels with no transparent pixel among their 8 neighbours
    (outside the cell counts as transparent): Ink used as an interior
    line rather than as the silhouette outline."""
    H, W = g.shape
    out = []
    for y, x in zip(*np.where(g == "K")):
        if not any(not (0 <= y + dy < H and 0 <= x + dx < W) or g[y + dy, x + dx] == "."
                   for dx in (-1, 0, 1) for dy in (-1, 0, 1) if dx or dy):
            out.append((int(x), int(y)))
    return out


def frame_report(f):
    raw = T.raw(f)
    final = T.final(f)
    ys, xs = np.where(final != ".")
    hole = int((final == "o").sum())
    return {
        "orphans_before": orphans(raw),
        "orphans_after": orphans(final),
        "interior_ink": interior_ink(final),
        "bbox": (int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max())),
        "sound_hole_px": hole,
    }


if __name__ == "__main__":
    for name, a in T.ANIMS.items():
        for i, f in enumerate(a["frames"]):
            r = frame_report(f)
            print(f"{name} {i}: bbox x {r['bbox'][0]}..{r['bbox'][2]} y {r['bbox'][1]}..{r['bbox'][3]}"
                  f"  height {r['bbox'][3] - r['bbox'][1] + 1}  width {r['bbox'][2] - r['bbox'][0] + 1}"
                  f"  hole {r['sound_hole_px']}  orphans before {len(r['orphans_before'])}"
                  f" after {len(r['orphans_after'])}  interior ink {len(r['interior_ink'])} {r['interior_ink']}")
