"""Hybrid trace: the raw figure -> material + tone letter grid at 44 px,
with region rules (game-pixel coordinates of frame 0) to keep materials
apart. Output: an ASCII grid for hand editing (grid_trace_<i>.txt)."""
import sys, os
import numpy as np
from PIL import Image, ImageFilter
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "../../../../tools/asset-pipeline"))
import matpix as mp
import build as B

REFS = {
 "skin": ["E49359", "D38850", "AE6344", "E6995A", "CD8F4B", "F0B070", "C07850", "9A5038"],
 "hair": ["E1CEA8", "E6D6B2", "F2EAD8", "BDB0A0", "FFFFF0", "A09890"],
 "scarf": ["D09720", "C18617", "A57412", "EBC452", "8A5A10", "F0D060"],
 "coat": ["565435", "3C3928", "4B4730", "535736", "585431", "6E6A40", "2A2A1C", "7A7848", "33331F"],
 "patch": ["9A7934", "A77633", "8A6A30", "B08040"],
 "lute": ["BA662F", "9B4F21", "C26623", "B86921", "D07830", "7A3A18", "E09040"],
 "neck": ["7D4D16", "5A3418", "6A4020", "3A2410", "A06A30"],
 "trou": ["583420", "40251D", "3B2520", "6B3A22", "7A4A30"],
 "boot": ["42251C", "2D1E1A", "563722", "6A4530", "201410"],
 "stool": ["9B6334", "904E2E", "7B4C26", "B07848", "5A3018"],
}
RAMP = {"skin": "aABb", "hair": "ghH", "scarf": "yYz", "coat": "cCv", "patch": "pP",
        "lute": "lLmM", "neck": "nNe", "trou": "rRq", "boot": "dDf", "stool": "wWx", "hole": "o"}
NAMES = list(REFS)


def allowed(gx, gy):
    """Materials allowed at game pixel (gx, gy) of frame 0."""
    s = set(NAMES)
    if gy < 9:
        s &= {"skin", "hair", "scarf", "neck", "coat"}
    if gy >= 33:
        s -= {"lute", "scarf", "skin", "hair", "patch", "neck"}
    if gy >= 37 and gx >= 13:
        s &= {"boot", "trou"}
    if gy >= 36 and gx < 13:
        s &= {"coat", "stool", "boot"}
    if gx > 22 and gy < 14:
        s &= {"neck", "skin"}
    inlute = (gx - 16.5) ** 2 + ((gy - 23.5) * 1.05) ** 2 <= 6.2 ** 2
    if not inlute:
        s.discard("lute")
    if gy < 8 or gy > 30:
        s.discard("patch")
    if gx > 10:
        s.discard("patch")
    if gy > 20 and gx > 22:
        s -= {"neck"}
    if gy < 26:
        s -= {"trou", "boot", "stool"}
    return s or {"coat"}


def trace(fig_i, box, scale=0.156, ox=0, oy=0):
    im = Image.open(os.path.join(HERE, "raw/L2_tNe48_sheet3.jpg")).convert("RGB").filter(ImageFilter.MedianFilter(3))
    c = np.array(im.crop((box[0], box[1], box[2] + 1, box[3] + 1))).astype(np.uint8)
    a = c.astype(int)
    mag = (a[..., 0] > 140) & (a[..., 2] > 140) & (a[..., 1] < 120)
    L = mp.lab(c)
    refl, refm = [], []
    for i, n in enumerate(NAMES):
        for r in REFS[n]:
            refl.append(mp.lab(np.array([[mp.hx(r)]], np.uint8))[0, 0]); refm.append(i)
    refl = np.array(refl); refm = np.array(refm)
    d = ((L[..., None, :] - refl[None, None]) ** 2 * np.array([1.0, 1.6, 1.6])).sum(-1)
    h, w = c.shape[:2]
    gw, gh = round(w * scale), round(h * scale)
    sx, sy = w / gw, h / gh
    grid = np.full((gh, gw), ".", dtype="<U1")
    matg = np.full((gh, gw), -1)
    lg = np.zeros((gh, gw))
    for gy in range(gh):
        for gx in range(gw):
            y0, y1 = int(gy * sy), int((gy + 1) * sy); x0, x1 = int(gx * sx), int((gx + 1) * sx)
            m = ~mag[y0:y1, x0:x1]
            if m.mean() < 0.5:
                continue
            al = allowed(gx + ox, gy + oy)
            idx = [i for i, n in enumerate(NAMES) if n in al]
            mask = np.isin(refm, idx)
            dd = d[y0:y1, x0:x1][..., mask]
            best = refm[mask][dd.argmin(-1)]
            Lb = L[y0:y1, x0:x1, 0]
            dark = Lb < 16
            best = np.where(dark, -2, best)[m]
            vals, cnt = np.unique(best, return_counts=True)
            k = vals[cnt.argmax()]
            if k == -2 and cnt.max() < 0.6 * cnt.sum() and len(vals) > 1:
                order = np.argsort(-cnt)
                k = vals[order[1]]
            if k == -2:
                matg[gy, gx] = -2
                continue
            matg[gy, gx] = k
            sel = (np.where(dark, -2, np.where(True, refm[mask][dd.argmin(-1)], 0)) == k) & m
            lg[gy, gx] = Lb[sel].mean() if sel.any() else Lb[m].mean()
    # tones per material: quantiles of lightness
    for i, n in enumerate(NAMES):
        sel = matg == i
        if not sel.any():
            continue
        r = RAMP[n]
        v = lg[sel]
        nt = min(len(r), 3)
        qs = np.quantile(v, [0.3, 0.8]) if nt == 3 else np.quantile(v, [0.5])
        t = np.digitize(lg, qs)
        for gy, gx in zip(*np.where(sel)):
            grid[gy, gx] = r[min(t[gy, gx], nt - 1)]
    grid[matg == -2] = "K"
    return grid


if __name__ == "__main__":
    boxes = [(27, 78, 222, 359), (283, 78, 479, 359), (539, 77, 757, 359)]
    for i, b in enumerate(boxes):
        g = trace(i, b)
        open(os.path.join(HERE, f"trace_{i}.txt"), "w").write("\n".join("".join(r) for r in g) + "\n")
        print(i, g.shape)
        print("\n".join(f"{k:02d} " + "".join(r) for k, r in enumerate(g)))
        break
