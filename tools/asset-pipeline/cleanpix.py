#!/usr/bin/env python3
"""Cleanup stage: turns a palette-quantised, painterly image into clean pixel clusters.

Round 3 (critic-environments-round2.md, criterion 5): quantising an AI painting
leaves a posterised painting, not pixel art. This stage runs after scenepix or
pixelize and works region by region:

1. Material map. Every opaque pixel belongs to the ramp its colour comes from
   (N, W, F, C, L, A or an accent ramp). The map is mode-filtered and material
   regions smaller than --min-region merge into their neighbour, so stone,
   wood and cloth become coherent shapes with straight-ish boundaries.
2. Posterise per region. Inside each connected material region the luminance
   (3 x 3 mean, so one stray pixel does not decide) is split by quantiles into
   --tones bands (3 or 4), and each band takes one step of the region's own
   ramp, the steps spread between the region's darkest and lightest used step.
   Result: 3 tones plus highlight per material, no hue-hopping blotches.
3. Clusters. A mode filter on the colour index, then every cluster smaller than
   --min-cluster merges into the neighbour it touches most.
4. Straighten. One-pixel spurs and notches (a pixel sharing its colour with at
   most one 4-neighbour) take the majority colour of their 4-neighbours;
   repeated so stair-step edges settle into consistent runs.

Pixels in a protect mask (light sources, hand-drawn details) are never changed.
Transparency is a label of its own, so silhouettes are cleaned too; alpha stays
binary. Observations only: the script reports counts, never a verdict.

Library: from cleanpix import clean, rim_and_outline. CLI:
  cleanpix.py IN OUT [--tones 4] [--min-cluster 4] [--min-region 24]
              [--ramp M] [--passes 2] [--protect-lights]
"""
import argparse
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pixelize as px  # noqa: E402

GROUPS = {
    "N": "0E0A12 1C1622 2E2536 463B4F 6A5E6E 988C94 CBBFB8 F4EDE1",
    "W": "3A1F1A 5C3324 85502F B07444 D9A066 F2CF8C",
    "F": "4A1420 7A1F2B B3322F E0602F F7A13B FFE27A",
    "C": "142033 1F3550 2F5470 4C7F94 7FB3B8 C2E3DC",
    "L": "25381F 4F6B2E 94B04A",
    "A": "3D2459 6B3F8C A574C9",
}
GROUPS.update({k: " ".join(v) for k, v in px.RAMPS.items()})
LIGHTS = {"E07B23", "FFB54D", "FFE8B0", "E0602F", "F7A13B", "FFE27A"}
TRANSPARENT = -1


def hx(c):
    return "%02X%02X%02X" % tuple(int(v) for v in c[:3])


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def luma(c):
    c = np.asarray(c, dtype=np.float64)
    return c[..., 0] * 0.299 + c[..., 1] * 0.587 + c[..., 2] * 0.114


def ramp_table(groups):
    """[(group, [rgb...dark to light])] for the given group names."""
    return [(g, [rgb(h) for h in GROUPS[g].split()]) for g in groups]


def to_labels(a, table):
    """RGBA array -> (group index map, step map); -1 where transparent.
    Raises on a colour outside every listed group."""
    h, w = a.shape[:2]
    gmap = np.full((h, w), TRANSPARENT, np.int32)
    smap = np.zeros((h, w), np.int32)
    lut = {}
    for gi, (_, cols) in enumerate(table):
        for si, c in enumerate(cols):
            lut.setdefault(c, (gi, si))
    op = a[..., 3] > 0
    keys = (a[..., 0].astype(np.int64) << 16) | (a[..., 1].astype(np.int64) << 8) | a[..., 2]
    for k in np.unique(keys[op]):
        c = (int(k >> 16), int((k >> 8) & 255), int(k & 255))
        if c not in lut:
            raise ValueError("colour %s is in none of the groups" % hx(c))
        m = op & (keys == k)
        gmap[m], smap[m] = lut[c]
    return gmap, smap


def mode_filter(lab, size=3, protect=None, restrict=None):
    """Each pixel takes the most common label in its size x size window
    (ties keep the current label). restrict: label array; a pixel may only
    take labels whose restrict value equals its own."""
    vals = np.unique(lab)
    best = lab.copy()
    bestc = np.full(lab.shape, -1.0)
    own = ndimage.uniform_filter((lab == lab).astype(np.float64), size, mode="nearest")  # all ones
    for v in vals:
        cnt = ndimage.uniform_filter((lab == v).astype(np.float64), size, mode="nearest") * own
        cnt = cnt + np.where(lab == v, 1e-6, 0)  # tie-break: keep own label
        if restrict is not None:
            rv = np.unique(restrict[lab == v])
            ok = np.isin(restrict, rv)
            cnt = np.where(ok, cnt, -1)
        upd = cnt > bestc
        best[upd] = v
        bestc[upd] = cnt[upd]
    if protect is not None:
        best[protect] = lab[protect]
    return best


