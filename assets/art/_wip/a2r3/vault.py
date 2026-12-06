"""1:1 masonry drawing for the Act 1 parallax layers (round 3).

The generator gives the composition (flow 2YBX3tZprPKYrDJHNlke): arch count,
pier width, springing height, ring depth, mould and chain placement. Its
painted masonry does not survive the downscale and the N4 value cap (bricks
and mortar fall into one tone), so the masonry is re-pixelled here on a fixed
grid: every brick, voussoir, impost and drip is a deliberate cluster, lit from
above, in the same brick language as the gameplay tiles two value steps darker.
Everything is periodic in 640 px, so the layers wrap without a seam.
"""
import math

import numpy as np

HEX = {
    "N1": "0E0A12", "N2": "1C1622", "N3": "2E2536", "N4": "463B4F", "N5": "6A5E6E",
    "W1": "3A1F1A", "W2": "5C3324", "L1": "25381F", "M1": "1B1A10", "M2": "36341C", "M3": "5C5A2A",
    "F4": "E0602F", "F5": "F7A13B", "F6": "FFE27A", "A1": "3D2459",
}
C = {k: np.array([int(v[i:i + 2], 16) for i in (0, 2, 4)], np.uint8) for k, v in HEX.items()}
W = 640


def h3(*v):
    """Stable small hash (FNV then a murmur finaliser, so neighbours do not
    correlate into diagonal streaks)."""
    x = 2166136261
    for n in v:
        x = ((x ^ (int(n) & 0xFFFFFFFF)) * 16777619) & 0xFFFFFFFF
    x ^= x >> 16
    x = (x * 0x85EBCA6B) & 0xFFFFFFFF
    x ^= x >> 13
    x = (x * 0xC2B2AE35) & 0xFFFFFFFF
    x ^= x >> 16
    return x


def damp(x, y, seed=0, cw=48, ch=30):
    """Low-frequency 0..1 field, periodic in 640 px: damp patches span
    several bricks instead of single random dark bricks."""
    gx, gy = x / cw, y / ch
    x0, y0 = int(gx), int(gy)
    fx, fy = gx - x0, gy - y0
    n = W // cw if W % cw == 0 else None

    def g(i, j):
        if n:
            i %= n
        return (h3(i, j, seed) % 1000) / 1000.0
    a = g(x0, y0) * (1 - fx) + g(x0 + 1, y0) * fx
    b = g(x0, y0 + 1) * (1 - fx) + g(x0 + 1, y0 + 1) * fx
    return a * (1 - fy) + b * fy


class Canvas:
    def __init__(self, h, opaque_fill=None):
        self.h = h
        self.a = np.zeros((h, W, 4), np.uint8)
        if opaque_fill is not None:
            self.a[..., :3] = C[opaque_fill]
            self.a[..., 3] = 255

    def put(self, x, y, c):
        x %= W
        if 0 <= y < self.h:
            self.a[y, x, :3] = C[c]
            self.a[y, x, 3] = 255

    def clear(self, x, y, fill=None):
        x %= W
        if 0 <= y < self.h:
            if fill is None:
                self.a[y, x] = 0
            else:
                self.a[y, x, :3] = C[fill]
                self.a[y, x, 3] = 255

    def get(self, x, y):
        x %= W
        return self.a[y, x]


