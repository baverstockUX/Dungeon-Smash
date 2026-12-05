#!/usr/bin/env python3
"""Turn an AI-generated pixel-art-style image into game-ready pixel art.

Steps (ADR-0009, art bible 8.6 and Appendix B):
1. Key out the flat magenta background (sprites only).
2. Split the image into separate figures (connected regions), left to right.
3. Downscale each figure (box filter) so its height is the target height.
4. Quantise every pixel to the master palette plus at most one accent ramp,
   with no dithering, and make alpha strictly 0 or 255.

Usage:
  pixelize.py sprite IN OUT_PREFIX --height 48 [--ramp H|M|T|V] [--min-area 2000]
      Writes OUT_PREFIX_0.png, _1.png ... one per figure, plus OUT_PREFIX_sheet.png
      (figures on one row, bottom aligned, in a cell of the widest figure).
  pixelize.py scene IN OUT --width 640 --height 360 [--ramp H|M|T|V]
      Backgrounds and portraits: crop to aspect, downscale, quantise, opaque.
  pixelize.py check IN [--ramp ...]
      Prints the share of pixels off the allowed palette (helper: observation only).
"""
import argparse
import sys
from collections import deque

from PIL import Image

MASTER = """0E0A12 1C1622 2E2536 463B4F 6A5E6E 988C94 CBBFB8 F4EDE1
3A1F1A 5C3324 85502F B07444 D9A066 F2CF8C
4A1420 7A1F2B B3322F E0602F F7A13B FFE27A
142033 1F3550 2F5470 4C7F94 7FB3B8 C2E3DC
25381F 4F6B2E 94B04A 3D2459 6B3F8C A574C9""".split()
RAMPS = {
    "H": "2A140F 5E2A12 A84A18 E07B23 FFB54D FFE8B0".split(),
    "M": "1B1A10 36341C 5C5A2A 8A8638 B8B254 DCD98E".split(),
    "T": "08181C 0F3036 175058 23787A 4FA9A0 A6E0CC".split(),
    "V": "1A0B1E 3A1238 631C55 8E2C6E C04F8A F08CB4".split(),
}


def palette(ramp):
    cols = MASTER + (RAMPS[ramp] if ramp else [])
    return [tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) for h in cols]


def to_rgb(c):
    return (c[0], c[1], c[2])


def lin(c):
    # perceptual-ish weighting (redmean distance)
    return c


def nearest(c, pal, cache):
    if c in cache:
        return cache[c]
    r, g, b = c
    best, bd = None, 1e18
    for p in pal:
        rm = (r + p[0]) / 2
        dr, dg, db = r - p[0], g - p[1], b - p[2]
        d = (2 + rm / 256) * dr * dr + 4 * dg * dg + (2 + (255 - rm) / 256) * db * db
        if d < bd:
            best, bd = p, d
    cache[c] = best
    return best


def is_key(c):
    """Magenta background, including JPEG blends of magenta with the outline."""
    r, g, b = c[:3]
    return (r + b) / 2 - g > 90 and abs(r - b) < 80


def components(mask, w, h, min_area):
    seen = bytearray(w * h)
    boxes = []
    for y in range(h):
        for x in range(w):
            i = y * w + x
            if mask[i] and not seen[i]:
                q = deque([i]); seen[i] = 1
                x0 = x1 = x; y0 = y1 = y; n = 0
                while q:
                    j = q.popleft(); n += 1
                    jx, jy = j % w, j // w
                    x0 = min(x0, jx); x1 = max(x1, jx); y0 = min(y0, jy); y1 = max(y1, jy)
                    for nx, ny in ((jx + 1, jy), (jx - 1, jy), (jx, jy + 1), (jx, jy - 1)):
                        if 0 <= nx < w and 0 <= ny < h:
                            k = ny * w + nx
                            if mask[k] and not seen[k]:
                                seen[k] = 1; q.append(k)
                if n >= min_area:
                    boxes.append([x0, y0, x1, y1, n])
    if not boxes:
        return []
    # Big pieces are figures; small pieces (a sword or scarf split from its
    # body, a detached smear) join the figure they overlap or sit nearest to.
    # Two big figures never merge, even when only a pixel or two apart.
    top = max(b[4] for b in boxes)
    figures = sorted([b[:4] for b in boxes if b[4] >= top * 0.3])
    for b in boxes:
        if b[4] >= top * 0.3:
            continue
        cx = (b[0] + b[2]) / 2

        def gap(f):
            if f[0] <= cx <= f[2]:
                return 0
            return min(abs(cx - f[0]), abs(cx - f[2]))
        m = min(figures, key=gap)
        m[0] = min(m[0], b[0]); m[1] = min(m[1], b[1]); m[2] = max(m[2], b[2]); m[3] = max(m[3], b[3])
    return figures


def quantise(img, pal, keep_alpha):
    img = img.convert("RGBA")
    px = img.load()
    cache = {}
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = px[x, y]
            if keep_alpha and a < 128:
                px[x, y] = (0, 0, 0, 0)
            else:
                n = nearest((r, g, b), pal, cache)
                px[x, y] = (n[0], n[1], n[2], 255)
    return img