def merge_small(lab, min_size, protect=None, restrict=None):
    """Clusters (8-connected? no: 4-connected) smaller than min_size take the
    label they share the longest border with. Returns (labels, merged count)."""
    merged = 0
    out = lab.copy()
    for v in np.unique(lab):
        comp, n = ndimage.label(out == v)
        if n == 0:
            continue
        sizes = ndimage.sum(np.ones_like(comp), comp, index=np.arange(1, n + 1))
        for ci in np.nonzero(sizes < min_size)[0] + 1:
            m = comp == ci
            if protect is not None and (m & protect).any():
                continue
            ring = ndimage.binary_dilation(m) & ~m
            cand = out[ring]
            if restrict is not None:
                rv = restrict[m][0]
                cand = cand[restrict[ring] == rv] if (restrict[ring] == rv).any() else cand
            if cand.size == 0:
                continue
            vals, cnts = np.unique(cand, return_counts=True)
            out[m] = vals[cnts.argmax()]
            merged += 1
    return out, merged


def straighten(lab, passes=2, protect=None, max_same=1):
    """Spurs and notches: a pixel sharing its label with at most max_same of
    its four neighbours takes the majority of those four (when one exists).
    max_same=0 only removes isolated pixels (keeps 1 px lines such as mouths)."""
    changed = 0
    for _ in range(passes):
        p = np.pad(lab, 1, mode="edge")
        nb = np.stack([p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]])
        same = (nb == lab).sum(0)
        cand = same <= max_same
        if protect is not None:
            cand &= ~protect
        new = lab.copy()
        ys, xs = np.nonzero(cand)
        for y, x in zip(ys, xs):
            v, c = np.unique(nb[:, y, x], return_counts=True)
            if c.max() >= 2 and v[c.argmax()] != lab[y, x]:
                new[y, x] = v[c.argmax()]
        changed += int((new != lab).sum())
        lab = new
    return lab, changed


def posterise(gmap, smap, table, tones, min_region, protect):
    """Per connected material region, quantile-split luminance into `tones`
    bands mapped to evenly spread steps of the region's ramp."""
    out = smap.copy()
    lum = np.zeros(gmap.shape)
    for gi, (_, cols) in enumerate(table):
        m = gmap == gi
        if m.any():
            L = luma(np.array(cols))
            lum[m] = L[smap[m]]
    # 3 x 3 mean inside the material only
    for gi, (_, cols) in enumerate(table):
        m = gmap == gi
        if not m.any():
            continue
        num = ndimage.uniform_filter(np.where(m, lum, 0.0), 3)
        den = ndimage.uniform_filter(m.astype(np.float64), 3)
        sm = num / np.maximum(den, 1e-6)
        comp, n = ndimage.label(m)
        for ci in range(1, n + 1):
            r = (comp == ci) & ~protect
            if r.sum() < max(min_region, tones * 4):
                continue
            steps = smap[r]
            lo, hi = np.percentile(steps, 5), np.percentile(steps, 95)
            lo, hi = int(round(lo)), int(round(hi))
            k = min(tones, hi - lo + 1)
            if k <= 1:
                out[r] = int(round(np.median(steps)))
                continue
            targets = np.unique(np.round(np.linspace(lo, hi, k)).astype(int))
            qs = np.percentile(sm[r], np.linspace(0, 100, len(targets) + 1)[1:-1])
            band = np.searchsorted(qs, sm[r])
            out[r] = targets[band]
    return out


