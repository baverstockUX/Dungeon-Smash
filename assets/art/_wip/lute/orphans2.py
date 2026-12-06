"""List single-pixel same-colour clusters (8-connected, Ink excluded) per
frame of the round 2 Tobin build, in grid and cell coordinates."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from scipy import ndimage as ndi
import tobin2 as T


def orphans(f):
    g = T.outline(T.compose(f))
    if os.environ.get("MERGED"):
        g = T.merge_orphans(g)
    col = np.vectorize(lambda c: T.PAL.get(c, "-"))(g)
    res = []
    for h in sorted(set(col.ravel()) - {"-", T.PAL["K"]}):
        lab, n = ndi.label(col == h, structure=np.ones((3, 3)))
        for k in range(1, n + 1):
            ys, xs = np.where(lab == k)
            if len(ys) == 1:
                res.append((g[ys[0], xs[0]], xs[0], ys[0]))
    return res


if __name__ == "__main__":
    for name, a in T.ANIMS.items():
        for i, f in enumerate(a["frames"]):
            print(name, i, " ".join(f"{c}({x},{y})" for c, x, y in orphans(f)))
