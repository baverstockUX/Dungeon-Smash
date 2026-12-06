#!/usr/bin/env python3
"""Scene and portrait pipeline for AI-generated images (art bible 4.5, 6, 8.2, 8.6).

Round 2 rewrite of the scene path. Root causes it fixes from round 1:
- Mixels. Round 1 quantised at source size, then majority-voted down by a
  non-integer ratio (1024 -> 640), so every source art pixel landed as a 1, 2
  or 3 px block. Here the source is median-smoothed (kills JPEG speckle and
  the fake pixel grid), area-averaged to the target size, and only then
  quantised, so each output pixel is one decision on one grid.
- Clipped values. Round 1 clamped every bright pixel to the cap colour, which
  flattened lit stone into one band. Here each layer is tone-mapped: the
  brightest non-light pixel is scaled to the layer's value cap (bible 4.5:
  far and mid N4, near N5) and everything below keeps its relative contrast.
  Light sources (flames, lit windows) are detected on the source and are the
  only pixels allowed above the cap.
- Speckle. After quantising, a 3 x 3 majority filter and a minimum-cluster
  pass remove isolated pixels and clusters smaller than --min-cluster
  (bible 5.4 and 8.2: no single-pixel noise, clusters of 2 px or more).

Library use: from scenepix import process. CLI:
  scenepix.py IN OUT --width 640 --height 360 --layer far|mid|near|fg|full|portrait
              [--ramp M] [--key] [--allow HEX,HEX] [--crop x0,y0,x1,y1]
              [--min-cluster 3] [--gamma 1.0] [--report]
Helpers emit observations, never verdicts (CLAUDE.md).
"""
import argparse
import os
import sys
from collections import deque

import numpy as np
from PIL import Image, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pixelize as px  # noqa: E402

HEX = {
    "N1": "0E0A12", "N2": "1C1622", "N3": "2E2536", "N4": "463B4F", "N5": "6A5E6E",
    "N6": "988C94", "N7": "CBBFB8", "N8": "F4EDE1",
}
CAPS = {"far": "N4", "mid": "N4", "near": "N5"}
LIGHTS = "E07B23 FFB54D FFE8B0 E0602F F7A13B FFE27A A84A18".split()


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def luma(a):
    a = np.asarray(a, dtype=np.float64)
    return a[..., 0] * 0.299 + a[..., 1] * 0.587 + a[..., 2] * 0.114


def to_lab(a):
    a = np.asarray(a, dtype=np.float64) / 255.0
    a = np.where(a > 0.04045, ((a + 0.055) / 1.055) ** 2.4, a / 12.92)
    m = np.array([[0.4124, 0.3576, 0.1805], [0.2126, 0.7152, 0.0722], [0.0193, 0.1192, 0.9505]])
    xyz = a @ m.T / np.array([0.95047, 1.0, 1.08883])
    f = np.where(xyz > 0.008856, np.cbrt(xyz), 7.787 * xyz + 16 / 116)
    return np.stack([116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])], -1)


def quantise(arr, pal, chroma_w=1.0):
    """Nearest palette index per pixel in Lab (chroma weighted)."""
    lab = to_lab(arr)
    plab = to_lab(np.array(pal, dtype=np.float64))
    w = np.array([1.0, chroma_w, chroma_w])
    d = (((lab[..., None, :] - plab[None, None, :, :]) * w) ** 2).sum(-1)
    return d.argmin(-1)


def parse_materials(spec):
    """"base=HEX,HEX;wood=HEX,HEX@20-80/12" -> [(name, [rgb..], hmin, hmax, cmin)].
    The first entry is the default material; others match on Lab hue angle
    (degrees) and minimum chroma, first match wins."""
    out = []
    for part in spec.split(";"):
        name, rest = part.split("=")
        rule = None
        boxes = None
        if "#" in rest:
            rest, b = rest.split("#")
            boxes = [tuple(float(v) for v in bb.split(",")) for bb in b.split("+")]
        if "@" in rest:
            rest, r = rest.split("@")
            hr, c = r.split("/")
            h0, h1 = hr.split("-")
            rule = (float(h0), float(h1), float(c))
        cols = [rgb(h) for h in rest.split(",")]
        out.append((name, cols, rule, boxes))
    return out