def clean(img, groups=None, ramp=None, tones=4, min_cluster=4, min_region=24, passes=2,
          protect=None, protect_lights=True, posterise_on=True, mode_size=3, mat_passes=None,
          mat_size=5, label_passes=None, max_same=1):
    """Returns (RGBA image, info dict). img: palette-clean PIL RGBA image."""
    a = np.array(img.convert("RGBA"))
    a[..., 3] = np.where(a[..., 3] >= 128, 255, 0)
    groups = groups or (["N", "W", "F", "C", "L", "A"] + ([ramp] if ramp else []))
    table = ramp_table(groups)
    gmap, smap = to_labels(a, table)
    prot = np.zeros(gmap.shape, bool) if protect is None else protect.copy()
    if protect_lights:
        lightmask = np.zeros(gmap.shape, bool)
        for h in LIGHTS:
            lightmask |= (a[..., :3] == np.array(rgb(h))).all(-1) & (a[..., 3] > 0)
        prot |= lightmask
    info = {}
    # 1. material map
    g2 = gmap.copy()
    for _ in range(passes if mat_passes is None else mat_passes):
        g2 = mode_filter(g2, mat_size, prot)
    g2, info["regions_merged"] = merge_small(g2, min_region, prot)
    # pixels that changed material take the nearest step in the new ramp by luminance
    moved = (g2 != gmap) & (g2 >= 0)
    if moved.any():
        cur = luma(a[..., :3])
        for gi, (_, cols) in enumerate(table):
            m = moved & (g2 == gi)
            if m.any():
                L = luma(np.array(cols))
                smap[m] = np.abs(cur[m][:, None] - L[None, :]).argmin(1)
    gmap = g2
    # 2. posterise per region
    if posterise_on:
        smap = posterise(gmap, smap, table, tones, min_region, prot)
    # combined label: group * 16 + step, transparent -1
    lab = np.where(gmap >= 0, gmap * 16 + smap, TRANSPARENT)
    # 3. clusters (stay inside the material)
    mat = np.where(lab >= 0, lab // 16, TRANSPARENT)
    for _ in range(passes if label_passes is None else label_passes):
        lab = mode_filter(lab, mode_size, prot, restrict=mat)
    lab, info["clusters_merged"] = merge_small(lab, min_cluster, prot, restrict=mat)
    # 4. straighten
    lab, info["spurs_fixed"] = straighten(lab, passes + 1, prot, max_same)
    lab, more = merge_small(lab, min_cluster, prot, restrict=np.where(lab >= 0, lab // 16, TRANSPARENT))
    info["clusters_merged"] += more
    out = np.zeros_like(a)
    for v in np.unique(lab):
        if v < 0:
            continue
        g, s = divmod(int(v), 16)
        out[lab == v, :3] = table[g][1][s]
        out[lab == v, 3] = 255
    return Image.fromarray(out, "RGBA"), info


def rim_and_outline(img, rim_hex="FFB54D", ink_hex="0E0A12", open_bottom=True, rim_rows=None,
                    skip_hex=("0E0A12",)):
    """Portrait finish: a 1 px rim (bible 4.6.3) on every opaque pixel whose
    upper, upper-left or upper-right neighbour is transparent, within rim_rows
    (slice), then a 1 px Ink outline outside the silhouette (bottom edge open)."""
    a = np.array(img.convert("RGBA"))
    op = a[..., 3] > 0
    h, w = op.shape
    p = np.pad(op, 1, constant_values=False)
    up = p[:-2, 1:-1]
    ul = p[:-2, :-2]
    ur = p[:-2, 2:]
    lf = p[1:-1, :-2]
    rt = p[1:-1, 2:]
    rim = op & (~up | (~ul & ~lf) | (~ur & ~rt))
    rows = np.zeros(op.shape, bool)
    rows[rim_rows if rim_rows is not None else slice(0, int(h * 0.8))] = True
    rim &= rows
    for s in skip_hex:
        rim &= ~(a[..., :3] == np.array(rgb(s))).all(-1)
    a[rim, :3] = rgb(rim_hex)
    # outline
    ring = ndimage.binary_dilation(op, structure=np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0]])) & ~op
    if open_bottom:
        ring[-1, :] = False
    a[ring, :3] = rgb(ink_hex)
    a[ring, 3] = 255
    return Image.fromarray(a, "RGBA")


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("input"); ap.add_argument("output")
    ap.add_argument("--ramp", choices=list(px.RAMPS))
    ap.add_argument("--tones", type=int, default=4)
    ap.add_argument("--min-cluster", type=int, default=4)
    ap.add_argument("--min-region", type=int, default=24)
    ap.add_argument("--passes", type=int, default=2)
    ap.add_argument("--no-posterise", action="store_true")
    a = ap.parse_args()
    img, info = clean(Image.open(a.input), ramp=a.ramp, tones=a.tones, min_cluster=a.min_cluster,
                      min_region=a.min_region, passes=a.passes, posterise_on=not a.no_posterise)
    img.save(a.output)
    print("wrote", a.output, info)


if __name__ == "__main__":
    main()
