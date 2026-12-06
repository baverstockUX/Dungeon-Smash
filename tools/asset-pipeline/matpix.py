#!/usr/bin/env python3
"""Material-aware pixeliser: generated sprite sheet -> clean game strip.

Round 2 replacement for per-pixel nearest-colour quantising, which turned JPEG
noise and AI micro-shading into single-pixel speckle (critic round 1). Instead
of asking "which palette colour is this pixel nearest to", this asks two
separate questions, each answered at the right resolution:

1. Which MATERIAL is this pixel (hair, tunic, scarf, leather, steel...)?
   Answered at source resolution after a median filter, by nearest reference
   colour in CIELAB, then voted per game pixel and cleaned so every material
   region is at least 2 px.
2. Which TONE of that material's 3 or 4 tone ramp?  Answered from the mean
   lightness of the material's source pixels in the block, normalised per
   material across the whole sheet (so every frame of a sheet shades alike),
   then top-lit (art bible 4.6: a top edge lifts one step, an underside drops
   one step), then cleaned so every tone cluster is at least 2 px.

Then: Ink outer outline, selective interior lines (darkest tone of the local
material, never Ink, except where a material allows it, e.g. eyes in skin),
rim light on the top edge, orphan removal, feet on the baseline, torso on
the anchor x, equal cells.

Every colour written comes from a material ramp, so the output is always on
palette; colours are fixed per material, so a character cannot drift in hue
between sheets (Newcomer hair colour, round 1).

Usage:
  matpix.py strip CONFIG.json IN.jpg OUT.png [--frames 0,1,2] [--scale S]
      [--height H --ref I] [--lift i:px,...] [--shift i:px,...] [--figs PREFIX]
      [--expect N] [--min-area A] [--flip]
  matpix.py probe IN.jpg [K]   print the K main colours of the figures (to
      write a config's material reference colours)

CONFIG.json (one per character):
  {"cell": [128, 80], "anchor": [64, 79], "ink_l": 14,
   "materials": {
     "tunic": {"refs": ["4E647C", "2F3F55"], "ramp": ["1F3550", "2F5470", "4C7F94", "7FB3B8"],
               "torso": true, "cuts": [0.3, 0.75]},
     "eye":   {"refs": ["D03020"], "ramp": ["B3322F"], "emissive": true}
   },
   "rim": "F2CF8C", "rim_depth": 0.45, "rim_mats": ["hair", "tunic"],
   "ink_keep_in": ["skin"], "top_light": true}
A ramp lists 3 tones (shadow, base, light) plus an optional 4th highlight used
only by top edges. "cuts" split the normalised lightness into the 3 tones.
"""
import argparse
import json
import os
import sys
from collections import deque

import numpy as np
from PIL import Image, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sprite_strip  # noqa: E402  (key_mask, figures, split_widest)

INK = (0x0E, 0x0A, 0x12)
TRANSP = -1
INKID = -2


def hx(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def lab(arr):
    """sRGB uint8 (..., 3) -> CIELAB float (..., 3)."""
    a = arr.astype(np.float64) / 255.0
    a = np.where(a > 0.04045, ((a + 0.055) / 1.055) ** 2.4, a / 12.92)
    x = (a[..., 0] * 0.4124 + a[..., 1] * 0.3576 + a[..., 2] * 0.1805) / 0.95047
    y = a[..., 0] * 0.2126 + a[..., 1] * 0.7152 + a[..., 2] * 0.0722
    z = (a[..., 0] * 0.0193 + a[..., 1] * 0.1192 + a[..., 2] * 0.9505) / 1.08883

    def f(t):
        return np.where(t > 0.008856, np.cbrt(t), 7.787 * t + 16 / 116)
    fx, fy, fz = f(x), f(y), f(z)
    return np.stack([116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz)], -1)