def banded(arr_src, arr_tone, materials, smooth_mat=7, box_scale=1.0):
    """Material-banded quantiser: classify each pixel by hue and chroma on the
    smoothed source, then pick the colour of that material's ramp whose
    luminance is nearest the tone-mapped luminance. Gives clean value bands
    per material instead of the hue-hopping blotches of a plain Lab match."""
    lab = to_lab(arr_src)
    chroma = np.hypot(lab[..., 1], lab[..., 2])
    hue = (np.degrees(np.arctan2(lab[..., 2], lab[..., 1])) + 360) % 360
    mat = np.zeros(arr_src.shape[:2], np.int32)
    assigned = np.zeros(arr_src.shape[:2], bool)
    hh, ww = arr_src.shape[:2]
    for i, (_, _, rule, boxes) in enumerate(materials):
        if rule is None and boxes is None:
            continue
        if rule is None:
            m = np.ones((hh, ww), bool)
        else:
            h0, h1, c = rule
            hm = (hue >= h0) & (hue <= h1) if h0 <= h1 else ((hue >= h0) | (hue <= h1))
            m = hm & (chroma >= c)
        if boxes:
            inb = np.zeros((hh, ww), bool)
            for (x0, y0, x1, y1) in boxes:
                inb[int(y0 * box_scale):int(y1 * box_scale), int(x0 * box_scale):int(x1 * box_scale)] = True
            m &= inb
        m &= ~assigned
        mat[m] = i
        assigned |= m
    if smooth_mat > 1:
        # Regions, not speckle: a material wins a pixel only when it holds the
        # majority of the window around it (mortar specks stay stone).
        r = smooth_mat // 2
        votes = []
        for i in range(len(materials)):
            m = np.pad((mat == i).astype(np.float64), r, mode="edge")
            c = m.cumsum(0).cumsum(1)
            c = np.pad(c, ((1, 0), (1, 0)))
            k = 2 * r + 1
            votes.append(c[k:, k:] - c[:-k, k:] - c[k:, :-k] + c[:-k, :-k])
        mat = np.argmax(np.stack(votes), 0)
    L = luma(arr_tone)
    pal, offs = [], []
    for _, cols, _, _ in materials:
        offs.append(len(pal))
        pal += cols
    idx = np.zeros(arr_src.shape[:2], np.int64)
    for i, (_, cols, _, _) in enumerate(materials):
        ls = np.array([float(luma(np.array(c))) for c in cols])
        sel = mat == i
        d = np.abs(L[sel][:, None] - ls[None, :])
        idx[sel] = d.argmin(1) + offs[i]
    return idx, pal


def emissive_mask(src_rgb, windows=False):
    """Flames, candles and lit glass on the source image (HSV rules)."""
    a = src_rgb.astype(np.float64) / 255
    mx, mn = a.max(-1), a.min(-1)
    v = mx
    s = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    d = np.maximum(mx - mn, 1e-6)
    h = np.where(mx == r, ((g - b) / d) % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) * 60
    m = (v > 0.78) & (s > 0.45) & (h >= 10) & (h <= 60)
    m |= (v > 0.92) & (s > 0.2) & (h >= 28) & (h <= 62)
    if windows:
        m |= (h >= 185) & (h <= 250) & (s > 0.3) & (v > 0.35)
    return m


def majority(idx, alpha, passes=1, keep=None):
    """3 x 3 mode filter: a pixel takes the neighbourhood's majority colour when
    at least 5 of the 9 cells agree on another colour."""
    h, w = idx.shape
    n = int(idx.max()) + 1
    for _ in range(passes):
        pad = np.pad(idx, 1, mode="edge")
        counts = np.zeros((n, h, w), dtype=np.int16)
        for dy in range(3):
            for dx in range(3):
                win = pad[dy:dy + h, dx:dx + w]
                for k in np.unique(win):
                    counts[k] += (win == k)
        best = counts.argmax(0)
        bc = counts.max(0)
        change = (bc >= 5) & (best != idx) & alpha
        if keep is not None:
            change &= ~keep
        idx = np.where(change, best, idx)
    return idx


