#!/usr/bin/env python3
"""volshade.py: re-shade finished palette sprites as top-lit volumes and add
the art bible rim light (sections 4.6 and 8.2).

Works on strips that are already on the palette (the output of matpix.py or
a hand-made strip). Per frame:

1. Parse: every colour is mapped to the materials that may own it (config
   "materials": {name: {"colours": [...], "ramp": [...]}}). A colour owned by
   several materials goes to the nearest pixel whose colour is unique.
   Colours in no material are kept untouched (smears, glints, flashes), and
   so is any non-Ink pixel that touches transparency (an un-outlined effect).
   The old rim colour ("old_rim") on the edge is handed back to the material
   underneath it.
2. Fill: the outer Ink outline is replaced by the nearest material, giving a
   solid material map with the same silhouette ("fill"). Hooks may now
   change the map (scale a part, smooth the edges, move pixels).
3. Outline: every material pixel touching transparency (4-neighbour) is Ink
   N1 again, so the outline is always exactly 1 px.
4. Shade: each "volume" material gets a height field (square root of the
   distance to its own edge, plus a share of the figure's), smoothed; its
   normal is lit by a key light from above, slightly towards the camera.
   The light is quantised to the ramp: shadow, mid, light, and a highlight
   (4th ramp entry) on the brightest clusters. Clusters under 2 px merge
   into their neighbours. A figure-wide vertical term darkens legs and feet.
5. Selective lines: optional ["a", "b"] pairs draw the darkest tone of "a"
   on the pixels of "a" that touch "b" (art bible 8.2).
6. Rim: a 1 px line (bosses 2 px) inside the outline on edges that face up
   or sideways in the upper part of the figure, in the rim colour; lone rim
   pixels are dropped.

CLI: volshade.py shade CONFIG IN OUT --frames N
The library API (load/parse/fill/outline/shade/rim/render) is used by the
round 3 build (assets/art/_wip/a1_r3/build_r3.py) for per-entity hooks.
Observations only: it reports pixel counts, it does not judge.
"""
import argparse
import json
import sys
from collections import deque

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

T = -1     # transparent
INK = 0    # Ink N1
KEEP = -2  # untouched pixel (effect, flash, glint)
N4 = ((1, 0), (-1, 0), (0, 1), (0, -1))
N8 = N4 + ((1, 1), (1, -1), (-1, 1), (-1, -1))
INK_RGB = (0x0E, 0x0A, 0x12)