class Cfg:
    def __init__(self, path):
        c = json.load(open(path))
        self.raw = c
        self.cell = c.get("cell", [128, 80])
        self.anchor = c.get("anchor", [64, 79])
        self.ink_l = c.get("ink_l", 14)
        self.ink_share = c.get("ink_share", 0.45)
        self.chroma = c.get("chroma", 1.6)
        self.names = list(c["materials"].keys())
        self.mats = [c["materials"][n] for n in self.names]
        self.refs, self.ref_mat = [], []
        for i, m in enumerate(self.mats):
            for r in m["refs"]:
                self.refs.append(hx(r))
                self.ref_mat.append(i)
        self.ref_lab = lab(np.array(self.refs, dtype=np.uint8))
        self.ref_mat = np.array(self.ref_mat)
        self.ramps = [[hx(h) for h in m["ramp"]] for m in self.mats]
        self.rim = hx(c["rim"]) if c.get("rim") else None
        self.rim_depth = c.get("rim_depth", 0.45)
        self.rim_mats = {self.names.index(n) for n in c.get("rim_mats", self.names) if n in self.names}
        self.ink_keep = {self.names.index(n) for n in c.get("ink_keep_in", []) if n in self.names}
        self.top_light = c.get("top_light", True)
        self.torso = {i for i, m in enumerate(self.mats) if m.get("torso")}
        self.emissive = {i for i, m in enumerate(self.mats) if m.get("emissive")}
        self.median = c.get("median", 5)
        self.min_cluster = c.get("min_cluster", 2)
        # materials that only catch JPEG fringe (outline blended with the
        # magenta key): dark fringe becomes outline, light fringe background
        self.thin = {self.names.index(n) for n in c.get("outline_outside", []) if n in self.names}
        self.as_ink = {i for i, m in enumerate(self.mats) if m.get("as_ink")}
        self.as_clear = {i for i, m in enumerate(self.mats) if m.get("as_clear")}


def classify(rgb, alpha, cfg):
    """Material id per source pixel: TRANSP, INKID or an index into cfg.mats."""
    L = lab(rgb)
    out = np.full(alpha.shape, TRANSP, dtype=np.int32)
    op = alpha > 0
    d = (L[..., None, 0] - cfg.ref_lab[None, None, :, 0]) ** 2 + cfg.chroma * (
        (L[..., None, 1] - cfg.ref_lab[None, None, :, 1]) ** 2 + (L[..., None, 2] - cfg.ref_lab[None, None, :, 2]) ** 2)
    best = cfg.ref_mat[d.argmin(-1)]
    out[op] = best[op]
    ink = op & (L[..., 0] < cfg.ink_l)
    # an emissive pixel is never ink
    out[ink & ~np.isin(out, list(cfg.emissive))] = INKID
    if cfg.as_ink:
        out[np.isin(out, list(cfg.as_ink))] = INKID
    if cfg.as_clear:
        out[np.isin(out, list(cfg.as_clear))] = TRANSP
    return out, L[..., 0]


def vote_down(mat, Lsrc, nw, nh, cfg):
    """Per game pixel: majority material (transparent if most of the block is
    background) and the mean source lightness of that material in the block.
    Emissive materials win a block with a small share (eyes are tiny)."""
    h, w = mat.shape
    gm = np.full((nh, nw), TRANSP, dtype=np.int32)
    gl = np.zeros((nh, nw))
    sx, sy = w / nw, h / nh
    nm = len(cfg.mats)
    for y in range(nh):
        y0, y1 = int(y * sy), max(int(y * sy) + 1, int((y + 1) * sy))
        for x in range(nw):
            x0, x1 = int(x * sx), max(int(x * sx) + 1, int((x + 1) * sx))
            blk = mat[y0:y1, x0:x1].ravel()
            n = blk.size
            clear = np.count_nonzero(blk == TRANSP)
            if clear >= n * 0.5:
                continue
            cnt = np.bincount(blk[blk >= 0], minlength=nm) if np.any(blk >= 0) else np.zeros(nm, int)
            inkn = np.count_nonzero(blk == INKID)
            em = [i for i in cfg.emissive if cnt[i] >= max(2, n * 0.12)]
            if em:
                m = max(em, key=lambda i: cnt[i])
            elif inkn >= (n - clear) * cfg.ink_share:
                m = INKID
            else:
                m = int(cnt.argmax()) if cnt.max() > 0 else INKID
            gm[y, x] = m
            if m >= 0:
                lb = Lsrc[y0:y1, x0:x1].ravel()[blk == m]
                gl[y, x] = lb.mean()
    return gm, gl


N4 = ((1, 0), (-1, 0), (0, 1), (0, -1))
N8 = [(dx, dy) for dx in (-1, 0, 1) for dy in (-1, 0, 1) if dx or dy]