def mode_downscale(img, nw, nh):
    """Each target pixel takes the most common colour of its source block.

    Cleaner than a box filter for pixel art: no new in-between colours, and
    JPEG speckles lose the vote. Alpha is opaque when most of the block is."""
    px = img.load()
    out = Image.new("RGBA", (nw, nh), (0, 0, 0, 0))
    op = out.load()
    sx, sy = img.width / nw, img.height / nh
    for y in range(nh):
        for x in range(nw):
            counts = {}
            clear = 0
            ys, ye = int(y * sy), max(int(y * sy) + 1, int((y + 1) * sy))
            xs, xe = int(x * sx), max(int(x * sx) + 1, int((x + 1) * sx))
            for yy in range(ys, min(ye, img.height)):
                for xx in range(xs, min(xe, img.width)):
                    c = px[xx, yy]
                    if c[3] == 0:
                        clear += 1
                    else:
                        counts[c] = counts.get(c, 0) + 1
            total = clear + sum(counts.values())
            if counts and clear < total * 0.6:
                op[x, y] = max(counts.items(), key=lambda kv: kv[1])[0]
    return out


def outline(img):
    """Art bible 8.2: the silhouette edge is Ink (N1). Removes lone pixels too."""
    px = img.load()
    w, h = img.size
    ink = (0x0E, 0x0A, 0x12, 255)
    solid = [[px[x, y][3] > 0 for x in range(w)] for y in range(h)]
    for y in range(h):
        for x in range(w):
            if not solid[y][x]:
                continue
            n = [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
            open_sides = sum(1 for nx, ny in n if not (0 <= nx < w and 0 <= ny < h) or not solid[ny][nx])
            if open_sides >= 3:
                px[x, y] = (0, 0, 0, 0)
            elif open_sides >= 1:
                px[x, y] = ink


def sprite(args):
    src = Image.open(args.input).convert("RGBA")
    w, h = src.size
    data = list(src.get_flattened_data())
    mask = bytearray(0 if is_key(c) else 1 for c in data)
    # key the background to transparent at source resolution
    src.putdata([(0, 0, 0, 0) if not mask[i] else data[i] for i in range(len(data))])
    boxes = components(mask, w, h, args.min_area)
    if not boxes:
        sys.exit("no figures found")
    tallest = max(b[3] - b[1] + 1 for b in boxes)
    scale = args.height / tallest if args.uniform else None
    if args.scale:
        scale = args.scale
    pal = palette(args.ramp)
    outs = []
    for i, (x0, y0, x1, y1) in enumerate(boxes):
        crop = src.crop((x0, y0, x1 + 1, y1 + 1))
        s = scale if scale else args.height / crop.height
        nw, nh = max(1, round(crop.width * s)), max(1, round(crop.height * s))
        small = mode_downscale(quantise(crop, pal, True), nw, nh)
        if not args.no_outline:
            outline(small)
        small.save(f"{args.output}_{i}.png")
        outs.append(small)
    cw = max(o.width for o in outs); ch = max(o.height for o in outs)
    sheet = Image.new("RGBA", (cw * len(outs), ch), (0, 0, 0, 0))
    for i, o in enumerate(outs):
        sheet.paste(o, (i * cw + (cw - o.width) // 2, ch - o.height), o)
    sheet.save(f"{args.output}_sheet.png")
    print(f"{len(outs)} figures, cell {cw}x{ch}")


def scene(args):
    src = Image.open(args.input).convert("RGB")
    tw, th = args.width, args.height
    sr = src.width / src.height; tr = tw / th
    if sr > tr:
        nw = round(src.height * tr); x0 = (src.width - nw) // 2
        src = src.crop((x0, 0, x0 + nw, src.height))
    else:
        nh = round(src.width / tr); y0 = (src.height - nh) // 2
        src = src.crop((0, y0, src.width, y0 + nh))
    small = src.resize((tw, th), Image.BOX)
    out = quantise(small, palette(args.ramp), False).convert("RGB")
    out.save(args.output)
    print(f"wrote {args.output} {tw}x{th}")


def check(args):
    img = Image.open(args.input).convert("RGBA")
    pal = set(palette(args.ramp))
    px = [p for p in img.get_flattened_data() if p[3] > 0]
    off = sum(1 for p in px if p[:3] not in pal)
    semi = sum(1 for p in img.get_flattened_data() if 0 < p[3] < 255)
    print(f"pixels {len(px)} off-palette {off} ({100*off/max(1,len(px)):.2f}%) semi-alpha {semi}")


def main():
    ap = argparse.ArgumentParser()
    sub = ap.add_subparsers(dest="mode", required=True)
    a = sub.add_parser("sprite"); a.add_argument("input"); a.add_argument("output")
    a.add_argument("--height", type=int, default=48); a.add_argument("--ramp", choices=list(RAMPS))
    a.add_argument("--min-area", type=int, default=2000)
    a.add_argument("--no-outline", action="store_true")
    a.add_argument("--scale", type=float, help="fixed source-to-game scale for every figure (keeps a character the same size across animation sheets)")
    a.add_argument("--uniform", action="store_true", help="one scale for all figures (tallest = height)")
    b = sub.add_parser("scene"); b.add_argument("input"); b.add_argument("output")
    b.add_argument("--width", type=int, default=640); b.add_argument("--height", type=int, default=360)
    b.add_argument("--ramp", choices=list(RAMPS))
    c = sub.add_parser("check"); c.add_argument("input"); c.add_argument("--ramp", choices=list(RAMPS))
    args = ap.parse_args()
    {"sprite": sprite, "scene": scene, "check": check}[args.mode](args)


if __name__ == "__main__":
    main()