def min_cluster(idx, alpha, size, keep=None, passes=2):
    """Clusters (4-connected, same colour) smaller than size take the most
    common colour around them. Returns the cleaned index map and the count."""
    h, w = idx.shape
    total = 0
    for _ in range(passes):
        seen = np.zeros((h, w), dtype=bool)
        out = idx.copy()
        changed = 0
        for y in range(h):
            for x in range(w):
                if seen[y, x] or not alpha[y, x]:
                    continue
                c = idx[y, x]
                comp = [(y, x)]
                seen[y, x] = True
                q = deque(comp)
                border = {}
                while q:
                    cy, cx = q.popleft()
                    for ny, nx in ((cy + 1, cx), (cy - 1, cx), (cy, cx + 1), (cy, cx - 1)):
                        if 0 <= ny < h and 0 <= nx < w and alpha[ny, nx]:
                            if idx[ny, nx] == c:
                                if not seen[ny, nx]:
                                    seen[ny, nx] = True
                                    comp.append((ny, nx))
                                    q.append((ny, nx))
                            else:
                                k = idx[ny, nx]
                                border[k] = border.get(k, 0) + 1
                if len(comp) < size and border:
                    if keep is not None and any(keep[p] for p in comp):
                        continue
                    nc = max(border.items(), key=lambda kv: kv[1])[0]
                    for p in comp:
                        out[p] = nc
                    changed += len(comp)
        idx = out
        total += changed
        if not changed:
            break
    return idx, total


def alpha_clean(alpha, size=6):
    """Drop opaque islands and fill transparent holes smaller than size pixels."""
    for target in (True, False):
        h, w = alpha.shape
        seen = np.zeros_like(alpha)
        for y in range(h):
            for x in range(w):
                if seen[y, x] or alpha[y, x] != target:
                    continue
                comp = [(y, x)]
                seen[y, x] = True
                q = deque(comp)
                while q:
                    cy, cx = q.popleft()
                    for ny, nx in ((cy + 1, cx), (cy - 1, cx), (cy, cx + 1), (cy, cx - 1)):
                        if 0 <= ny < h and 0 <= nx < w and not seen[ny, nx] and alpha[ny, nx] == target:
                            seen[ny, nx] = True
                            comp.append((ny, nx))
                            q.append((ny, nx))
                if len(comp) < size:
                    for p in comp:
                        alpha[p] = not target
    return alpha


def ink_outline(alpha, idx, ink_i, open_bottom=True):
    """Bible 8.2: 1 px Ink N1 on every opaque pixel that touches transparency
    (the bottom edge of a cut-off bust stays open)."""
    h, w = alpha.shape
    pad = np.pad(alpha, 1, constant_values=False)
    if open_bottom:
        pad[-1, :] = True
    edge = alpha & ~(pad[:-2, 1:-1] & pad[2:, 1:-1] & pad[1:-1, :-2] & pad[1:-1, 2:])
    return np.where(edge, ink_i, idx)