def clean_labels(lbl, passes, protect, min_size):
    """Reassign pixels in connected regions (4-connected, same label) smaller
    than min_size to the most common opaque 8-neighbour label outside the
    region. TRANSP is never changed and never assigned."""
    h, w = lbl.shape
    for _ in range(passes):
        seen = np.zeros_like(lbl, dtype=bool)
        changed = False
        for y in range(h):
            for x in range(w):
                v = lbl[y, x]
                if seen[y, x] or v == TRANSP:
                    continue
                comp = [(x, y)]
                seen[y, x] = True
                q = deque(comp)
                while q:
                    cx, cy = q.popleft()
                    for dx, dy in N4:
                        nx, ny = cx + dx, cy + dy
                        if 0 <= nx < w and 0 <= ny < h and not seen[ny, nx] and lbl[ny, nx] == v:
                            seen[ny, nx] = True
                            comp.append((nx, ny))
                            q.append((nx, ny))
                if len(comp) >= min_size or v in protect:
                    continue
                cnt = {}
                cs = set(comp)
                for cx, cy in comp:
                    for dx, dy in N8:
                        nx, ny = cx + dx, cy + dy
                        if 0 <= nx < w and 0 <= ny < h and (nx, ny) not in cs:
                            n = lbl[ny, nx]
                            if n != TRANSP:
                                cnt[n] = cnt.get(n, 0) + 1
                if cnt:
                    nv = max(cnt.items(), key=lambda kv: kv[1])[0]
                    for cx, cy in comp:
                        lbl[cy, cx] = nv
                    changed = True
        if not changed:
            break
    return lbl


def tone_map(gm, gl, cfg, norm):
    """Tone index per pixel. The material's median lightness over the whole
    sheet is its base tone; a block clearly darker ("dl"[0] L units below the
    median) is shadow, clearly lighter ("dl"[1] above) is light. A flat
    source region therefore stays one flat tone (no invented speckle)."""
    h, w = gm.shape
    tone = np.zeros((h, w), dtype=np.int32)
    for y in range(h):
        for x in range(w):
            m = gm[y, x]
            if m < 0:
                continue
            ramp = cfg.ramps[m]
            if len(ramp) == 1:
                continue
            med = norm[m]
            dl = cfg.mats[m].get("dl", [-9, 10])
            v = gl[y, x]
            tone[y, x] = 0 if v < med + dl[0] else (2 if v > med + dl[1] else 1)
            tone[y, x] = min(tone[y, x], len(ramp) - 1)
    return tone


def smooth_tones(gm, tone, passes=2):
    """Majority filter inside each material: a pixel takes the tone held by
    at least 5 of its same-material 8-neighbours."""
    h, w = gm.shape
    for _ in range(passes):
        t2 = tone.copy()
        for y in range(1, h - 1):
            for x in range(1, w - 1):
                m = gm[y, x]
                if m < 0:
                    continue
                cnt = {}
                for dx, dy in N8:
                    if gm[y + dy, x + dx] == m:
                        k = tone[y + dy, x + dx]
                        cnt[k] = cnt.get(k, 0) + 1
                if cnt:
                    k, n = max(cnt.items(), key=lambda kv: kv[1])
                    if n >= 5 and k != tone[y, x]:
                        t2[y, x] = k
        tone = t2
    return tone


def clean_tones(gm, tone, cfg):
    """Tone clusters of at least min_cluster px inside each material: run the
    region cleaner on a combined (material, tone) label, but only let a pixel
    move to a tone of its own material."""
    h, w = gm.shape
    comb = np.where(gm >= 0, gm * 8 + tone, TRANSP)
    for _ in range(3):
        seen = np.zeros((h, w), dtype=bool)
        changed = False
        for y in range(h):
            for x in range(w):
                v = comb[y, x]
                if seen[y, x] or v == TRANSP:
                    continue
                comp = [(x, y)]
                seen[y, x] = True
                q = deque(comp)
                while q:
                    cx, cy = q.popleft()
                    for dx, dy in N4:
                        nx, ny = cx + dx, cy + dy
                        if 0 <= nx < w and 0 <= ny < h and not seen[ny, nx] and comb[ny, nx] == v:
                            seen[ny, nx] = True
                            comp.append((nx, ny))
                            q.append((nx, ny))
                m = v // 8
                if len(comp) >= cfg.min_cluster or m in cfg.emissive:
                    continue
                cnt = {}
                cs = set(comp)
                for cx, cy in comp:
                    for dx, dy in N8:
                        nx, ny = cx + dx, cy + dy
                        if 0 <= nx < w and 0 <= ny < h and (nx, ny) not in cs:
                            n = comb[ny, nx]
                            if n != TRANSP and n // 8 == m:
                                cnt[n] = cnt.get(n, 0) + 1
                if cnt:
                    nv = max(cnt.items(), key=lambda kv: kv[1])[0]
                    for cx, cy in comp:
                        comb[cy, cx] = nv
                    changed = True
        if not changed:
            break
    return np.where(gm >= 0, comb % 8, 0)


def render(gm, tone, cfg):
    h, w = gm.shape
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    for y in range(h):
        for x in range(w):
            m = gm[y, x]
            if m == TRANSP:
                continue
            if m == INKID:
                px[x, y] = INK + (255,)
            else:
                ramp = cfg.ramps[m]
                px[x, y] = ramp[min(tone[y, x], len(ramp) - 1)] + (255,)
    return img


