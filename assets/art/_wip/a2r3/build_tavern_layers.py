#!/usr/bin/env python3
"""Round 3 tavern far (night road) and mid (the 1.25 foreground), at 1:1.

far: drawn at 1:1, recomposed for the window apertures (critic round 2):
     the layer is only ever seen through the two small windows of near.png
     (glass at x 42-85 and 548-592, y 83-120 on screen), so every story
     element sits in rows 84 to 120: sky with flat cloud shapes, a treeline,
     a dry-stone field wall, the road with puddles, two lantern posts placed
     behind the windows at camera 0 (x 60 and 566) and the signpost at 445.
     Below row 130 nobody sees it: plain mud with one puddle band, no repeat.
     Cap N4 except the lantern flames (Hearthlight).
mid: round 2 silhouettes kept (beam, braces); the three cloned lanterns are
     replaced by three different ones (tall six-sided on a long chain, squat
     round on a short chain, peaked cage at mid length) and the ragged herb
     bundles by drawn bundles (stems tied with a band, leaves in 2 px pairs).
"""
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", "..", ".."))
sys.path.insert(0, HERE)
import vault as v  # noqa: E402

v.HEX.update({"C1": "142033", "C2": "1F3550", "C3": "2F5470", "H2": "5E2A12", "H3": "A84A18", "H4": "E07B23",
              "H5": "FFB54D", "H6": "FFE8B0", "L1": "25381F"})
v.C.update({k: np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], np.uint8) for k, h in v.HEX.items()})
OUT = os.path.join(HERE, "out")


