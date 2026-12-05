#!/usr/bin/env python3
"""Environment and portrait clean-up for AI-generated pixel-art-style images.

Companion to pixelize.py (same palette, same quantiser). Adds what scenes need:
- mode downscale (no new in-between colours) to an exact game size,
- the art bible 4.5 value cap (no pixel lighter than Dusk N4 in far and mid
  layers, except light sources and windows, which are detected on the source),
- optional magenta key with binary alpha, optional Ink silhouette mode for
  foreground layers (art bible 6: foreground elements are Ink N1 or N2),
- orphan pixel clean-up (art bible 8.2).

Usage:
  envpix.py bg IN OUT --width 640 --height 360 --ramp H [--cap N4] [--key]
                [--silhouette] [--dim 1.0] [--no-emissive-windows]
"""
import argparse
import colorsys
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pixelize as px  # noqa: E402

CAPS = {"N2": "1C1622", "N3": "2E2536", "N4": "463B4F", "N5": "6A5E6E"}
INK = (0x0E, 0x0A, 0x12)
SOOT = (0x1C, 0x16, 0x22)


def luma(c):
    return 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]


def hexrgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def is_emissive(c, windows=True):
    """Light sources (fire, candles, lantern flames) and window glass/rain."""
    r, g, b = [v / 255 for v in c[:3]]
    h, s, v = colorsys.rgb_to_hsv(r, g, b)
    hd = h * 360
    if v > 0.8 and s > 0.5 and 8 <= hd <= 62:
        return True  # fire, flame cores, candle light
    if v > 0.9 and s > 0.2 and 30 <= hd <= 62:
        return True  # pale flame core and candle tips
    if windows and 185 <= hd <= 250 and s > 0.3 and b > 0.25:
        return True  # night window glass and rain streaks
    return False


def mode_down(img, nw, nh, emis_src=None):
    """Majority vote per target block; also votes whether the block is emissive."""
    p = img.load()
    out = Image.new("RGBA", (nw, nh), (0, 0, 0, 0))
    op = out.load()
    emis = [[False] * nw for _ in range(nh)]
    sx, sy = img.width / nw, img.height / nh
    for y in range(nh):
        ys, ye = int(y * sy), max(int(y * sy) + 1, int((y + 1) * sy))
        for x in range(nw):
            xs, xe = int(x * sx), max(int(x * sx) + 1, int((x + 1) * sx))
            counts = {}
            clear = 0
            ecount = 0
            n = 0
            for yy in range(ys, min(ye, img.height)):
                for xx in range(xs, min(xe, img.width)):
                    c = p[xx, yy]
                    n += 1
                    if emis_src is not None and emis_src[yy][xx]:
                        ecount += 1
                    if c[3] == 0:
                        clear += 1
                    else:
                        counts[c] = counts.get(c, 0) + 1
            if counts and clear < n * 0.5:
                op[x, y] = max(counts.items(), key=lambda kv: kv[1])[0]
            emis[y][x] = ecount * 2 >= n
    return out, emis


def cap_colour(c, pal_low, cap_l, cache):
    key = c
    if key in cache:
        return cache[key]
    l = max(1.0, luma(c))
    k = min(1.0, cap_l * 0.92 / l)
    t = (c[0] * k, c[1] * k, c[2] * k)
    best = px.nearest(t, pal_low, {})
    cache[key] = best
    return best


def orphans(img, passes=1):
    """Replace single pixels whose 4 neighbours mostly agree on another colour."""
    w, h = img.size
    for _ in range(passes):
        src = img.copy().load()
        p = img.load()
        for y in range(1, h - 1):
            for x in range(1, w - 1):
                c = src[x, y]
                nb = [src[x + 1, y], src[x - 1, y], src[x, y + 1], src[x, y - 1]]
                if c in nb:
                    continue
                counts = {}
                for n in nb:
                    counts[n] = counts.get(n, 0) + 1
                best, k = max(counts.items(), key=lambda kv: kv[1])
                if k >= 3:
                    p[x, y] = best


def bg(args):
    src = Image.open(args.input).convert("RGBA")
    tw, th = args.width, args.height
    sr = src.width / src.height
    tr = tw / th
    if abs(sr - tr) > 0.01:
        if sr > tr:
            nw = round(src.height * tr); x0 = (src.width - nw) // 2
            src = src.crop((x0, 0, x0 + nw, src.height))
        else:
            nh = round(src.width / tr); y0 = (src.height - nh) // 2
            src = src.crop((0, y0, src.width, y0 + nh))
    data = list(src.get_flattened_data())
    w = src.width
    if args.key:
        data = [(0, 0, 0, 0) if px.is_key(c) else c for c in data]
        src.putdata(data)
    emis_src = [[False] * w for _ in range(src.height)]
    for i, c in enumerate(data):
        if c[3] and is_emissive(c, not args.no_emissive_windows):
            emis_src[i // w][i % w] = True
    pal = px.palette(args.ramp)
    if args.only:
        allowed = {hexrgb(h) for h in args.only.split(",")}
        pal = [c for c in pal if c in allowed]
    q = px.quantise(src.copy(), pal, True)
    small, emis = mode_down(q, tw, th, emis_src)
    capl = luma(hexrgb(CAPS[args.cap])) if args.cap else 999
    pal_low = [c for c in pal if luma(c) <= capl]
    cache = {}
    sp = small.load()
    for y in range(th):
        for x in range(tw):
            c = sp[x, y]
            if c[3] == 0:
                continue
            rgb = c[:3]
            if args.silhouette and not emis[y][x]:
                rgb = INK if luma(rgb) < args.sil_split else SOOT
            elif args.dim != 1.0 and not emis[y][x]:
                rgb = px.nearest(tuple(v * args.dim for v in rgb), pal, {})
            if not emis[y][x] and luma(rgb) > capl:
                rgb = cap_colour(rgb, pal_low, capl, cache)
            sp[x, y] = (rgb[0], rgb[1], rgb[2], 255)
    orphans(small, args.orphan_passes)
    if not args.key:
        small = small.convert("RGB").convert("RGBA")
    small.save(args.output)
    over = sum(1 for y in range(th) for x in range(tw)
               if sp[x, y][3] and luma(sp[x, y][:3]) > capl)
    cover = sum(1 for y in range(th) for x in range(tw) if sp[x, y][3]) / (tw * th)
    print(f"wrote {args.output} {tw}x{th}; pixels above cap (emissive) {over}; coverage {cover:.1%}")


def main():
    ap = argparse.ArgumentParser()
    sub = ap.add_subparsers(dest="mode", required=True)
    b = sub.add_parser("bg")
    b.add_argument("input"); b.add_argument("output")
    b.add_argument("--width", type=int, default=640); b.add_argument("--height", type=int, default=360)
    b.add_argument("--ramp", choices=list(px.RAMPS))
    b.add_argument("--cap", choices=list(CAPS))
    b.add_argument("--key", action="store_true", help="key out magenta (binary alpha)")
    b.add_argument("--silhouette", action="store_true", help="non-emissive pixels become Ink/Soot")
    b.add_argument("--sil-split", type=float, default=38.0)
    b.add_argument("--dim", type=float, default=1.0, help="darken non-emissive colours before the cap")
    b.add_argument("--no-emissive-windows", action="store_true")
    b.add_argument("--only", help="comma-separated hex colours: restrict the palette to this subset")
    b.add_argument("--orphan-passes", type=int, default=1)
    args = ap.parse_args()
    {"bg": bg}[args.mode](args)


if __name__ == "__main__":
    main()