def process_figure(rgb, alpha, nw, nh, cfg, norm=None):
    """Source crop -> (material map, lightness map) at game size."""
    mat, Ls = classify(rgb, alpha, cfg)
    gm, gl = vote_down(mat, Ls, nw, nh, cfg)
    return gm, gl


def finish(gm, gl, cfg, norm):
    # 1 px margin so an outline can be added outside thin parts
    gm = np.pad(gm, 1, constant_values=TRANSP)
    gl = np.pad(gl, 1)
    h, w = gm.shape
    # 1. silhouette: drop lone opaque pixels and fill pinholes
    for y in range(h):
        for x in range(w):
            if gm[y, x] == TRANSP:
                continue
            open_ = sum(1 for dx, dy in N4 if not (0 <= x + dx < w and 0 <= y + dy < h) or gm[y + dy, x + dx] == TRANSP)
            if open_ >= 3:
                gm[y, x] = TRANSP
    lock = np.zeros((h, w), dtype=bool)
    # 2. interior ink: keep thin lines inside allowed materials (eyes, brow),
    #    otherwise the pixel joins the most common neighbouring material
    snap = gm.copy()
    for y in range(h):
        for x in range(w):
            if snap[y, x] != INKID:
                continue
            nb = [snap[y + dy, x + dx] if 0 <= x + dx < w and 0 <= y + dy < h else TRANSP for dx, dy in N8]
            if TRANSP in [snap[y + dy, x + dx] if 0 <= x + dx < w and 0 <= y + dy < h else TRANSP for dx, dy in N4]:
                continue  # silhouette edge: stays Ink
            mats = [n for n in nb if n >= 0]
            if not mats:
                continue
            keep = [k for k in cfg.ink_keep if mats.count(k) >= 3]
            if keep:
                continue
            top = max(set(mats), key=mats.count)
            gm[y, x] = top
            gl[y, x] = -1e9  # darkest tone of that material (selective outline)
            lock[y, x] = True
    # 3. material regions at least min_cluster px
    gm = clean_labels(gm, 3, cfg.emissive | {INKID}, cfg.min_cluster)
    # 4. tones
    tone = tone_map(gm, gl, cfg, norm)
    tone = smooth_tones(gm, tone, cfg.raw.get("tone_smooth", 2))
    tone[lock & (gm >= 0)] = 0
    if cfg.top_light:
        t2 = tone.copy()
        for y in range(h):
            for x in range(w):
                m = gm[y, x]
                if m < 0 or m in cfg.emissive or len(cfg.ramps[m]) < 3 or lock[y, x]:
                    continue
                up = gm[y - 1, x] if y > 0 else TRANSP
                dn = gm[y + 1, x] if y < h - 1 else TRANSP
                dn2 = gm[y + 2, x] if y < h - 2 else TRANSP
                if up != m and dn == m:
                    t2[y, x] = min(tone[y, x] + 1, 2)
                elif dn != m and up == m and dn2 != m:
                    t2[y, x] = max(tone[y, x] - 1, 0)
        tone = t2
    tone = clean_tones(gm, tone, cfg)
    tone[lock & (gm >= 0)] = 0
    # 5. outer outline: every opaque pixel touching transparency is Ink
    out = gm.copy()
    for y in range(h):
        for x in range(w):
            if gm[y, x] == TRANSP:
                continue
            if any(not (0 <= x + dx < w and 0 <= y + dy < h) or gm[y + dy, x + dx] == TRANSP for dx, dy in N4):
                if gm[y, x] in cfg.thin:
                    # thin materials (a blade, a bow limb) keep their colour and
                    # get the Ink line outside, so a 1 to 2 px blade survives
                    for dx, dy in N4:
                        nx, ny = x + dx, y + dy
                        if 0 <= nx < w and 0 <= ny < h and gm[ny, nx] == TRANSP:
                            out[ny, nx] = INKID
                else:
                    out[y, x] = INKID
    # an emissive pixel on the edge stays (an eye at the face edge)
    for y in range(h):
        for x in range(w):
            if gm[y, x] in cfg.emissive:
                out[y, x] = gm[y, x]
    img = render(out, tone, cfg)
    if cfg.raw.get("lock_colours"):
        # optional: selective interior lines in a per-material marker colour,
        # so a later pass (volshade.py) can keep them where they were drawn
        lpx = img.load()
        for y in range(h):
            for x in range(w):
                m = out[y, x]
                if lock[y, x] and m >= 0 and cfg.names[m] in cfg.raw["lock_colours"]:
                    lpx[x, y] = hx(cfg.raw["lock_colours"][cfg.names[m]]) + (255,)
    # 6. rim light: first material pixel under the top outline, upper part
    if cfg.rim:
        px = img.load()
        rows = [y for y in range(h) if (out[y] != TRANSP).any()]
        if rows:
            top, bot = rows[0], rows[-1]
            limit = top + (bot - top) * cfg.rim_depth
            tops = []
            for x in range(w):
                y = 0
                while y < h and out[y, x] == TRANSP:
                    y += 1
                tops.append(y)
            for x in range(w):
                y = tops[x]
                if cfg.raw.get("rim_flat") and not ((x > 0 and tops[x - 1] == y) or (x + 1 < w and tops[x + 1] == y)):
                    continue  # rim only along flat top runs, not down stair-stepped sides
                while y < h and out[y, x] == INKID:
                    y += 1
                if y < h and y <= limit and out[y, x] >= 0 and out[y, x] in cfg.rim_mats and out[y - 1, x] == INKID:
                    px[x, y] = cfg.rim + (255,)
                    # bosses: 2 px rim (art bible 4.6 rule 3)
                    for k in range(1, cfg.raw.get("rim_width", 1)):
                        if y + k < h and out[y + k, x] >= 0 and out[y + k, x] not in cfg.emissive:
                            px[x, y + k] = cfg.rim + (255,)
    # 7. highlight tone (4th ramp entry) on top edges of materials that have one
    px = img.load()
    for y in range(1, h):
        for x in range(w):
            m = out[y, x]
            if m >= 0 and len(cfg.ramps[m]) >= 4 and tone[y, x] == 2 and out[y - 1, x] != m \
                    and px[x, y][:3] != (cfg.rim or ()) and y + 1 < h and out[y + 1, x] == m:
                # only where the top edge is wide enough (a run of 2+ along x)
                if (x + 1 < w and out[y, x + 1] == m and tone[y, x + 1] == 2 and out[y - 1, x + 1] != m) or \
                   (x > 0 and out[y, x - 1] == m and tone[y, x - 1] == 2 and out[y - 1, x - 1] != m):
                    px[x, y] = cfg.ramps[m][3] + (255,)
    return img, out


