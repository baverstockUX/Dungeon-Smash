#!/usr/bin/env python3
"""Cut a generated row of animation frames into a game-ready horizontal strip.

Builds on pixelize.py (same palette, quantiser and outline rules) and adds what
an animation strip needs (art bible 5.1, 8.2, 8.3):
- background keying by flood fill from the image border, so a generator that
  ignores the magenta instruction (white or grey backdrop) still keys cleanly,
  while light pixels inside the figure survive;
- one fixed source-to-game scale for every frame of the strip;
- equal cells, feet on one baseline, the body (not the bounding box) on one x;
- an orphan-pixel pass after quantising.

Usage:
  sprite_strip.py IN OUT.png --scale S --cell W H --anchor AX AY
      [--ramp M] [--frames 0,1,2] [--torso HEX,HEX] [--min-area 1500]
      [--lift i:px,...] [--shift i:px,...]
  --frames picks and orders figures (left to right index in the source row).
  --torso lists palette hexes whose centroid is the body x (default: none, use
  the centroid of the middle band of the figure).
  --lift raises frame i by px above the baseline (airborne poses keep feet
  at the origin by default, so leave it unset unless a pose needs it).
Writes OUT.png and prints the cell, frame count and per-frame body height.
"""
import argparse
import os
import sys
from collections import deque

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pixelize  # noqa: E402


def _lab(c):
    def f(u):
        u /= 255.0
        return ((u + 0.055) / 1.055) ** 2.4 if u > 0.04045 else u / 12.92
    r, g, b = (f(float(v)) for v in c)
    x = (0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047
    y = 0.2126 * r + 0.7152 * g + 0.0722 * b
    z = (0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883

    def h(t):
        return t ** (1 / 3) if t > 0.008856 else 7.787 * t + 16 / 116
    fx, fy, fz = h(x), h(y), h(z)
    return (116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz))


def use_lab(chroma_weight):
    """Swap pixelize's colour distance for CIELAB with weighted chroma, so a
    muted olive keeps its hue (Cellar Mould) instead of falling to a grey."""
    labs = {}

    def nearest(c, pal, cache):
        if c in cache:
            return cache[c]
        L, A, B = _lab(c)
        best, bd = None, 1e18
        for p in pal:
            if p not in labs:
                labs[p] = _lab(p)
            l2, a2, b2 = labs[p]
            d = (L - l2) ** 2 + chroma_weight * ((A - a2) ** 2 + (B - b2) ** 2)
            if d < bd:
                best, bd = p, d
        cache[c] = best
        return best
    pixelize.nearest = nearest


def key_mask(img, tol, pocket=250):
    """1 where the pixel belongs to a figure. Background = border flood fill
    of colours near the corner colour, plus any magenta anywhere."""
    w, h = img.size
    px = img.load()
    corners = [px[0, 0], px[w - 1, 0], px[0, h - 1], px[w - 1, h - 1]]
    bg = max(set(corners), key=corners.count)[:3]

    def near(c):
        return abs(c[0] - bg[0]) + abs(c[1] - bg[1]) + abs(c[2] - bg[2]) < tol

    mask = bytearray(b"\x01" * (w * h))
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            q.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            q.append((x, y))
    while q:
        x, y = q.popleft()
        i = y * w + x
        if not mask[i]:
            continue
        c = px[x, y]
        if not (near(c) or pixelize.is_key(c)):
            continue
        mask[i] = 0
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < w and 0 <= ny < h and mask[ny * w + nx]:
                q.append((nx, ny))
    # magenta islands enclosed by the figure (gaps between arm and body)
    data = list(img.get_flattened_data())
    for i, c in enumerate(data):
        if mask[i] and pixelize.is_key(c):
            mask[i] = 0
    # enclosed pockets of a non-magenta backdrop (the space between a bow and
    # its string on a white backdrop): large near-background regions inside
    # the figure are background too; small light highlights stay.
    seen = bytearray(w * h)
    for start in range(w * h):
        if not mask[start] or seen[start] or not near(data[start]):
            continue
        comp = [start]
        seen[start] = 1
        q = deque([start])
        while q:
            j = q.popleft()
            jx, jy = j % w, j // w
            for nx, ny in ((jx + 1, jy), (jx - 1, jy), (jx, jy + 1), (jx, jy - 1)):
                if 0 <= nx < w and 0 <= ny < h:
                    k = ny * w + nx
                    if mask[k] and not seen[k] and near(data[k]):
                        seen[k] = 1
                        comp.append(k)
                        q.append(k)
        if len(comp) >= pocket:
            for k in comp:
                mask[k] = 0
    return mask


def despeckle(img):
    """Replace a pixel whose 4 neighbours all share one other opaque colour."""
    px = img.load()
    w, h = img.size
    snap = [[px[x, y] for x in range(w)] for y in range(h)]
    for y in range(1, h - 1):
        for x in range(1, w - 1):
            c = snap[y][x]
            if c[3] == 0:
                continue
            n = [snap[y][x + 1], snap[y][x - 1], snap[y + 1][x], snap[y - 1][x]]
            if all(m == n[0] for m in n) and n[0] != c and n[0][3] == 255:
                px[x, y] = n[0]


def ramps(accent):
    """Palette groups in dark-to-light order, used to step a colour down."""
    m = pixelize.MASTER
    groups = [m[0:8], m[8:14], m[14:20], m[20:26], m[26:29], m[29:32]]
    if accent:
        groups.append(pixelize.RAMPS[accent])
    return [[tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) for h in g] for g in groups]