def process(src, width, height, layer="full", ramp=None, key=False, allow=None,
            crop=None, min_size=3, gamma=1.0, median=5, windows=False, cap=None,
            chroma_w=1.0, majority_passes=1, outline=False, lift=1.0, black=0.0, materials=None, grow=1, lights_on=True):
    """Returns (RGBA image, info dict)."""
    im = Image.open(src).convert("RGB") if isinstance(src, str) else src.convert("RGB")
    if crop:
        im = im.crop(crop)
    tr = width / height
    sr = im.width / im.height
    if abs(sr - tr) > 0.01 and not crop:
        if sr > tr:
            nw = round(im.height * tr); x0 = (im.width - nw) // 2
            im = im.crop((x0, 0, x0 + nw, im.height))
        else:
            nh = round(im.width / tr); y0 = (im.height - nh) // 2
            im = im.crop((0, y0, im.width, y0 + nh))
    raw = np.asarray(im)
    ri = raw.astype(np.int32)
    keymask = (((ri[..., 0] + ri[..., 2]) / 2 - ri[..., 1] > 90) & (np.abs(ri[..., 0] - ri[..., 2]) < 80)) if key else np.zeros(raw.shape[:2], bool)
    if key and grow:
        # JPEG blends of magenta with the subject sit 1-2 px outside the
        # detected key; grow the key so they never quantise to Wine or Blood.
        k = keymask.copy()
        for _ in range(grow):
            k = k | np.roll(k, 1, 0) | np.roll(k, -1, 0) | np.roll(k, 1, 1) | np.roll(k, -1, 1)
        keymask = k
    emis_src = (emissive_mask(raw, windows) if lights_on else np.zeros(raw.shape[:2], bool)) & ~keymask
    # Smooth before quantising: the median kills JPEG speckle and the fake grid.
    sm = im.filter(ImageFilter.MedianFilter(median)) if median > 1 else im
    sm_a = np.asarray(sm).astype(np.float64)
    # Fill key pixels with their non-key neighbours' colour so edges do not go pink.
    if key:
        sm_a[keymask] = np.nan
        filled = np.where(np.isnan(sm_a), 0, sm_a)
        weight = (~np.isnan(sm_a[..., 0])).astype(np.float64)
        img_w = Image.fromarray((weight * 255).astype(np.uint8)).resize((width, height), Image.BOX)
        tot = np.stack([np.asarray(Image.fromarray(filled[..., c].astype(np.float32), mode="F").resize((width, height), Image.BOX)) for c in range(3)], -1)
        wt = np.asarray(img_w).astype(np.float64) / 255
        small = tot / np.maximum(wt[..., None], 1e-6)
        alpha = wt >= 0.5
    else:
        small = np.stack([np.asarray(Image.fromarray(sm_a[..., c].astype(np.float32), mode="F").resize((width, height), Image.BOX)) for c in range(3)], -1)
        alpha = np.ones((height, width), bool)
    ef = np.asarray(Image.fromarray((emis_src * 255).astype(np.uint8)).resize((width, height), Image.BOX)).astype(np.float64) / 255
    emis = (ef >= 0.4) & alpha
    pal_all = px.palette(ramp)
    if allow:
        allowed = [rgb(h) for h in allow]
        pal_all = [c for c in pal_all if c in allowed]
    capname = cap or CAPS.get(layer)
    capl = float(luma(np.array(rgb(HEX[capname])))) if capname else 999.0
    lights = [c for c in px.palette(ramp) if "%02X%02X%02X" % c in LIGHTS]
    if layer in ("far", "mid", "near") or capname:
        # Tone-map non-light pixels so the 99.5th percentile sits at the cap.
        L = luma(small)
        base = L[alpha & ~emis]
        ref = np.percentile(base, 99.5) if base.size else 1.0
        bp = np.percentile(base, black) if (black and base.size) else 0.0
        floor = min(float(luma(np.array(c))) for c in pal_all) if black else 0.0
        t = np.clip((L - bp) / max(ref - bp, 1.0), 0, 1.2) ** gamma
        target = floor + (capl * 1.02 - floor) * t
        k = np.where(L > 0.5, target / np.maximum(L, 0.5), 1.0)
        dark = np.where((~emis)[..., None], small * k[..., None], small)
        if materials:
            mats = parse_materials(materials) if isinstance(materials, str) else materials
            idx_low, pal_low = banded(small, dark * lift, mats, box_scale=width / im.width)
        else:
            pal_low = [c for c in pal_all if float(luma(np.array(c))) <= capl + 0.5]
            idx_low = quantise(dark * lift, pal_low, chroma_w)
        pal = pal_low + lights
        if emis.any():
            idx_hi = quantise(small, lights, 1.0) + len(pal_low)
            idx = np.where(emis, idx_hi, idx_low)
        else:
            idx = idx_low
    elif layer == "fg":
        pal = [rgb(HEX["N1"]), rgb(HEX["N2"])] + lights
        L = luma(small)
        idx = np.where(L < np.percentile(L[alpha], 55) if alpha.any() else 0, 0, 1)
        if emis.any():
            idx = np.where(emis, quantise(small, lights) + 2, idx)
    elif materials:
        mats = parse_materials(materials) if isinstance(materials, str) else materials
        idx, pal = banded(small, small * lift, mats, box_scale=width / im.width)
        if emis.any():
            idx = np.where(emis, quantise(small, lights) + len(pal), idx)
            pal = pal + lights
    else:
        pal = pal_all
        idx = quantise(small * lift, pal, chroma_w)
    if key:
        alpha = alpha_clean(alpha, max(6, min_size * 2))
    keep = emis.copy()
    idx = majority(idx, alpha, majority_passes, keep)
    idx, removed = min_cluster(idx, alpha, min_size, keep)
    if outline:
        ink = pal.index(rgb(HEX["N1"])) if rgb(HEX["N1"]) in pal else None
        if ink is None:
            pal = pal + [rgb(HEX["N1"])]
            ink = len(pal) - 1
        idx = ink_outline(alpha, idx, ink)
    pa = np.array(pal, dtype=np.uint8)
    out = np.zeros((height, width, 4), np.uint8)
    out[..., :3] = pa[idx]
    out[..., 3] = np.where(alpha, 255, 0)
    out[~alpha, :3] = 0
    info = {"cap": capname, "cap_luma": capl, "removed_small": removed,
            "light_pixels": int((emis & alpha).sum())}
    return Image.fromarray(out, "RGBA"), info