def head_width(rgb, alpha, cfg, mat_name):
    """Width in source pixels of the head-material blob nearest the top of
    the figure (hair). Used to keep a character's head the same size in
    every sheet, whatever the pose (art bible Appendix B step 5)."""
    if mat_name not in cfg.names:
        return None
    mid = cfg.names.index(mat_name)
    mat, _ = classify(rgb, alpha, cfg)
    m = mat == mid
    ys, xs = np.nonzero(m)
    if ys.size == 0:
        return None
    y0 = ys.min()
    band = m[y0:y0 + max(4, int(m.shape[0] * 0.25))]
    cols = np.nonzero(band.any(0))[0]
    # the head blob: the run of occupied columns containing the topmost pixel
    top_x = xs[ys == y0][0]
    occ = set(cols.tolist())
    l = r = top_x
    while l - 1 in occ or l - 2 in occ:
        l -= 1
    while r + 1 in occ or r + 2 in occ:
        r += 1
    return r - l + 1


def head_mask(out, cfg, hair, skin):
    """Pixels of the head: the hair blob nearest the top of the figure plus
    the face skin joined to it, and the Ink ring around them that touches
    nothing else. Returns (mask, (x0, y0, x1, y1)) of the non-Ink part."""
    h, w = out.shape
    ys, xs = np.nonzero(out == hair)
    if ys.size == 0:
        return None, None
    rows = np.nonzero((out != TRANSP).any(1))[0]
    limit = rows[0] + int((rows[-1] - rows[0]) * 0.45)
    i = int(np.argmin(ys))
    seed = (xs[i], ys[i])
    m = np.zeros((h, w), dtype=bool)
    m[seed[1], seed[0]] = True
    q = deque([seed])
    while q:
        x, y = q.popleft()
        for dx, dy in N4:
            nx, ny = x + dx, y + dy
            if 0 <= nx < w and 0 <= ny <= limit and not m[ny, nx] and out[ny, nx] in (hair, skin):
                m[ny, nx] = True
                q.append((nx, ny))
    # skin far below the hair (a hand) is not the head: keep skin rows that
    # are within 8 px of the lowest hair row
    hy = np.nonzero((m & (out == hair)).any(1))[0]
    m[hy[-1] + 9:] = False
    yy, xx = np.nonzero(m)
    box = (xx.min(), yy.min(), xx.max(), yy.max())
    ring = np.zeros_like(m)
    for y in range(max(0, box[1] - 1), min(h, box[3] + 2)):
        for x in range(max(0, box[0] - 1), min(w, box[2] + 2)):
            if out[y, x] != INKID or m[y, x]:
                continue
            nb = [(x + dx, y + dy) for dx, dy in N8 if 0 <= x + dx < w and 0 <= y + dy < h]
            if any(m[ny, nx] for nx, ny in nb) and not any(out[ny, nx] >= 0 and not m[ny, nx] for nx, ny in nb):
                ring[y, x] = True
    return m | ring, box