def far():
    cv = v.Canvas(360, opaque_fill="C1")
    W = 640
    # clouds: three large flat shapes, stepped edges in 2 px runs, 2 x 2
    # checker along their lower edge (bible 6 allows it on sky)
    for (cx, cy, rw, rh) in ((90, 40, 70, 12), (330, 24, 90, 10), (520, 56, 60, 9)):
        for y in range(cy - rh, cy + rh):
            t = (y - (cy - rh)) / (2 * rh)
            half = int(rw * (1 - (2 * t - 1) ** 2) ** 0.5) // 2 * 2
            for x in range(cx - half, cx + half):
                if y >= cy + rh - 2:
                    if (x // 2 + y // 2) % 2 == 0:
                        cv.put(x, y, "C2")
                else:
                    cv.put(x, y, "C2")
    # treeline: rounded crowns and a few firs, periodic; rows ~86 to 104
    base = 104
    for x in range(W):
        h = 0
        for (px, r) in ((20, 9), (48, 7), (75, 11), (110, 8), (150, 10), (190, 7), (232, 12), (270, 8),
                        (305, 9), (350, 11), (395, 7), (430, 10), (470, 8), (512, 12), (556, 9), (600, 10), (630, 7)):
            d = ((x - px + W / 2) % W) - W / 2
            if abs(d) < r:
                h = max(h, int((r * r - d * d) ** 0.5) // 2 * 2 + 4)
        for (px, hh) in ((132, 20), (292, 18), (452, 22), (584, 17)):
            d = abs(((x - px + W / 2) % W) - W / 2)
            if d < hh // 3:
                h = max(h, hh - (d * 3 // 2) // 2 * 2)
        h = int(h)
        for y in range(base - h, base):
            cv.put(x, y, "N2" if y < base - h + 2 else "N1")
    # dry-stone field wall, rows 104 to 113: stones with a lit top row
    for y in range(104, 114):
        for x in range(W):
            cv.put(x, y, v.brick_colour(x, y - 104, 8, 5, "N4", "N3", "N2", "N3", "N2", seed=21, chip=False))
    for x in range(W):
        cv.put(x, 113, "N2")
    # road: mud, ruts, puddles reflecting the sky
    for y in range(114, 360):
        for x in range(W):
            cv.put(x, y, "N2" if y < 124 or (y // 3 + x // 40) % 7 else "N1")
    for y in (118, 126):
        for x in range(W):
            if (x // 24) % 3:
                cv.put(x, y, "N1"); cv.put(x, y + 1, "N1")
    for (cx, cy, rw) in ((40, 121, 26), (210, 128, 34), (380, 120, 20), (500, 127, 30), (610, 122, 18)):
        for y in range(cy - 2, cy + 2):
            half = rw // 2 - abs(y - cy + 0.5) * 3
            for x in range(int(cx - half), int(cx + half)):
                cv.put(x, y, "C2" if y > cy - 2 else "N3")
    # verge tufts (Moss dark) in 2 px pairs along the wall foot
    for x in range(4, W, 23):
        for k in range(2):
            cv.put(x + k, 114, "L1"); cv.put(x + k, 115, "L1")
        cv.put(x + 1, 113, "L1")

    def lamp_post(x, top):
        for y in range(top, 118):
            cv.put(x, y, "W1"); cv.put(x + 1, y, "W1"); cv.put(x + 2, y, "N2")
        for k in range(8):
            cv.put(x + k, top, "W1"); cv.put(x + k, top + 1, "N2")
        # lantern: cap, frame, 2 x 3 flame (H5 with H6 core), base
        lx = x + 6
        for k in range(1, 3):
            cv.put(lx + 1, top + 1 + k, "N2")
        rows = [(".NN.", 0), ("NNNN", 1), ("NabN", 2), ("NbaN", 3), ("NbbN", 4), ("NNNN", 5)]
        for s, j in rows:
            for i, ch in enumerate(s):
                c = {"N": "N3", "a": "H6", "b": "H5", ".": None}[ch]
                if c:
                    cv.put(lx - 1 + i, top + 4 + j, c)

    lamp_post(54, 84)
    lamp_post(560, 86)
    # signpost at 445: post and two arms pointing along the road
    x = 445
    for y in range(88, 118):
        cv.put(x, y, "W1"); cv.put(x + 1, y, "N2")
    for (y0, d) in ((90, 1), (96, -1)):
        for k in range(10):
            xx = x + (1 + k if d > 0 else -k)
            cv.put(xx, y0, "N3"); cv.put(xx, y0 + 1, "W1"); cv.put(xx, y0 + 2, "W1")
        tip = x + 11 if d > 0 else x - 10
        cv.put(tip, y0 + 1, "W1")
    return Image.fromarray(cv.a, "RGBA").convert("RGB")


def _put(a, xx, yy, c):
    if 0 <= xx < a.shape[1] and 0 <= yy < a.shape[0]:
        a[yy, xx, :3] = v.C[c]
        a[yy, xx, 3] = 255


def _chain(a, x, y, n):
    for i in range(n):
        if i % 2 == 0:
            for (dx, dy) in ((0, 0), (1, 0), (2, 0), (0, 1), (2, 1), (0, 2), (2, 2), (0, 3), (1, 3), (2, 3)):
                _put(a, x - 1 + dx, y + dy, "N1")
            _put(a, x - 1, y, "N2")
            y += 4
        else:
            for dy in range(3):
                _put(a, x, y + dy, "N1")
            y += 2
    return y


def _trap(a, cx, y0, rows, w0, w1, c="N1", lit="N2"):
    """Trapezoid rows from width w0 to w1 (even widths), the top row lit."""
    for j in range(rows):
        w = int(round(w0 + (w1 - w0) * j / max(1, rows - 1))) // 2 * 2
        for x in range(cx - w // 2, cx + w // 2):
            _put(a, x, y0 + j, lit if j == 0 else c)
        if j:
            _put(a, cx - w // 2, y0 + j, lit)


def _flame(a, cx, y0, h):
    """Glass glow: H4 rim, H5 body, H6 core (2 px wide)."""
    for j in range(h):
        for x in range(cx - 4, cx + 4):
            _put(a, x, y0 + j, "H4" if (x in (cx - 4, cx + 3) or j in (0, h - 1)) else "H5")
    for j in range(h // 3, h - h // 3):
        _put(a, cx - 1, y0 + j, "H6"); _put(a, cx, y0 + j, "H6")


def lantern(a, x, y_chain, chain_len, kind):
    """Foreground lanterns (Ink and Soot silhouettes, Hearthlight glass),
    three different shapes so the row never reads as one clone."""
    y = _chain(a, x, y_chain, chain_len)
    if kind == "tall":  # six-sided: ring, roof, glazed body with mullions, base, finial
        _trap(a, x, y, 3, 4, 4); y += 3
        _trap(a, x, y, 6, 6, 18); y += 6
        for j in range(18):
            for xx in range(x - 7, x + 7):
                _put(a, xx, y + j, "N1")
        _flame(a, x, y + 2, 14)
        for j in range(18):
            _put(a, x - 4, y + j, "N1"); _put(a, x + 3, y + j, "N1")
        for xx in range(x - 7, x + 7):
            _put(a, xx, y + 9, "N1")
        y += 18
        _trap(a, x, y, 4, 16, 8); y += 4
        _trap(a, x, y, 3, 2, 2)
    elif kind == "round":  # globe in a cage, short and squat
        _trap(a, x, y, 3, 8, 12); y += 3
        r = 9
        for j in range(-r, r + 1):
            for i in range(-r, r + 1):
                if i * i + j * j <= r * r:
                    edge = i * i + j * j > (r - 2) * (r - 2)
                    band = abs(j) <= 0 or abs(i) <= 0
                    c = "N1" if (edge or band) else ("H6" if i * i + j * j < 6 else ("H5" if i * i + j * j < 30 else "H4"))
                    _put(a, x + i, y + r + j, c)
        y += 2 * r + 1
        _trap(a, x, y, 3, 10, 6)
    else:  # peaked cage with a candle inside
        _trap(a, x, y, 8, 2, 18); y += 8
        for j in range(16):
            for xx in range(x - 7, x + 7):
                bar = xx in (x - 7, x - 6, x - 1, x, x + 5, x + 6)
                if bar:
                    _put(a, xx, y + j, "N1")
        for j in range(9, 16):  # candle
            _put(a, x - 2, y + j, "N2"); _put(a, x + 1, y + j, "N2")
            _put(a, x - 3, y + j, "N2"); _put(a, x + 2, y + j, "N2")
        for j in range(3, 9):  # flame
            for xx in (x - 3, x - 2, x + 1, x + 2):
                _put(a, xx, y + j, "H5" if 4 <= j <= 7 else "H4")
        _put(a, x - 2, y + 5, "H6"); _put(a, x + 1, y + 5, "H6"); _put(a, x - 2, y + 6, "H6"); _put(a, x + 1, y + 6, "H6")
        y += 16
        _trap(a, x, y, 2, 18, 18)


def herbs(a, x, y_top, length, spread):
    """A drying bundle, upside down: cord, a tied band, then a solid Ink
    teardrop of leaves whose edge throws out 2 px leaf tips every 3 rows on
    alternating sides; the top pixel of each tip is Soot (top light)."""
    for yy in range(y_top, y_top + 5):
        _put(a, x, yy, "N1")
    for k in range(-2, 3):
        _put(a, x + k, y_top + 5, "N2"); _put(a, x + k, y_top + 6, "N1")
    y0 = y_top + 7
    for j in range(length):
        t = j / length
        half = int(round(spread * 2 * (min(1.0, t / 0.55) ** 0.7) * (1 - max(0.0, (t - 0.55) / 0.45) ** 1.6))) + 1
        for xx in range(x - half, x + half + 1):
            _put(a, xx, y0 + j, "N1")
        if j % 3 == 0 and 2 < j < length - 3:
            side = 1 if (j // 3) % 2 else -1
            ex = x + side * (half + 1)
            for k in range(2):
                _put(a, ex + side * k, y0 + j, "N2" if k == 0 else "N1")
                _put(a, ex + side * k, y0 + j + 1, "N1")
    # stem ends poking out of the tip
    for k in (-1, 1):
        _put(a, x + k, y0 + length, "N1"); _put(a, x + k, y0 + length + 1, "N1")


def mid():
    src = np.array(Image.open(os.path.join(ROOT, "assets/art/backgrounds/tavern/mid.png")).convert("RGBA"))
    a = src.copy()
    # clear everything below the beam (rows 16+) except the corner braces
    # (x < 60 and x > 580), then redraw lanterns and herbs
    a[17:, 60:580] = 0
    lantern(a, 158, 17, 9, "tall")
    lantern(a, 320, 17, 5, "round")
    lantern(a, 482, 17, 13, "cage")
    herbs(a, 88, 17, 46, 5)
    herbs(a, 238, 17, 30, 4)
    herbs(a, 410, 17, 38, 5)
    # the herb bundle hanging from the right brace in round 2 stays, cleaned:
    # drop single pixels left over from the painting
    from scipy import ndimage
    comp, n = ndimage.label(a[..., 3] > 0)
    sizes = ndimage.sum(np.ones(comp.shape), comp, index=np.arange(1, n + 1))
    for ci in np.nonzero(sizes < 8)[0] + 1:
        a[comp == ci] = 0
    return Image.fromarray(a, "RGBA")


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    far().save(os.path.join(OUT, "tavern_far.png"))
    mid().save(os.path.join(OUT, "tavern_mid.png"))
    print("ok")
