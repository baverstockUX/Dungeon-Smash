"""Cellar Archer, round 3: new model (R3-1..3) through matpix, then the
volshade pass, the generated bow replaced by one code-drawn bow (same
length and curve in every frame, bending only on the draw), a nocked arrow
with an F3 tip on the tell, and a 2 px eye.

Inputs raw_arch_{a,b,c}.png come from (bow in marker colours F4 to F6):
  matpix.py strip cellar_archer_r3.json raw/cellar_archer_a.jpg raw_arch_a.png --cell 96 80 --anchor 48 79 --height 54 --ref 0 --min-area 400
  matpix.py strip cellar_archer_r3.json raw/cellar_archer_b.jpg raw_arch_b.png --cell 96 80 --anchor 48 79 --scale 0.342 --min-area 400
  matpix.py strip cellar_archer_r3.json raw/cellar_archer_c.jpg raw_arch_c.png --cell 96 80 --anchor 48 79 --scale 0.342 --min-area 400
(b and c share a's scale corrected for their 768 px previews.)"""
import numpy as np

import common as cm
from common import vs, C

EID = "cellar_archer"
BOW = [C("85502F"), C("B07444"), C("D9A066")]
GRIP = C("5C3324")
STRING = C("CBBFB8")
EMBER = C("B3322F")
CANDLE = C("F4EDE1")
STRAW = C("F2CF8C")
LH = 21  # half the bow length: a 43 px bow, the same in every frame


def find_bow(lab, idx):
    ys, xs = np.where(lab == idx)
    body = np.where((lab != cm.T) & (lab != idx))[1]
    if len(ys) and len(body):
        front = xs > np.median(body)
        ys, xs = ys[front], xs[front]
    if len(ys) < 12:
        return None
    cy = int(round((ys.min() + ys.max()) / 2))
    mid = (ys > cy - 4) & (ys < cy + 4)
    gx = int(xs[mid].max()) if mid.any() else int(np.median(xs))
    return gx, cy


def strip_bow(lab, idx):
    """Remove the generated bow; bow pixels inside the body become the
    nearest body material, the rest transparency."""
    bow = lab == idx
    body = (lab != cm.T) & ~bow
    inside = ndi_fill(body) & bow
    out = lab.copy()
    out[bow & ~inside] = cm.T
    if inside.any():
        res = vs._nearest(np.where((lab > 0) & ~bow, lab, 0), inside)
        out[inside] = np.where(res[inside] > 0, res[inside], cm.INK)
    return out


def strip_string(lab, fi, grip, face):
    """The generated string (thin pale line, classed as fletching) goes: any
    fletching cluster taller than 3 px or lying in front of the body."""
    from scipy import ndimage as ndi
    comp, n = ndi.label(lab == fi)
    ys_all = np.where((lab != cm.T).any(axis=1))[0]
    top = ys_all[0] if len(ys_all) else 0
    for k in range(1, n + 1):
        ys, xs = np.where(comp == k)
        tall = ys.max() - ys.min() >= 3 and xs.max() - xs.min() <= 2
        low = ys.min() > top + 12
        near_bow = grip is not None and xs.max() >= grip[0] - 4
        if tall or (low and near_bow):
            lab[comp == k] = fi + 1000  # marked, removed like the bow
        elif low and ys.max() < 79 - 10:
            lab[comp == k] = face
        elif low:
            lab[comp == k] = fi + 1000  # pale hands: the face/skin material
    m = lab == fi + 1000
    if m.any():
        body = (lab != cm.T) & ~m
        inside = ndi_fill(body) & m
        lab[m & ~inside] = cm.T
        if inside.any():
            res = vs._nearest(np.where((lab > 0) & ~m, lab, 0), inside)
            lab[inside] = np.where(res[inside] > 0, res[inside], cm.INK)
    return lab


def keep_main(lab):
    """Drop islands left by the generated bow (tips, string ends)."""
    from scipy import ndimage as ndi
    comp, n = ndi.label(lab != cm.T, np.ones((3, 3)))
    if n <= 1:
        return lab
    sizes = ndi.sum(np.ones_like(comp), comp, range(1, n + 1))
    big = 1 + int(np.argmax(sizes))
    return np.where(comp == big, lab, cm.T)


def fallback_grip(lab):
    """No bow in the generated frame (hurt): the grip goes in front of the
    leading hand, at the idle grip height above the feet."""
    ys = np.where((lab != cm.T).any(axis=1))[0]
    bot = ys[-1]
    gy = bot - 21
    rows = lab[gy - 4:gy + 5]
    xs = np.where((rows != cm.T).any(axis=0))[0]
    return int(xs[-1]) + 2, int(gy)


def glint(img, x, y):
    """F3 tell glint on the arrow tip: Candle arms round the F3 point."""
    for dx, dy in ((0, -2), (0, 2), (2, 0)):
        cm.put(img, x + dx, y + dy, CANDLE)
    return img


def ndi_fill(mask):
    from scipy import ndimage as ndi
    return ndi.binary_fill_holes(ndi.binary_closing(mask, np.ones((3, 3))))