def apply_headlock(img, out, cfg, model, mbox, hair, skin):
    """Replace this frame's head with the model head (Appendix B step 4 and
    5: copy the head from the model sheet so it never changes size)."""
    m, box = head_mask(out, cfg, hair, skin)
    if m is None:
        return img
    px = img.load()
    h, w = out.shape
    for y in range(h):
        for x in range(w):
            if m[y, x]:
                px[x, y] = (0, 0, 0, 0)
    # model head: align the face front (right) and the chin (bottom)
    # align the chin line, and the head centres horizontally, nudged 1 px
    # towards the face front so the profile keeps its lead
    ox = round((box[0] + box[2]) / 2 - (mbox[0] + mbox[2]) / 2 + 0.5)
    oy = box[3] - mbox[3]
    img.alpha_composite(model, (max(0, ox), max(0, oy)) if ox >= 0 and oy >= 0 else (0, 0)) if ox >= 0 and oy >= 0 else None
    if ox < 0 or oy < 0:
        tmp = Image.new("RGBA", img.size, (0, 0, 0, 0))
        tmp.paste(model, (ox, oy), model)
        img.alpha_composite(tmp)
    # re-outline and close pinholes
    px = img.load()
    snap = [[px[x, y] for x in range(w)] for y in range(h)]
    for y in range(h):
        for x in range(w):
            if snap[y][x][3] == 0:
                nb = [snap[y + dy][x + dx][3] if 0 <= x + dx < w and 0 <= y + dy < h else 0 for dx, dy in N4]
                if sum(1 for v in nb if v) >= 3:
                    px[x, y] = INK + (255,)
                continue
            if snap[y][x][:3] == INK:
                continue
            if any(not (0 <= x + dx < w and 0 <= y + dy < h) or snap[y + dy][x + dx][3] == 0 for dx, dy in N4):
                px[x, y] = INK + (255,)
    return img


def drop_islands(img, keep=4):
    """Remove 8-connected opaque islands smaller than keep px (stray marks),
    always keeping the largest."""
    a = np.array(img)
    op = a[..., 3] > 0
    h, w = op.shape
    lab = np.zeros((h, w), dtype=np.int32)
    comps = []
    for y in range(h):
        for x in range(w):
            if op[y, x] and not lab[y, x]:
                n = len(comps) + 1
                lab[y, x] = n
                q = deque([(x, y)]); pts = [(x, y)]
                while q:
                    cx, cy = q.popleft()
                    for dx, dy in N8:
                        nx, ny = cx + dx, cy + dy
                        if 0 <= nx < w and 0 <= ny < h and op[ny, nx] and not lab[ny, nx]:
                            lab[ny, nx] = n; q.append((nx, ny)); pts.append((nx, ny))
                comps.append(pts)
    if not comps:
        return img
    big = max(len(c) for c in comps)
    for c in comps:
        if len(c) < keep and len(c) < big:
            for x, y in c:
                a[y, x] = 0
    return Image.fromarray(a)


def extract_head(img, out, cfg, hair, skin):
    m, box = head_mask(out, cfg, hair, skin)
    a = np.array(img)
    a[~m] = 0
    head = Image.fromarray(a)
    bb = head.getbbox()
    return head.crop(bb), (box[0] - bb[0], box[1] - bb[1], box[2] - bb[0], box[3] - bb[1])


def order_figures(figs):
    """Row-major order: a figure joins the first row (seeded by the figure
    with the highest centre) whose span holds its vertical centre."""
    rows = []
    for f in sorted(figs, key=lambda f: (f["box"][1] + f["box"][3]) / 2):
        cy = (f["box"][1] + f["box"][3]) / 2
        for r in rows:
            if r["y0"] <= cy <= r["y1"]:
                # the row keeps its seed's span: a figure that swallowed a
                # detached effect (an orb below it) must not pull the next
                # row into this one
                r["f"].append(f)
                break
        else:
            rows.append({"y0": f["box"][1], "y1": f["box"][3], "f": [f]})
    rows.sort(key=lambda r: r["y0"])
    return [f for r in rows for f in sorted(r["f"], key=lambda f: f["box"][0])]


def pairs(s):
    out = {}
    for part in (s or "").split(","):
        if part:
            k, v = part.split(":")
            out[int(k)] = int(v)
    return out