def hx(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


class Cfg:
    def __init__(self, raw):
        self.raw = raw
        self.names = list(raw["materials"].keys())
        self.mats = [raw["materials"][n] for n in self.names]
        self.ramps = [[hx(c) for c in m["ramp"]] for m in self.mats]
        self.owner = {}  # rgb -> [material index (1-based)]
        for i, m in enumerate(self.mats):
            for c in m.get("colours", m["ramp"]):
                self.owner.setdefault(hx(c), []).append(i + 1)
        self.old_rim = [hx(c) for c in raw.get("old_rim", [])]
        self.rim = hx(raw["rim"]) if raw.get("rim") else None
        self.rim_width = raw.get("rim_width", 1)
        self.rim_mats = {self.names.index(n) + 1 for n in raw.get("rim_mats", self.names)}
        self.rim_depth = raw.get("rim_depth", 0.6)
        self.rim_side = raw.get("rim_side", 0.35)
        self.emissive = {i + 1 for i, m in enumerate(self.mats) if m.get("emissive")}
        self.flat = {i + 1 for i, m in enumerate(self.mats) if not m.get("volume", True)}
        self.light = raw.get("light", {})
        # per material: colours that mark a selective interior line
        self.lines = {i + 1: {hx(c) for c in m.get("line_colours", [])} for i, m in enumerate(self.mats)}
        for i, m in enumerate(self.mats):
            for c in m.get("line_colours", []):
                self.owner.setdefault(hx(c), []).append(i + 1)

    def idx(self, name):
        return self.names.index(name) + 1


def load(path, n):
    im = Image.open(path).convert("RGBA")
    a = np.array(im)
    cw = a.shape[1] // n
    return [a[:, i * cw:(i + 1) * cw].copy() for i in range(n)]


def save(frames, path):
    Image.fromarray(np.concatenate(frames, axis=1)).save(path)


def is_flash(fr):
    """A Candle flash frame (art bible 4.3) passes through untouched."""
    op = fr[..., 3] > 0
    c = (fr[..., 0] == 0xF4) & (fr[..., 1] == 0xED) & (fr[..., 2] == 0xE1) & op
    ink = (fr[..., 0] == 0x0E) & (fr[..., 1] == 0x0A) & (fr[..., 2] == 0x12) & op
    body = op.sum() - ink.sum()
    return body > 0 and c.sum() > 0.6 * body


def _nearest(lab, todo, allowed=None):
    """BFS from labelled pixels (>0) into the pixels marked in todo; a pixel
    takes the label that reaches it first (restricted to allowed[y][x] when
    given)."""
    h, w = lab.shape
    out = lab.copy()
    q = deque((x, y) for y in range(h) for x in range(w) if out[y, x] > 0)
    while q:
        x, y = q.popleft()
        v = out[y, x]
        for dx, dy in N8:
            nx, ny = x + dx, y + dy
            if 0 <= nx < w and 0 <= ny < h and todo[ny, nx] and out[ny, nx] <= 0:
                if allowed is not None and allowed.get((nx, ny)) and v not in allowed[(nx, ny)]:
                    continue
                out[ny, nx] = v
                q.append((nx, ny))
    return out


def parse(fr, cfg):
    """RGBA frame -> (label map, keep colours). Labels: -1 transparent, 0 Ink,
    -2 keep, 1.. materials."""
    h, w = fr.shape[:2]
    lab = np.full((h, w), T, dtype=np.int32)
    keep = {}
    amb = np.zeros((h, w), dtype=bool)
    allowed = {}
    op = fr[..., 3] > 0
    for y in range(h):
        for x in range(w):
            if not op[y, x]:
                continue
            c = tuple(int(v) for v in fr[y, x, :3])
            if c == INK_RGB:
                lab[y, x] = INK
                continue
            edge = any(not (0 <= x + dx < w and 0 <= y + dy < h) or not op[y + dy, x + dx] for dx, dy in N4)
            if edge and (cfg.raw.get("edge_keep", True) or c not in cfg.owner):
                lab[y, x] = KEEP
                keep[(x, y)] = c
                continue
            own = cfg.owner.get(c)
            if c in cfg.old_rim:
                nb_ink = any(0 <= x + dx < w and 0 <= y + dy < h and tuple(fr[y + dy, x + dx, :3]) == INK_RGB
                             for dx, dy in N4)
                if nb_ink or not own:
                    amb[y, x] = True
                    lab[y, x] = 0
                    continue
            if not own:
                lab[y, x] = KEEP
                keep[(x, y)] = c
            elif len(own) == 1:
                lab[y, x] = own[0]
            else:
                amb[y, x] = True
                lab[y, x] = 0
                allowed[(x, y)] = set(own)
    if amb.any():
        res = _nearest(np.where(amb, 0, np.where(lab > 0, lab, 0)), amb, allowed)
        lab = np.where(amb, np.where(res > 0, res, INK), lab)
    # original ramp position of every pixel (for "preserve" materials)
    oi = np.full((h, w), -1, dtype=np.int32)
    for y in range(h):
        for x in range(w):
            v = lab[y, x]
            if v > 0:
                c = tuple(int(k) for k in fr[y, x, :3])
                r = cfg.ramps[v - 1]
                cols = [hx(k) for k in cfg.mats[v - 1].get("colours", [])]
                if c in cfg.lines.get(v, ()):
                    oi[y, x] = -2  # a selective line drawn by the source
                elif c in r:
                    oi[y, x] = r.index(c)
                elif c in cols:
                    oi[y, x] = min(cols.index(c), len(r) - 1)
    cfg.orig_idx = oi
    return lab, keep


def outer_ink(lab):
    """Ink pixels on the silhouette (an 8-neighbour is transparent)."""
    h, w = lab.shape
    tr = np.pad(lab == T, 1, constant_values=True)
    near = np.zeros((h, w), dtype=bool)
    for dx, dy in N8:
        near |= tr[1 + dy:1 + dy + h, 1 + dx:1 + dx + w]
    return (lab == INK) & near


def fill(lab):
    """Replace the outer Ink outline with the nearest material."""
    oi = outer_ink(lab)
    res = _nearest(np.where(lab > 0, lab, 0), oi)
    out = lab.copy()
    out[oi] = np.where(res[oi] > 0, res[oi], INK)
    return out


def prune_ink(lab, passes=3):
    """Ink pixels that stick out into the background (5 or more transparent
    8-neighbours: spikes, leftover strokes) are removed."""
    h, w = lab.shape
    for _ in range(passes):
        tr = np.pad(lab == T, 1, constant_values=True)
        cnt = np.zeros((h, w), dtype=int)
        for dx, dy in N8:
            cnt += tr[1 + dy:1 + dy + h, 1 + dx:1 + dx + w]
        m = (lab == INK) & (cnt >= 5)
        if not m.any():
            break
        lab = lab.copy()
        lab[m] = T
    return lab


def outline(lab, protect=()):
    """Every material pixel touching transparency (4-neighbour) becomes Ink."""
    lab = prune_ink(lab)
    h, w = lab.shape
    tr = np.pad(lab == T, 1, constant_values=True)
    near = np.zeros((h, w), dtype=bool)
    for dx, dy in N4:
        near |= tr[1 + dy:1 + dy + h, 1 + dx:1 + dx + w]
    out = lab.copy()
    m = (lab > 0) & near
    for p in protect:
        m &= lab != p
    out[m] = INK
    return out


def mode_smooth(lab, passes=1, mats=None):
    """Majority filter on the material map (smooths jagged region edges and
    removes specks); silhouette and Ink untouched."""
    h, w = lab.shape
    for _ in range(passes):
        out = lab.copy()
        for y in range(1, h - 1):
            for x in range(1, w - 1):
                v = lab[y, x]
                if v <= 0 or (mats and v not in mats):
                    continue
                cnt = {}
                for dx, dy in N8:
                    n = lab[y + dy, x + dx]
                    if n > 0 and (not mats or n in mats):
                        cnt[n] = cnt.get(n, 0) + 1
                if cnt:
                    k, c = max(cnt.items(), key=lambda kv: kv[1])
                    if k != v and c >= 5:
                        out[y, x] = k
        lab = out
    return lab


def drop_small(lab, mat, min_size, into=None):
    """Material regions of mat smaller than min_size px join their most
    common neighbour (or `into`)."""
    comp, n = ndi.label(lab == mat)
    out = lab.copy()
    for k in range(1, n + 1):
        m = comp == k
        if m.sum() >= min_size:
            continue
        if into:
            out[m] = into
            continue
        ring = ndi.binary_dilation(m, np.ones((3, 3))) & ~m
        vals = lab[ring]
        vals = vals[(vals > 0) & (vals != mat)]
        if len(vals):
            out[m] = np.bincount(vals).argmax()
    return out


# ------------------------------------------------------------------ shading

def _height(mask, cap):
    d = ndi.distance_transform_edt(mask)
    return np.sqrt(np.minimum(d, cap))


def light_field(lab, cfg):
    """Lambert term of a top key light on each material's own volume."""
    L = cfg.light
    lz = L.get("z", 0.55)
    ld = np.array([0.0, -1.0, lz])
    ld /= np.linalg.norm(ld)
    solid = lab > 0
    hf = _height(solid | (lab == INK), L.get("fig_cap", 12))
    I = np.zeros(lab.shape)
    for m in range(1, len(cfg.mats) + 1):
        mask = lab == m
        if not mask.any():
            continue
        mc = cfg.mats[m - 1]
        hm = _height(mask, mc.get("cap", L.get("cap", 6))) + L.get("fig_k", 0.35) * hf
        hm = ndi.gaussian_filter(hm, L.get("sigma", 1.0))
        gy, gx = np.gradient(hm)
        k = mc.get("bump", L.get("bump", 1.0))
        nx, ny, nz = -gx * k, -gy * k, np.ones_like(hm)
        nn = np.sqrt(nx * nx + ny * ny + nz * nz)
        I[mask] = ((nx * ld[0] + ny * ld[1] + nz * ld[2]) / nn)[mask]
    return I


def column_term(lab, cfg, sigma):
    """0.5 at the top of each vertical run of a material, -0.5 at its
    bottom (top-lit cylinder read), smoothed across x so neighbouring
    columns agree and no stair bands follow the outline."""
    h, w = lab.shape
    f = np.zeros((h, w))
    wt = np.zeros((h, w))
    grp = lab.copy()
    for g in cfg.raw.get("groups", []):  # materials lit as one volume (barrel + hoops)
        ids = [cfg.idx(n) for n in g]
        grp[np.isin(lab, ids)] = ids[0]
    for x in range(w):
        y = 0
        col = grp[:, x]
        while y < h:
            v = col[y]
            if v <= 0:
                y += 1
                continue
            y0 = y
            while y < h and col[y] == v:
                y += 1
            n = y - y0
            if n == 1:
                f[y0, x] = 0.0
            else:
                f[y0:y, x] = 0.5 - np.arange(n) / (n - 1)
            wt[y0:y, x] = 1
    # smooth only inside each material
    out = np.zeros((h, w))
    for m in range(1, len(cfg.mats) + 1):
        mask = (lab == m).astype(float)
        if not mask.any():
            continue
        num = ndi.gaussian_filter(f * mask, (sigma * 0.35, sigma))
        den = ndi.gaussian_filter(mask, (sigma * 0.35, sigma))
        out[lab == m] = (num / np.maximum(den, 1e-6))[lab == m]
    return out


def shade(lab, cfg, orig_tone=None, fig_box=None):
    """Tone index per pixel (0 shadow, 1 mid, 2 light, 3 highlight)."""
    h, w = lab.shape
    I = light_field(lab, cfg)
    L = cfg.light
    flat = np.array([0, -1, L.get("z", 0.55)])
    base = flat[2] / np.linalg.norm(flat)
    ys = np.where((lab >= 0).any(axis=1))[0]
    top, bot = (ys[0], ys[-1]) if len(ys) else (0, h - 1)
    if fig_box:
        top, bot = fig_box
    rel = (np.arange(h) - top) / max(1, bot - top)
    vert = L.get("vert", 0.12) * (0.45 - rel)[:, None]
    S = (I - base) * L.get("normal_k", 1.0) + vert
    if L.get("col_k"):
        S = S + L["col_k"] * column_term(lab, cfg, L.get("col_sigma", 2.0))
    if orig_tone is not None:
        S = S + L.get("detail", 0.0) * orig_tone
    tone = np.zeros((h, w), dtype=np.int32)
    for m in range(1, len(cfg.mats) + 1):
        mask = lab == m
        if not mask.any():
            continue
        mc = cfg.mats[m - 1]
        n = len(cfg.ramps[m - 1])
        if mc.get("preserve") or m in cfg.emissive:
            oi = getattr(cfg, "orig_idx", None)
            if oi is not None:
                tone[mask] = np.where(oi[mask] >= 0, oi[mask], min(1, n - 1))
            continue
        if n == 1:
            continue
        lo, hi, hl = mc.get("th", L.get("th", [-0.06, 0.07, 0.2]))
        t = np.where(S < lo, 0, np.where(S > hi, 2, 1))
        if n >= 4 and mc.get("highlight", True):
            t = np.where(S > hl, 3, t)
        t = np.minimum(t, n - 1)
        if n == 2:
            t = np.minimum(t, 1)
        tone[mask] = t[mask]
    tone = clean_tones(lab, tone, cfg)
    oi = getattr(cfg, "orig_idx", None)
    if oi is not None and oi.shape == lab.shape and cfg.raw.get("keep_lines", True):
        tone[(oi == -2) & (lab > 0)] = 0
    return tone


def clean_tones(lab, tone, cfg, min_size=2, passes=3):
    """Tone clusters under min_size px take their most common same-material
    neighbour tone (art bible 5.4: minimum cluster 2 px)."""
    h, w = lab.shape
    for _ in range(passes):
        changed = False
        comb = np.where(lab > 0, lab * 8 + tone, -1)
        for v in np.unique(comb[comb >= 0]):
            m = v // 8
            if m in cfg.emissive or cfg.mats[m - 1].get("preserve"):
                continue
            comp, n = ndi.label(comb == v)
            sizes = ndi.sum(np.ones_like(comp), comp, range(1, n + 1))
            for k, s in enumerate(sizes, 1):
                if s >= min_size:
                    continue
                ys, xs = np.where(comp == k)
                cnt = {}
                for y, x in zip(ys, xs):
                    for dx, dy in N8:
                        nx, ny = x + dx, y + dy
                        if 0 <= nx < w and 0 <= ny < h and lab[ny, nx] == m and comb[ny, nx] != v:
                            cnt[tone[ny, nx]] = cnt.get(tone[ny, nx], 0) + 1
                if cnt:
                    tone[ys, xs] = max(cnt.items(), key=lambda kv: kv[1])[0]
                    changed = True
        if not changed:
            break
    return tone


def selective_lines(lab, tone, cfg, pairs):
    """Darkest tone of material a where it touches material b (8.2)."""
    h, w = lab.shape
    for a, b in pairs:
        ia, ib = cfg.idx(a), cfg.idx(b)
        mb = np.pad(lab == ib, 1)
        near = np.zeros((h, w), dtype=bool)
        for dx, dy in N4:
            near |= mb[1 + dy:1 + dy + h, 1 + dx:1 + dx + w]
        tone[(lab == ia) & near] = 0
    return tone


def render(lab, tone, cfg, keep):
    h, w = lab.shape
    out = np.zeros((h, w, 4), dtype=np.uint8)
    for y in range(h):
        for x in range(w):
            v = lab[y, x]
            if v == T:
                continue
            if v == INK:
                out[y, x] = INK_RGB + (255,)
            elif v == KEEP:
                out[y, x] = keep[(x, y)] + (255,)
            else:
                r = cfg.ramps[v - 1]
                out[y, x] = r[min(tone[y, x], len(r) - 1)] + (255,)
    return out


def rim(img, lab, cfg, colour=None, width=None, depth=None, mats=None, side=None, fig_box=None):
    """1 px (or width px) rim inside the outline on up- and side-facing edges
    of the upper part of the figure (art bible 4.6 rule 3)."""
    colour = colour or cfg.rim
    if not colour:
        return img
    width = width or cfg.rim_width
    depth = cfg.rim_depth if depth is None else depth
    mats = mats or cfg.rim_mats
    side = cfg.rim_side if side is None else side
    h, w = lab.shape
    solid = lab != T
    ys = np.where(solid.any(axis=1))[0]
    if not len(ys):
        return img
    top, bot = fig_box or (ys[0], ys[-1])
    limit = top + (bot - top) * depth
    sm = ndi.gaussian_filter(solid.astype(float), 1.6)
    gy, gx = np.gradient(sm)
    oi = outer_ink(lab) | ((lab == INK) & False)
    mark = np.zeros((h, w), dtype=bool)
    for y in range(h):
        if y > limit:
            break
        for x in range(w):
            v = lab[y, x]
            if v <= 0 or v not in mats or v in cfg.emissive:
                continue
            up = y > 0 and oi[y - 1, x]
            sd = (x > 0 and oi[y, x - 1]) or (x + 1 < w and oi[y, x + 1])
            nrm = np.hypot(gx[y, x], gy[y, x]) + 1e-6
            ny = gy[y, x] / nrm  # >0: the edge faces up (the mask grows downwards)
            if up or (sd and ny > -side):
                mark[y, x] = True
    # drop lone rim pixels (no rim pixel among the 8 neighbours)
    lone = mark & (ndi.convolve(mark.astype(int), np.ones((3, 3)), mode="constant") <= 1)
    mark &= ~lone
    out = img.copy()
    out[mark] = colour + (255,)
    if width > 1:
        for y, x in zip(*np.where(mark)):
            up = y > 0 and oi[y - 1, x]
            for k in range(1, width):
                if up and y + k < h and lab[y + k, x] > 0 and lab[y + k, x] not in cfg.emissive:
                    out[y + k, x] = colour + (255,)
    return out


def orig_tones(fr, lab, cfg):
    """Each material pixel's original ramp position, -1..1 (for "detail")."""
    h, w = lab.shape
    t = np.zeros((h, w))
    for y in range(h):
        for x in range(w):
            v = lab[y, x]
            if v > 0:
                r = cfg.ramps[v - 1]
                c = tuple(int(k) for k in fr[y, x, :3])
                if c in r and len(r) > 1:
                    t[y, x] = 2 * r.index(c) / (len(r) - 1) - 1
    return ndi.uniform_filter(t, 3)


def process(fr, cfg, hook=None, pairs=(), fig_box=None):
    """One frame through the whole pass; hook(lab) may edit the filled map."""
    if is_flash(fr):
        return fr
    lab, keep = parse(fr, cfg)
    ot = orig_tones(fr, lab, cfg) if cfg.light.get("detail") else None
    lab = fill(lab)
    if hook:
        lab = hook(lab)
    lab = outline(lab, protect=tuple(cfg.emissive))
    tone = shade(lab, cfg, ot, fig_box)
    if pairs:
        tone = selective_lines(lab, tone, cfg, pairs)
    img = render(lab, tone, cfg, keep)
    return rim(img, lab, cfg, fig_box=fig_box)


def main():
    ap = argparse.ArgumentParser()
    sub = ap.add_subparsers(dest="cmd", required=True)
    s = sub.add_parser("shade")
    s.add_argument("config"); s.add_argument("input"); s.add_argument("output")
    s.add_argument("--frames", type=int, required=True)
    a = ap.parse_args()
    cfg = Cfg(json.load(open(a.config)))
    frames = [process(f, cfg) for f in load(a.input, a.frames)]
    save(frames, a.output)
    print(f"{a.output}: {len(frames)} frames shaded", file=sys.stderr)


if __name__ == "__main__":
    main()