def draw_bow(img, gx, gy, bend=3, draw=0, arrow=False, release=False):
    """The bow: tips at (gx - bend, gy -/+ LH), belly at the grip (gx, gy),
    a parabola 2 px thick. Upper limb lit (W5 front, W4 back), lower limb
    W4 and W3 (top light). String Bone N7, 1 px: straight between the tips
    at rest, to the nock point (gx - draw) when drawn."""
    pts = []
    for dy in range(-LH, LH + 1):
        t = dy / LH
        x = gx - int(round(bend * t * t))
        y = gy + dy
        up = dy < 0
        front = BOW[2] if up else BOW[1]
        back = BOW[1] if up else BOW[0]
        if abs(dy) >= LH - 1:
            front = back = BOW[0]
        cm.put(img, x, y, front)
        cm.put(img, x - 1, y, back)
        pts += [(x, y), (x - 1, y)]
    # grip wrap (Dark oak) across 3 rows
    for dy in (-1, 0, 1):
        cm.put(img, gx, gy + dy, GRIP)
        cm.put(img, gx - 1, gy + dy, GRIP)
    cm.ink_around(img, pts)
    # string
    tx = gx - bend - 2
    top, bot = gy - LH + 1, gy + LH - 1
    nock = gx - draw if draw else (tx + 1 if release else tx)
    for y in range(top, bot + 1):
        if draw:
            f = 1 - abs(y - gy) / (gy - top)
            x = int(round(tx + (nock - tx) * f))
        else:
            x = nock if release and abs(y - gy) < LH // 2 else tx
        if not (x, y) in set(pts):
            cm.put(img, x, y, STRING)
    if arrow:
        x0 = gx - draw
        for x in range(x0, gx + 4):
            cm.put(img, x, gy, BOW[1])
        cm.put(img, gx + 4, gy, EMBER)
        cm.put(img, gx + 5, gy, EMBER)
        cm.put(img, gx + 4, gy - 1, EMBER)
        cm.put(img, gx + 4, gy + 1, EMBER)
        cm.ink_around(img, [(x, gy) for x in range(x0, gx + 6)] + [(gx + 4, gy - 1), (gx + 4, gy + 1)])
    return img


def build():
    c = cm.cfg(EID)
    bi, fi, ei = c.idx("bow"), c.idx("face"), c.idx("eye")
    A = vs.load(cm.HERE + "/raw_arch_a.png", 10)
    B = vs.load(cm.HERE + "/raw_arch_b.png", 7)
    Cc = vs.load(cm.HERE + "/raw_arch_c.png", 9)

    def frame(fr, bow=None, keep_bow=False):
        """bow: dict(bend, draw, arrow, release) or None (no bow redraw)."""
        info = {}

        def hook(lab):
            lab = cm.limit_emissive(lab, ei, fi)
            if keep_bow:
                return lab
            info["grip"] = find_bow(lab, bi)
            lab = strip_string(lab, c.idx("fletch"), info["grip"], fi)
            if info["grip"] is None and bow is not None:
                info["grip"] = fallback_grip(lab)
            lab = strip_bow(lab, bi)
            if info["grip"] is not None:
                gx = info["grip"][0]
                gy = 79 - 1 - LH
                cy = np.where((lab == c.idx("cloak")).sum(axis=1) >= 4)[0]
                ctop = cy[0] if len(cy) else 0
                for y in range(lab.shape[0]):
                    if abs(y - gy) > 5:
                        lab[y, gx - 1:] = cm.T
                    if y < ctop:
                        lab[y, gx - 6:] = cm.T
            return keep_main(lab)

        img = cm.run(fr, c, hook=hook)
        if bow is not None and info.get("grip"):
            gx, gy = info["grip"]
            gy = 79 - 1 - LH  # bottom tip 1 px above the baseline, every frame
            img = draw_bow(img, gx + bow.get("dx", 0), gy + bow.get("dy", 0), bow.get("bend", 3),
                           bow.get("draw", 0), bow.get("arrow", False), bow.get("release", False))
            if bow.get("glint"):
                img = glint(img, gx + 4, gy)
        return img

    rest = {"bend": 3}
    out = {}
    out["idle"] = [frame(f, rest) for f in A[:4]]
    out["move"] = [frame(f, rest) for f in A[4:10]]
    out["windup"] = [frame(B[0], rest), frame(B[1], {"bend": 4, "draw": 6, "arrow": True}),
                     frame(B[2], {"bend": 5, "draw": 11, "arrow": True}),
                     frame(B[2], {"bend": 5, "draw": 11, "arrow": True, "glint": True})]
    out["attack"] = [frame(B[3], {"bend": 3, "release": True}), frame(B[4], rest), frame(B[5], rest), frame(B[6], rest)]
    out["hurt"] = [frame(Cc[0], rest), frame(Cc[1], rest)]
    out["death"] = [frame(f, keep_bow=True) for f in Cc[2:9]]
    return out


def release_streak(img):
    """Attack frame 1: the shot. A 2 px Candle over Straw streak leaves the
    bow at the grip height (the ranged attack's smear, art bible 5.4); the
    arrow itself is a runtime projectile."""
    img = img.copy()
    gy = 79 - 1 - LH
    xs = np.where(img[gy - 2:gy + 3, :, 3].any(axis=0))[0]
    x0 = int(xs.max()) + 2
    for x in range(x0, min(img.shape[1], x0 + 14)):
        cm.put(img, x, gy, CANDLE)
        if x < x0 + 10:
            cm.put(img, x, gy + 1, STRAW)
    return img