def load_figures(path, cfg, min_area, expect, tol):
    src = Image.open(path).convert("RGBA")
    w, h = src.size
    mask = sprite_strip.key_mask(src, tol)
    figs, labels = sprite_strip.figures(mask, w, h, min_area)
    while expect and len(figs) < expect:
        sprite_strip.split_widest(figs, labels, w)
    figs = order_figures(figs)
    med = src.convert("RGB")
    if cfg.median > 1:
        med = med.filter(ImageFilter.MedianFilter(cfg.median))
    rgb_all = np.array(med)
    lab_ = np.array(labels).reshape(h, w)
    out = []
    for f in figs:
        x0, y0, x1, y1 = f["box"]
        own = np.isin(lab_[y0:y1 + 1, x0:x1 + 1], list(f["ids"]))
        alpha = (own & (np.frombuffer(bytes(mask), dtype=np.uint8).reshape(h, w)[y0:y1 + 1, x0:x1 + 1] > 0)).astype(np.uint8) * 255
        out.append((rgb_all[y0:y1 + 1, x0:x1 + 1], alpha, f["box"]))
    return out


def strip(a):
    cfg = Cfg(a.config)
    figs = load_figures(a.input, cfg, a.min_area, a.expect, a.tol)
    order = [int(i) for i in a.frames.split(",")] if a.frames else list(range(len(figs)))
    if a.height:
        ref = figs[a.ref]
        scale = a.height / (ref[2][3] - ref[2][1] + 1)
    else:
        scale = a.scale
    hw = [head_width(rgb, alpha, cfg, a.head_mat) for rgb, alpha, _ in figs]
    hw = [v for v in hw if v]
    if hw:
        print(f"head width (source px) median {np.median(hw):.1f}; at this scale {np.median(hw) * scale:.2f} game px", file=sys.stderr)
    if a.head_width and hw:
        scale = a.head_width / float(np.median(hw))
    if a.area_mat in cfg.names:
        ai = cfg.names.index(a.area_mat)
        ar = [int((classify(rgb, alpha, cfg)[0] == ai).sum()) for rgb, alpha, _ in figs]
        med = float(np.median(ar))
        print(f"{a.area_mat} area median {med:.0f} src px = {med * scale * scale:.1f} game px at scale {scale:.4f}", file=sys.stderr)
        if a.area:
            scale = (a.area / med) ** 0.5
            print(f"scale from {a.area_mat} area: {scale:.4f}", file=sys.stderr)
    print(f"{len(figs)} figures; scale {scale:.4f}", file=sys.stderr)
    maps = []
    for idx in order:
        rgb, alpha, box = figs[idx]
        if a.flip:
            rgb, alpha = rgb[:, ::-1], alpha[:, ::-1]
        nw = max(1, round(rgb.shape[1] * scale)); nh = max(1, round(rgb.shape[0] * scale))
        gm, gl = process_figure(rgb, alpha, nw, nh, cfg)
        maps.append((gm, gl))
    # lightness normalisation per material across the whole sheet
    norm = {}
    for m in range(len(cfg.mats)):
        vals = np.concatenate([gl[gm == m] for gm, gl in maps]) if maps else np.array([])
        vals = vals[vals > -1e8]
        norm[m] = float(np.median(vals)) if vals.size else 50.0
    cw, ch = a.cell or cfg.cell
    ax, ay = a.anchor or cfg.anchor
    lift, shift = pairs(a.lift), pairs(a.shift)
    skip_lock = {int(i) for i in (a.no_lock or "").split(",") if i}
    if a.headlock:
        model_head = Image.open(a.headlock).convert("RGBA")
        model_box = json.load(open(a.headlock + ".json"))
    sheet = Image.new("RGBA", (cw * len(order), ch), (0, 0, 0, 0))
    rep = []
    for slot, (gm, gl) in enumerate(maps):
        img, out = finish(gm.copy(), gl.copy(), cfg, norm)
        if a.islands:
            keep = np.array(drop_islands(img, a.islands))[..., 3] > 0
            out[~keep] = TRANSP
            img = Image.fromarray(np.where(keep[..., None], np.array(img), 0).astype(np.uint8))
        bb = img.getbbox()
        if not bb:
            continue
        torso_x = [x - bb[0] for y in range(out.shape[0]) for x in range(out.shape[1]) if out[y, x] in cfg.torso]
        img = img.crop(bb)
        out = out[bb[1]:bb[3], bb[0]:bb[2]]
        hair_i = cfg.names.index(a.head_mat) if a.head_mat in cfg.names else None
        skin_i = cfg.names.index("skin") if "skin" in cfg.names else None
        if a.save_head is not None and slot == a.save_head and hair_i is not None:
            head, hb = extract_head(img, out, cfg, hair_i, skin_i)
            head.save(a.save_head_to)
            json.dump(list(map(int, hb)), open(a.save_head_to + ".json", "w"))
        if a.headlock and hair_i is not None and slot not in skip_lock:
            img = apply_headlock(img, out, cfg, model_head, model_box, hair_i, skin_i)
            img = drop_islands(img, 5)
            bb2 = img.getbbox()
            img = img.crop(bb2)
            out = np.full((img.height, img.width), TRANSP, dtype=np.int32)
            al = np.array(img)[..., 3] > 0
            out[al] = 0
            # torso x for placement: keep the pre-lock torso estimate
            out_t = None
        if a.figs:
            img.save(f"{a.figs}_{slot}.png")
        if a.headlock and hair_i is not None and slot not in skip_lock:
            tx = [x - bb2[0] for x in torso_x]
        else:
            tx = [x for y in range(out.shape[0]) for x in range(out.shape[1]) if out[y, x] in cfg.torso]
        if not tx:
            tx = [x for y in range(out.shape[0]) for x in range(out.shape[1]) if out[y, x] != TRANSP]
        bx = sum(tx) / len(tx)
        px_ = round(ax - bx) + shift.get(slot, 0)
        py_ = ay + 1 - img.height - lift.get(slot, 0)
        cell = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
        cell.paste(img, (px_, py_), img)
        sheet.paste(cell, (slot * cw, 0))
        clip = px_ < 0 or py_ < 0 or px_ + img.width > cw
        rep.append(f"{img.width}x{img.height}{' CLIP' if clip else ''}")
    sheet.save(a.output)
    print(f"{a.output}: {len(maps)} frames {cw}x{ch}: " + ", ".join(rep))