def brick_colour(x, y, bw, bh, top_c, body_c, mortar_c, dark_top, dark_body, dark_every=5, seed=0,
                 chip=True):
    """Running-bond brick field: bricks (bw-1) x (bh-1) with a 1 px mortar
    joint below and to the right; the top row of each brick is lit."""
    course = y // bh
    off = (bw // 2) if course % 2 else 0
    bx = (x + off) // bw
    lx = (x + off) % bw
    ly = y % bh
    if ly == bh - 1 or lx == bw - 1:
        return mortar_c
    hv = h3(bx, course, seed)
    dark = hv % dark_every == 0 or damp(x - lx, course * bh, seed) > 0.68
    # chipped corner: a 2 x 2 notch in the top-left of 1 brick in 9
    if chip and hv % 9 == 4 and lx < 2 and ly < 2:
        return mortar_c
    if ly == 0:
        return dark_top if dark else top_c
    return dark_body if dark else body_c


def arcade(cv, centres, r, ring, spring, *, cols, open_fill=None, reveal=3, impost=True, keystone=True,
           voussoirs=17, pier_half=None, top_y=0, bottom=None):
    """Draw a row of round arches.
    centres: x of each opening; r: intrados radius; ring: voussoir depth;
    spring: springing row; cols: dict of colour names (top, body, mortar,
    lit, soffit, dtop, dbody); open_fill: None = transparent opening, or a
    colour name; reveal: dark jamb and soffit band width inside the opening."""
    bottom = cv.h if bottom is None else bottom
    bw, bh = cols.get("bw", 10), cols.get("bh", 5)
    for y in range(top_y, bottom):
        for x in range(W):
            c = None
            # nearest opening (periodic)
            best = None
            for cx in centres:
                dx = ((x - cx + W / 2) % W) - W / 2 + 0.5
                if best is None or abs(dx) < abs(best):
                    best = dx
            dx = best
            dy = spring - y + 0.5
            d = math.hypot(dx, dy) if y <= spring else abs(dx)
            if y <= spring and d < r:
                # inside the arch head: soffit band then opening
                c = cols["soffit"] if d >= r - reveal else "OPEN"
            elif y > spring and abs(dx) < r:
                c = cols["soffit"] if abs(dx) >= r - reveal else "OPEN"
                if impost and y <= spring + 5 and abs(dx) >= r - 3:
                    c = "IMPOST"
            elif y <= spring and d < r + ring:
                # voussoir ring
                th = math.atan2(dy, dx)  # 0 .. pi
                seg = math.pi / voussoirs
                k = int(th // seg)
                frac = (th - k * seg) * d
                depth = d - r
                key = keystone and k == voussoirs // 2
                if frac < 1.0 and not key:
                    c = cols["mortar"]
                elif depth < 2:
                    c = cols["soffit"]
                elif depth >= ring - 2 and math.sin(th) > 0.3:
                    c = cols["lit"]
                else:
                    c = cols["body"] if h3(k, int(dx > 0), 7) % 4 else cols["dbody"]
            elif keystone and y <= spring and d < r + ring + 3 and abs(dx) < (math.pi / voussoirs) * (r + ring) / 2:
                # keystone proud of the extrados
                c = cols["lit"] if d >= r + ring + 1 else cols["body"]
            elif impost and spring < y <= spring + 5 and abs(dx) < r + 4 and abs(dx) >= r - 3:
                c = "IMPOST"
            if c == "IMPOST":
                ly = y - spring
                c = cols["lit"] if ly == 1 else (cols["mortar"] if ly == 5 else cols["body"])
            if c is None:
                c = brick_colour(x, y, bw, bh, cols["top"], cols["body"], cols["mortar"], cols["dtop"],
                                 cols["dbody"], seed=cols.get("seed", 0))
            if c == "OPEN":
                cv.clear(x, y, open_fill)
            else:
                cv.put(x, y, c)


def ragged_top(cv, base, bw=10, bh=5, max_courses=3, seed=3, fill=None):
    """Broken wall top: per brick, 0 to max_courses courses missing, in whole
    bricks (no crumbs)."""
    for course in range((base + max_courses * bh) // bh + 1):
        off = (bw // 2) if course % 2 else 0
        for bx in range(-1, W // bw + 1):
            miss = h3(bx // 2, seed) % (max_courses + 1)
            limit = base + miss * bh
            y0 = course * bh
            if y0 + bh <= limit:
                for y in range(y0, y0 + bh):
                    for x in range(bx * bw - off, bx * bw - off + bw):
                        cv.clear(x, y, fill)
    for y in range(0, base):
        for x in range(W):
            cv.clear(x, y, fill)


def drip(cv, x, y, length, body="M2", edge="M1", lit=None):
    """A mould drip: 2 px body plus a 1 px shadow edge on the right (top
    light), ending in a 4 px wide, 3 px tall drop."""
    for k in range(length):
        cv.put(x, y + k, lit if (lit and k < 2) else body)
        cv.put(x + 1, y + k, body)
        cv.put(x + 2, y + k, edge)
    for k in range(3):
        for dx in range(-1, 3):
            cv.put(x + dx, y + length + k, edge if (dx == 2 or k == 2) else body)


def mould_patch(cv, cx, cy, w, h, body="M2", edge="M1", seed=0, drips=2):
    """A fringe of mould: a flat top where it sits, then 2 px columns hanging
    to lengths that fall off towards the ends (plus a little hash), the
    lowest pixel of each column in the shadow tone; the longest columns
    continue as drips."""
    half = w // 2
    cols = list(range(-half, half, 2))
    lens = []
    for c in cols:
        t = (c + 1) / max(1, half)
        lens.append(max(2, int(h * (1 - t * t)) + h3(cx, c, seed) % 3))
    order = sorted(range(len(cols)), key=lambda k: -lens[k])[:drips]
    for k, c in enumerate(cols):
        L = lens[k] + (6 + h3(cx, c, seed, 5) % 12 if k in order else 0)
        for dx in (0, 1):
            for j in range(L):
                last = j == L - 1
                cv.put(cx + c + dx, cy + j, edge if (last or (dx == 1 and c == cols[-1])) else body)


def chain(cv, x, y0, links, lit="N4", body="N3", shade="N2"):
    """Hanging chain: alternating face-on 3 x 5 rings and edge-on 1 x 4 links."""
    y = y0
    for i in range(links):
        if i % 2 == 0:
            for (dx, dy) in [(0, 0), (1, 0), (2, 0), (0, 1), (2, 1), (0, 2), (2, 2), (0, 3), (2, 3), (0, 4), (1, 4), (2, 4)]:
                c = lit if dy == 0 else (shade if dx == 2 else body)
                cv.put(x - 1 + dx, y + dy, c)
            y += 4
        else:
            for dy in range(4):
                cv.put(x, y + dy, lit if dy == 0 else body)
                cv.put(x + 1, y + dy, shade)
            y += 3
    return y


def lattice_rack(cv, x0, x1, y0, y1, frame="W1", lattice="W1", shade="N2", glass="L1", punt="N2", seed=0):
    """A diamond-lattice wine rack: no horizontal rungs (it must never read as
    a ladder, critic round 2). Posts at both ends, a pitched cap, bottle ends
    (4 x 4 rounded) in every diamond."""
    for y in range(y0, y1):
        for x in range(x0, x1):
            lx, ly = x - x0, y - y0
            post = lx < 3 or lx >= (x1 - x0) - 3
            if post:
                cv.put(x, y, frame if lx not in (2, (x1 - x0) - 1) else shade)
                continue
            u = (lx + ly) % 12
            v = (lx - ly) % 12
            if u in (0, 1) or v in (0, 1):
                cv.put(x, y, lattice)
    # bottle ends in the diamond centres
    for cy in range(y0 + 6, y1 - 3, 6):
        for cx in range(x0 + 3, x1 - 3):
            lx, ly = cx - x0, cy - y0
            if (lx + ly) % 12 == 6 and (lx - ly) % 12 == 6:
                if h3(cx, cy, seed) % 7 == 0:
                    continue  # an empty slot
                for dx in range(-2, 2):
                    for dy in range(-2, 2):
                        if abs(dx + 0.5) + abs(dy + 0.5) <= 2.5:
                            cv.put(cx + dx, cy + dy, punt if (dx in (-1, 0) and dy in (-1, 0)) else glass)
    # pitched cap: a low gable, darker at the eaves, no flat top
    mid = (x0 + x1) // 2
    half = (x1 - x0) // 2
    for x in range(x0 - 1, x1 + 1):
        rise = max(0, (half - abs(x - mid)) // 4)
        for k in range(3):
            cv.put(x, y0 - rise - k, frame if k < 2 else shade)