def selective_outline(img, accent):
    """Art bible 8.2: interior lines use the darkest tone of the local
    material, never Ink. An Ink pixel with no transparent 4-neighbour takes
    the darkest neighbouring material colour, one ramp step darker."""
    ink = (0x0E, 0x0A, 0x12)
    step = {}
    for g in ramps(accent):
        for i, c in enumerate(g):
            step[c] = g[max(0, i - 1)]
    px = img.load()
    w, h = img.size
    snap = [[px[x, y] for x in range(w)] for y in range(h)]

    def lum(c):
        return 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]

    for y in range(1, h - 1):
        for x in range(1, w - 1):
            c = snap[y][x]
            if c[3] == 0 or c[:3] != ink:
                continue
            if any(snap[y + dy][x + dx][3] == 0 for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                continue
            ns = [snap[y + dy][x + dx][:3] for dx in (-1, 0, 1) for dy in (-1, 0, 1)
                  if (dx or dy) and snap[y + dy][x + dx][3] and snap[y + dy][x + dx][:3] != ink]
            if len(ns) < 3:
                continue  # a real dark mass (hair, gap), keep Ink
            d = min(ns, key=lum)
            px[x, y] = step.get(d, d) + (255,)


def remap(img, table):
    px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            p = px[x, y]
            if p[3] and p[:3] in table:
                px[x, y] = table[p[:3]] + (255,)


def min_cluster(img, protect):
    """Art bible 5.4: minimum cluster 2 px. A pixel with no 4-neighbour of its
    own colour takes the most common colour among its 8 neighbours. Ink and
    protected colours (emissive eyes) are left alone."""
    ink = (0x0E, 0x0A, 0x12)
    px = img.load()
    w, h = img.size
    for _ in range(2):
        snap = [[px[x, y] for x in range(w)] for y in range(h)]
        for y in range(1, h - 1):
            for x in range(1, w - 1):
                c = snap[y][x]
                if c[3] == 0 or c[:3] == ink or c[:3] in protect:
                    continue
                if any(snap[y + dy][x + dx] == c for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                    continue
                counts = {}
                for dx in (-1, 0, 1):
                    for dy in (-1, 0, 1):
                        n = snap[y + dy][x + dx]
                        if (dx or dy) and n[3] and n[:3] != ink:
                            counts[n] = counts.get(n, 0) + 1
                if counts:
                    px[x, y] = max(counts.items(), key=lambda kv: kv[1])[0]


def keep_emissive(crop, fig, colours, pal):
    """Emissive pixels (Ember red eyes, glowing sacs) are often smaller than
    one game pixel and lose the downscale vote. Stamp one game pixel of each
    such source cluster back onto the figure, inside the silhouette only."""
    if not colours:
        return
    cache = {}
    cp = crop.load()
    fp = fig.load()
    sx, sy = crop.width / fig.width, crop.height / fig.height
    hits = {}
    for y in range(crop.height):
        for x in range(crop.width):
            c = cp[x, y]
            if c[3] < 128:
                continue
            q = pixelize.nearest(c[:3], pal, cache)
            if q in colours:
                k = (int(x / sx), int(y / sy))
                hits[k] = hits.get(k, {})
                hits[k][q] = hits[k].get(q, 0) + 1
    area = sx * sy
    for (x, y), cs in hits.items():
        q, n = max(cs.items(), key=lambda kv: kv[1])
        if n >= max(3, area * 0.08) and 0 <= x < fig.width and 0 <= y < fig.height and fp[x, y][3]:
            fp[x, y] = q + (255,)


def smooth(img, passes, protect):
    """Majority filter for large figures: an interior pixel takes the colour
    that holds at least 5 of its 8 neighbours. Removes speckle on big flat
    materials (a boss coat) without moving the silhouette."""
    ink = (0x0E, 0x0A, 0x12)
    px = img.load()
    w, h = img.size
    for _ in range(passes):
        snap = [[px[x, y] for x in range(w)] for y in range(h)]
        for y in range(1, h - 1):
            for x in range(1, w - 1):
                c = snap[y][x]
                if c[3] == 0 or c[:3] == ink or c[:3] in protect:
                    continue
                counts = {}
                for dx in (-1, 0, 1):
                    for dy in (-1, 0, 1):
                        if dx or dy:
                            n = snap[y + dy][x + dx]
                            counts[n] = counts.get(n, 0) + 1
                best, k = max(counts.items(), key=lambda kv: kv[1])
                if k >= 5 and best != c and best[3] and best[:3] != ink:
                    px[x, y] = best


def drop_islands(img, keep):
    """Remove 8-connected opaque islands smaller than keep pixels (stray
    marks, a broken smear tip), always keeping the largest one."""
    px = img.load()
    w, h = img.size
    seen = set()
    islands = []
    for y in range(h):
        for x in range(w):
            if px[x, y][3] and (x, y) not in seen:
                comp = [(x, y)]
                seen.add((x, y))
                q = deque([(x, y)])
                while q:
                    cx, cy = q.popleft()
                    for dx in (-1, 0, 1):
                        for dy in (-1, 0, 1):
                            nx, ny = cx + dx, cy + dy
                            if 0 <= nx < w and 0 <= ny < h and (nx, ny) not in seen and px[nx, ny][3]:
                                seen.add((nx, ny))
                                comp.append((nx, ny))
                                q.append((nx, ny))
                islands.append(comp)
    if not islands:
        return
    biggest = max(islands, key=len)
    for comp in islands:
        if comp is not biggest and len(comp) < keep:
            for x, y in comp:
                px[x, y] = (0, 0, 0, 0)


def rim_light(img, rim, depth, width=1):
    """Art bible 4.6 rule 3: a 1px rim just inside the top edge of the
    silhouette. For each column, the first non-Ink pixel under the top Ink
    outline takes the rim colour, in the upper part of the figure only."""
    ink = (0x0E, 0x0A, 0x12)
    px = img.load()
    w, h = img.size
    limit = int(h * depth)
    for x in range(w):
        y = 0
        while y < h and px[x, y][3] == 0:
            y += 1
        if y >= limit:
            continue
        while y < h and px[x, y][3] and px[x, y][:3] == ink:
            y += 1
        for k in range(width):
            if y + k < min(h, limit) and px[x, y + k][3] and px[x, y + k][:3] != ink:
                px[x, y + k] = rim + (255,)


def figures(mask, w, h, min_area):
    """Like pixelize.components, but also returns a label map so each figure
    is cropped with only its own pixels (a neighbour's sword or club that
    reaches into its bounding box is left out)."""
    labels = [0] * (w * h)
    comps = []
    nid = 0
    for y in range(h):
        for x in range(w):
            i = y * w + x
            if mask[i] and not labels[i]:
                nid += 1
                labels[i] = nid
                q = deque([i]); n = 0
                x0 = x1 = x; y0 = y1 = y
                while q:
                    j = q.popleft(); n += 1
                    jx, jy = j % w, j // w
                    x0 = min(x0, jx); x1 = max(x1, jx); y0 = min(y0, jy); y1 = max(y1, jy)
                    for nx, ny in ((jx + 1, jy), (jx - 1, jy), (jx, jy + 1), (jx, jy - 1)):
                        if 0 <= nx < w and 0 <= ny < h:
                            k = ny * w + nx
                            if mask[k] and not labels[k]:
                                labels[k] = nid; q.append(k)
                if n >= min_area:
                    comps.append({"box": [x0, y0, x1, y1], "n": n, "ids": {nid}})
    if not comps:
        return [], labels
    top = max(c["n"] for c in comps)
    figs = sorted([c for c in comps if c["n"] >= top * 0.3], key=lambda c: c["box"][0])
    for c in comps:
        if c["n"] >= top * 0.3:
            continue
        cx = (c["box"][0] + c["box"][2]) / 2
        cy = (c["box"][1] + c["box"][3]) / 2

        def gap(f):
            # distance from the fragment's centre to the figure's box, in x
            # and in y: an orb between two rows goes to the figure beside it,
            # not to the one above whose x span happens to cover it
            b = f["box"]
            gx = 0 if b[0] <= cx <= b[2] else min(abs(cx - b[0]), abs(cx - b[2]))
            gy = 0 if b[1] <= cy <= b[3] else min(abs(cy - b[1]), abs(cy - b[3]))
            return gx + gy
        f = min(figs, key=gap)
        b = f["box"]; cb = c["box"]
        f["box"] = [min(b[0], cb[0]), min(b[1], cb[1]), max(b[2], cb[2]), max(b[3], cb[3])]
        f["ids"] |= c["ids"]
    return figs, labels


def split_widest(figs, labels, w):
    """Two figures touching (a dropped club reaching the next frame) come out
    as one. Split the widest at its emptiest column in the middle 60%; pixels
    left of the cut get a fresh label so each half crops cleanly."""
    f = max(figs, key=lambda f: f["box"][2] - f["box"][0])
    x0, y0, x1, y1 = f["box"]
    span = x1 - x0
    best, cut = None, None
    for x in range(x0 + int(span * 0.2), x1 - int(span * 0.2)):
        n = sum(1 for y in range(y0, y1 + 1) if labels[y * w + x] in f["ids"])
        if best is None or n < best:
            best, cut = n, x
    new_id = max(max(g["ids"]) for g in figs) + 100000
    left_ids = set()
    for y in range(y0, y1 + 1):
        for x in range(x0, cut):
            i = y * w + x
            if labels[i] in f["ids"]:
                left_ids.add(labels[i])
                labels[i] = new_id
    left = {"box": [x0, y0, cut - 1, y1], "n": 0, "ids": {new_id}}
    f["box"] = [cut, y0, x1, y1]
    figs.insert(figs.index(f), left)


def body_x(fig, torso):
    px = fig.load()
    xs = []
    for y in range(fig.height):
        for x in range(fig.width):
            p = px[x, y]
            if p[3] and (p[:3] in torso if torso else fig.height * 0.3 <= y <= fig.height * 0.7):
                xs.append(x)
    if not xs:
        xs = [x for y in range(fig.height) for x in range(fig.width) if px[x, y][3]]
    return sum(xs) / len(xs)


def hexes(s):
    return {tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) for h in s.split(",") if h}


def pairs(s):
    out = {}
    for part in (s or "").split(","):
        if part:
            k, v = part.split(":")
            out[int(k)] = int(v)
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("input"); ap.add_argument("output")
    ap.add_argument("--scale", type=float, required=True)
    ap.add_argument("--cell", type=int, nargs=2, required=True)
    ap.add_argument("--anchor", type=int, nargs=2, required=True)
    ap.add_argument("--ramp", choices=list(pixelize.RAMPS))
    ap.add_argument("--frames")
    ap.add_argument("--torso", default="")
    ap.add_argument("--min-area", type=int, default=1500)
    ap.add_argument("--tol", type=int, default=120)
    ap.add_argument("--lift", default="")
    ap.add_argument("--shift", default="")
    ap.add_argument("--remap", default="", help="HEX:HEX,... colour swaps after quantising (e.g. scarf Gold to Honey)")
    ap.add_argument("--keep-ink", action="store_true", help="skip the selective interior outline pass")
    ap.add_argument("--island", type=int, default=6, help="drop detached islands smaller than this many pixels")
    ap.add_argument("--rim", default="", help="rim light colour (Newcomer F2CF8C, Act 1 enemies CBBFB8, elites F7A13B)")
    ap.add_argument("--rim-depth", type=float, default=0.6, help="rim only in the top share of the figure")
    ap.add_argument("--lab", type=float, default=0, help="quantise in CIELAB with this chroma weight (e.g. 2)")
    ap.add_argument("--cluster", action="store_true", help="enforce 2 px minimum clusters")
    ap.add_argument("--protect", default="B3322F,FFE27A,DCD98E", help="colours the cluster pass never changes")
    ap.add_argument("--debug", action="store_true")
    ap.add_argument("--emissive", default="", help="colours that must survive the downscale (e.g. B3322F eyes)")
    ap.add_argument("--expect", type=int, default=0, help="split touching figures until there are this many")
    ap.add_argument("--rim-width", type=int, default=1, help="2 for bosses (art bible 4.6)")
    ap.add_argument("--smooth", type=int, default=0, help="majority-filter passes for large figures")
    ap.add_argument("--figs", help="also save each processed figure here (prefix)")
    a = ap.parse_args()

    if a.lab:
        use_lab(a.lab)
    src = Image.open(a.input).convert("RGBA")
    w, h = src.size
    mask = key_mask(src, a.tol)
    data = list(src.get_flattened_data())
    src.putdata([data[i] if mask[i] else (0, 0, 0, 0) for i in range(len(data))])
    figs, labels = figures(mask, w, h, a.min_area)
    while a.expect and len(figs) < a.expect:
        split_widest(figs, labels, w)
    boxes = [f["box"] for f in figs]
    order = [int(i) for i in a.frames.split(",")] if a.frames else list(range(len(boxes)))
    pal = pixelize.palette(a.ramp)
    torso = hexes(a.torso)
    lift, shift = pairs(a.lift), pairs(a.shift)
    cw, ch = a.cell
    rmap = {}
    for part in a.remap.split(","):
        if part:
            f, t = part.split(":")
            rmap[next(iter(hexes(f)))] = next(iter(hexes(t)))
    ax, ay = a.anchor
    strip = Image.new("RGBA", (cw * len(order), ch), (0, 0, 0, 0))
    report = []
    for slot, idx in enumerate(order):
        x0, y0, x1, y1 = boxes[idx]
        crop = src.crop((x0, y0, x1 + 1, y1 + 1))
        own = figs[idx]["ids"]
        cp = crop.load()
        for yy in range(crop.height):
            row = (y0 + yy) * w
            for xx in range(crop.width):
                if labels[row + x0 + xx] not in own:
                    cp[xx, yy] = (0, 0, 0, 0)
        nw, nh = max(1, round(crop.width * a.scale)), max(1, round(crop.height * a.scale))
        qcrop = pixelize.quantise(crop.copy(), pal, True)
        fig = pixelize.mode_downscale(qcrop, nw, nh)
        keep_emissive(crop, fig, hexes(a.emissive), pal)
        despeckle(fig)
        if rmap:
            remap(fig, rmap)
        if a.cluster:
            min_cluster(fig, hexes(a.protect))
        if a.smooth:
            smooth(fig, a.smooth, hexes(a.protect))
        pixelize.outline(fig)
        if not a.keep_ink:
            selective_outline(fig, a.ramp)
        drop_islands(fig, a.island)
        if a.debug:
            print("bbox", fig.getbbox(), file=sys.stderr)
        if a.rim:
            rim_light(fig, next(iter(hexes(a.rim))), a.rim_depth, a.rim_width)
        bb = fig.getbbox()
        if bb:
            fig = fig.crop(bb)
        if a.figs:
            fig.save(f"{a.figs}_{slot}.png")
        bx = body_x(fig, torso)
        px_ = slot * cw + round(ax - bx) + shift.get(slot, 0)
        py_ = ay + 1 - fig.height - lift.get(slot, 0)
        if fig.width > cw or py_ < 0:
            print(f"warning: frame {slot} ({fig.width}x{fig.height}) exceeds the cell", file=sys.stderr)
        cell = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
        cell.paste(fig, (px_ - slot * cw, py_), fig)
        strip.paste(cell, (slot * cw, 0))
        clipped = fig.width - (min(cw, px_ - slot * cw + fig.width) - max(0, px_ - slot * cw))
        report.append(f"{fig.width}x{fig.height}" + (f" CLIPPED {clipped}px" if clipped > 0 else ""))
    strip.save(a.output)
    print(f"{a.output}: {len(order)} frames of {cw}x{ch} (of {len(boxes)} figures found); " + ", ".join(report))


if __name__ == "__main__":
    main()