def probe(a):
    im = Image.open(a.input).convert("RGBA")
    mask = sprite_strip.key_mask(im, 120)
    arr = np.array(im.convert("RGB").filter(ImageFilter.MedianFilter(5))).reshape(-1, 3).astype(float)
    m = np.frombuffer(bytes(mask), dtype=np.uint8).astype(bool)
    x = arr[m]
    k = a.k
    rng = np.random.default_rng(0)
    c = x[rng.choice(len(x), k, replace=False)]
    for _ in range(30):
        lbl = ((x[:, None, :] - c[None]) ** 2).sum(-1).argmin(1)
        c = np.array([x[lbl == i].mean(0) if (lbl == i).any() else c[i] for i in range(k)])
    cnt = np.bincount(lbl, minlength=k)
    for i in np.argsort(-cnt):
        print("%02X%02X%02X" % tuple(int(v) for v in c[i]), cnt[i])


def main():
    ap = argparse.ArgumentParser()
    sub = ap.add_subparsers(dest="mode", required=True)
    s = sub.add_parser("strip")
    s.add_argument("config"); s.add_argument("input"); s.add_argument("output")
    s.add_argument("--frames"); s.add_argument("--scale", type=float, default=0.15)
    s.add_argument("--height", type=int); s.add_argument("--ref", type=int, default=0)
    s.add_argument("--lift", default=""); s.add_argument("--shift", default="")
    s.add_argument("--figs"); s.add_argument("--expect", type=int, default=0)
    s.add_argument("--min-area", type=int, default=1500); s.add_argument("--tol", type=int, default=120)
    s.add_argument("--cell", type=int, nargs=2); s.add_argument("--anchor", type=int, nargs=2)
    s.add_argument("--flip", action="store_true")
    s.add_argument("--head-width", type=float, help="scale so the head blob is this many game px wide (median over the sheet)")
    s.add_argument("--head-mat", default="hair")
    s.add_argument("--islands", type=int, default=5, help="drop detached islands smaller than this (0 keeps all)")
    s.add_argument("--area-mat", default="", help="material whose median area sets the scale (rotation-proof body size)")
    s.add_argument("--area", type=float, help="target game-pixel area of --area-mat")
    s.add_argument("--save-head", type=int, help="save this frame's head as the model head")
    s.add_argument("--save-head-to", default="head.png")
    s.add_argument("--headlock", help="model head PNG (from --save-head) pasted over every frame's head")
    s.add_argument("--no-lock", default="", help="frames (0-based slots) that keep their own head (tilted heads)")
    p = sub.add_parser("probe"); p.add_argument("input"); p.add_argument("k", type=int, nargs="?", default=14)
    a = ap.parse_args()
    {"strip": strip, "probe": probe}[a.mode](a)


if __name__ == "__main__":
    main()