def report(path, ramp=None, cap=None, lights_ok=True):
    """Observations for one file: palette, alpha, value cap, isolated pixels."""
    img = Image.open(path).convert("RGBA")
    a = np.asarray(img)
    op = a[..., 3] == 255
    pal = {tuple(c) for c in px.palette(ramp)}
    cols = a[..., :3][op]
    off = sum(1 for c in map(tuple, cols) if c not in pal)
    semi = int(((a[..., 3] > 0) & (a[..., 3] < 255)).sum())
    lines = [f"{path}: {img.width}x{img.height}, opaque {op.sum()} px, off-palette {off}, semi-alpha {semi}"]
    if cap:
        capl = float(luma(np.array(rgb(HEX[cap]))))
        L = luma(a[..., :3].astype(np.float64))
        lightset = {rgb(h) for h in LIGHTS}
        above = op & (L > capl + 0.5)
        is_light = np.array([[tuple(c) in lightset for c in row] for row in a[..., :3]])
        lines.append(f"  value cap {cap} (luma {capl:.1f}): pixels above cap {int(above.sum())}, "
                     f"of which light-source colours {int((above & is_light).sum())}, other {int((above & ~is_light).sum())}")
    # isolated: opaque pixel with no 4-neighbour of the same colour
    rgbv = a[..., 0].astype(np.int64) << 16 | a[..., 1].astype(np.int64) << 8 | a[..., 2]
    rgbv = np.where(op, rgbv, -1)
    pad = np.pad(rgbv, 1, constant_values=-2)
    same = ((pad[:-2, 1:-1] == rgbv) | (pad[2:, 1:-1] == rgbv) | (pad[1:-1, :-2] == rgbv) | (pad[1:-1, 2:] == rgbv))
    iso = int((op & ~same).sum())
    ncol = len({tuple(c) for c in map(tuple, cols)})
    lines.append(f"  colours used {ncol}; isolated single pixels {iso} ({100 * iso / max(1, op.sum()):.2f}%)")
    return "\n".join(lines)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("input"); ap.add_argument("output")
    ap.add_argument("--width", type=int, default=640); ap.add_argument("--height", type=int, default=360)
    ap.add_argument("--layer", default="full", choices=["far", "mid", "near", "fg", "full", "portrait"])
    ap.add_argument("--ramp", choices=list(px.RAMPS))
    ap.add_argument("--key", action="store_true")
    ap.add_argument("--allow", help="comma-separated hex: restrict the palette")
    ap.add_argument("--crop", help="x0,y0,x1,y1 on the source")
    ap.add_argument("--min-cluster", type=int, default=3)
    ap.add_argument("--gamma", type=float, default=1.0)
    ap.add_argument("--median", type=int, default=5)
    ap.add_argument("--windows", action="store_true")
    ap.add_argument("--outline", action="store_true")
    ap.add_argument("--report", action="store_true")
    ap.add_argument("--materials", help="material ramps, see parse_materials")
    ap.add_argument("--black", type=float, default=0.0, help="percentile of the layer that maps to its darkest colour (levels black point)")
    a = ap.parse_args()
    crop = tuple(int(v) for v in a.crop.split(",")) if a.crop else None
    img, info = process(a.input, a.width, a.height, a.layer, a.ramp, a.key,
                        a.allow.split(",") if a.allow else None, crop, a.min_cluster,
                        a.gamma, a.median, a.windows, outline=a.outline, black=a.black, materials=a.materials)
    img.save(a.output)
    print(f"wrote {a.output} {info}")
    if a.report:
        print(report(a.output, a.ramp, info["cap"]))


if __name__ == "__main__":
    main()
