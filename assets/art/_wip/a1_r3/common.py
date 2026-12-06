"""Round 3 helpers (A1 characters): the volshade pass plus hand-edit tools
used by build_r3.py. All edits are code, so every frame is reproducible."""
import json
import os
import sys

import numpy as np
from scipy import ndimage as ndi

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "../../../.."))
sys.path.insert(0, os.path.join(REPO, "tools/asset-pipeline"))
sys.path.insert(0, os.path.join(REPO, "assets/art/_wip/a1_r2"))
import volshade as vs  # noqa: E402

T, INK, KEEP = vs.T, vs.INK, vs.KEEP
R2 = os.path.join(HERE, "r2_strips")


def C(h):
    return vs.hx(h)


def cfg(eid):
    return vs.Cfg(json.load(open(os.path.join(HERE, "cfg", eid + ".json"))))


def r2(eid, anim):
    sj = json.load(open(os.path.join(R2, eid, "sprite.json")))
    a = sj["anims"][anim]
    return vs.load(os.path.join(R2, eid, a["file"]), a["frames"])


def run(fr, c, hook=None, pairs=(), post=None, fig_box=None, rim=True):
    """volshade on one frame; hook(lab) edits the filled material map,
    post(img, lab) edits the shaded image (before the rim when rim=False is
    passed and the caller adds its own)."""
    if vs.is_flash(fr):
        return fr
    lab, keep = vs.parse(fr, c)
    ot = vs.orig_tones(fr, lab, c) if c.light.get("detail") else None
    lab = vs.fill(lab)
    if hook:
        lab = hook(lab)
    lab = vs.outline(lab, protect=tuple(c.emissive))
    tone = vs.shade(lab, c, ot, fig_box)
    if pairs:
        tone = vs.selective_lines(lab, tone, c, pairs)
    img = vs.render(lab, tone, c, keep)
    if rim:
        img = vs.rim(img, lab, c, fig_box=fig_box)
    if post:
        img = post(img, lab)
    return img


def limit_emissive(lab, idx, into, max_px=2, side="right"):
    """Shrink each emissive cluster (an eye) to max_px pixels: keep the
    front-most top pixels, the rest become material `into` (art bible 5.3:
    1 to 2 px emissive eyes)."""
    comp, n = ndi.label(lab == idx)
    for k in range(1, n + 1):
        ys, xs = np.where(comp == k)
        if len(ys) <= max_px:
            continue
        order = sorted(zip(ys, xs), key=lambda p: (-p[1] if side == "right" else p[1], p[0]))
        pts = set(zip(ys, xs))
        keep = [order[0]]
        while len(keep) < max_px:
            y0, x0 = keep[-1]
            nxt = [q for q in ((y0, x0 - 1), (y0, x0 + 1), (y0 - 1, x0), (y0 + 1, x0)) if q in pts and q not in keep]
            if not nxt:
                break
            keep.append(nxt[0])
        keep = set(keep)
        for y, x in zip(ys, xs):
            if (y, x) not in keep:
                lab[y, x] = into
    return lab


def scale_part(lab, idx, s, pivot, behind=()):
    """Scale the pixels of material idx by s about pivot (x, y), nearest
    neighbour, adding new pixels only over transparency, Ink or the labels
    in `behind` (so a bigger club grows outwards, not over the head)."""
    h, w = lab.shape
    src = lab == idx
    if not src.any():
        return lab
    px, py = pivot
    out = lab.copy()
    ys, xs = np.where(src)
    x0, x1 = int((xs.min() - px) * s + px) - 2, int((xs.max() - px) * s + px) + 3
    y0, y1 = int((ys.min() - py) * s + py) - 2, int((ys.max() - py) * s + py) + 3
    for y in range(max(0, y0), min(h, y1)):
        for x in range(max(0, x0), min(w, x1)):
            sx, sy = int(round((x - px) / s + px)), int(round((y - py) / s + py))
            if 0 <= sx < w and 0 <= sy < h and src[sy, sx]:
                if out[y, x] in (T, INK) or out[y, x] in behind:
                    out[y, x] = idx
    return out


def scale_map(lab, s, anchor):
    """Nearest-neighbour rescale of a whole material map about the anchor
    (feet stay on the baseline)."""
    h, w = lab.shape
    ax, ay = anchor
    out = np.full_like(lab, T)
    for y in range(h):
        for x in range(w):
            sx, sy = int(round((x - ax) / s + ax)), int(round((y - ay) / s + ay))
            if 0 <= sx < w and 0 <= sy < h:
                out[y, x] = lab[sy, sx]
    return out


def put(img, x, y, rgb):
    h, w = img.shape[:2]
    if 0 <= x < w and 0 <= y < h:
        img[y, x] = tuple(rgb) + (255,)


def opaque(img, x, y):
    h, w = img.shape[:2]
    return 0 <= x < w and 0 <= y < h and img[y, x, 3] > 0


def ink_around(img, pts):
    """Ink N1 on transparent 4-neighbours of pts (outline outside a thin
    part such as a bow limb)."""
    s = set(pts)
    for x, y in pts:
        for dx, dy in vs.N4:
            nx, ny = x + dx, y + dy
            if (nx, ny) not in s and not opaque(img, nx, ny):
                put(img, nx, ny, vs.INK_RGB)


def remove_lone(img, keep=()):
    """Pixels with no same-colour 4-neighbour and no Ink-only surround are
    replaced by their most common 8-neighbour colour (orphan clean-up).
    Ink, transparency and colours in keep are left alone."""
    h, w = img.shape[:2]
    out = img.copy()
    for y in range(h):
        for x in range(w):
            if img[y, x, 3] == 0:
                continue
            c = tuple(int(v) for v in img[y, x, :3])
            if c == vs.INK_RGB or c in keep:
                continue
            same = any(opaque(img, x + dx, y + dy) and tuple(int(v) for v in img[y + dy, x + dx, :3]) == c
                       for dx, dy in vs.N4)
            if same:
                continue
            cnt = {}
            for dx, dy in vs.N8:
                if opaque(img, x + dx, y + dy):
                    k = tuple(int(v) for v in img[y + dy, x + dx, :3])
                    if k != vs.INK_RGB:
                        cnt[k] = cnt.get(k, 0) + 1
            if cnt:
                k = max(cnt.items(), key=lambda kv: kv[1])[0]
                out[y, x] = k + (255,)
    return out


def bbox(img):
    a = img[..., 3] > 0
    ys, xs = np.where(a.any(axis=1))[0], np.where(a.any(axis=0))[0]
    return xs[0], ys[0], xs[-1], ys[-1]
