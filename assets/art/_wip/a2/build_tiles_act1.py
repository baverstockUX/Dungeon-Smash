"""Builds assets/art/tiles/act1/tiles.png (128 x 48, 16 x 16 cells) per the build brief:
row 0: 8 top-surface variants (mossy lit lip), row 1: 8 interior fills,
row 2: one-way platform left, middle, right, floor spikes, 4 decorations
(bottles, candle, cobweb, crate; the decorations come from the AI prop sheet).
Stone and planks are drawn here so every edge tiles exactly (running bond, 16 x 8 bricks).
usage: build_tiles_act1.py PROPS_JPG OUT_PNG
"""
import os, sys, random
from collections import deque
from PIL import Image
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../../tools/asset-pipeline"))
import pixelize as px

def H(h): return tuple(int(h[i:i+2], 16) for i in (0, 2, 4)) + (255,)
N1, N2, N3, N4, N5, N6, N7 = map(H, ["0E0A12", "1C1622", "2E2536", "463B4F", "6A5E6E", "988C94", "CBBFB8"])
W1, W2, W3, W4, W5 = map(H, ["3A1F1A", "5C3324", "85502F", "B07444", "D9A066"])
M1, M2, M3, M4, M5, M6 = map(H, ["1B1A10", "36341C", "5C5A2A", "8A8638", "B8B254", "DCD98E"])
F3, F4 = H("B3322F"), H("E0602F")
CLEAR = (0, 0, 0, 0)

sheet = Image.new("RGBA", (128, 48), CLEAR)
P = sheet.load()

def put(cx, cy, x, y, c):
    if 0 <= x < 16 and 0 <= y < 16:
        P[cx * 16 + x, cy * 16 + y] = c

def get(cx, cy, x, y):
    return P[cx * 16 + x, cy * 16 + y]

def brick_fill(cx, cy, rng, y_from=0, variant=0):
    """Running bond, 16 x 8 bricks: course at y 0-7 has its joint at x 0, course at y 8-15 at x 8.
    Mortar is N2 on the brick's top row and left column; faces N4 with N5 top light, N3 underside."""
    for y in range(y_from, 16):
        course = y // 8
        ly = y % 8
        jx = 0 if course == 0 else 8
        for x in range(16):
            lx = (x - jx) % 16
            # gameplay layer: brighter than any background brick (backgrounds cap at Dusk N4)
            if ly == 0 or lx == 0:
                c = N2
            elif ly == 1:
                c = N6
            elif ly == 7:
                c = N3
            else:
                c = N5
            if lx == 15 and 1 < ly < 7:
                c = N4  # side shadow towards the next joint
            put(cx, cy, x, y, c)
    # pits: 2 px N3 clusters inside faces, seeded per tile so variants differ
    for course, jx in ((0, 0), (1, 8)):
        y0 = course * 8
        for _ in range(2):
            lx = rng.randint(3, 12); ly = rng.randint(3, 5)
            if y0 + ly < max(y_from, 3):
                continue
            x = (jx + lx) % 16
            put(cx, cy, x, y0 + ly, N4)
            if rng.random() < 0.5:
                put(cx, cy, (x + 1) % 16, y0 + ly, N4)
            else:
                put(cx, cy, x, y0 + ly + 1, N4)
    # light clusters (2 px) on the top-left of each face
    for course, jx in ((0, 0), (1, 8)):
        y0 = course * 8
        if y0 + 1 < y_from:
            continue
        hx = (jx + 2) % 16
        put(cx, cy, hx, y0 + 1, N7); put(cx, cy, (hx + 1) % 16, y0 + 1, N7)

def crack(cx, cy, pts, col=N2):
    for x, y in pts:
        put(cx, cy, x, y, col)

def mould_patch(cx, cy, x, y, shape):
    for dx, dy, c in shape:
        put(cx, cy, x + dx, y + dy, c)

PATCH = [(0, 0, M3), (1, 0, M3), (0, 1, M2), (1, 1, M3), (2, 1, M2), (1, 2, M2)]

# ---- row 1: interior fills -------------------------------------------------
fills = [
    [],                                              # plain
    [("crack", [(5, 3), (6, 4), (6, 5), (7, 6)])],   # hairline crack
    [("mould", (10, 10))],                           # damp mould patch
    [("chip", (6, 9))],                              # chipped face
    [("split", None)],                               # upper brick split in two halves
    [("crack", [(12, 10), (11, 11), (11, 12), (10, 13)]), ("mould", (3, 3))],
    [("mark", None)],                                # smith's hammer mark (Hal's sign)
    [("hole", None)],                                # a chunk missing from the upper brick
]
for i, mods in enumerate(fills):
    rng = random.Random(i)
    brick_fill(i, 1, rng)
    for kind, arg in mods:
        if kind == "crack":
            crack(i, 1, arg)
        elif kind == "mould":
            mould_patch(i, 1, arg[0], arg[1], PATCH)
        elif kind == "chip":
            x, y = arg
            for dx, dy in ((0, 0), (1, 0), (0, 1)):
                put(i, 1, x + dx, y + dy, N3)
            put(i, 1, x + 1, y + 1, N2)
        elif kind == "split":
            for y in range(1, 8):
                put(i, 1, 8, y, N2)
            put(i, 1, 9, 1, N6)
            for y in range(2, 7):
                put(i, 1, 7, y, N4)
        elif kind == "mark":
            # a tiny hammer glyph cut into the lower brick (a smith's mark): head and haft
            for x in range(3, 7):
                put(i, 1, x, 10, N2)
            for x in range(3, 7):
                put(i, 1, x, 11, N2)
            for y in range(12, 15):
                put(i, 1, 4, y, N2)
            put(i, 1, 7, 10, N6)
        elif kind == "hole":
            for x, y in ((9, 2), (10, 2), (11, 2), (8, 3), (9, 3), (10, 3), (11, 3), (12, 3), (8, 4), (9, 4), (10, 4), (11, 4), (9, 5), (10, 5)):
                put(i, 1, x, y, N2)
            for x, y in ((9, 3), (10, 3), (10, 4)):
                put(i, 1, x, y, N1)
            for x, y in ((8, 5), (11, 5), (12, 4)):
                put(i, 1, x, y, N3)
            put(i, 1, 9, 6, N6); put(i, 1, 10, 6, N6)  # lit lower lip of the hole

# ---- row 0: top surfaces -----------------------------------------------------
# rows 0-1 lit lip (M5, M4), rows 2-7 a short brick course with moss creeping down,
# rows 8-15 the joint-at-8 course, so a fill tile (joint at 0 on top) stacks below.
drips = [
    [(3, 2), (3, 3), (9, 2)],
    [(5, 2), (5, 3), (5, 4), (12, 2)],
    [(2, 2), (8, 2), (8, 3), (13, 2), (13, 3)],
    [(6, 2), (11, 2), (11, 3), (11, 4)],
    [(4, 2), (4, 3), (10, 2)],
    [(2, 2), (7, 2), (7, 3), (7, 4), (7, 5)],
    [(9, 2), (9, 3), (3, 2)],
    [(12, 2), (12, 3), (5, 2), (6, 2)],
]
tufts = [[4, 10], [6], [3, 12], [8], [5, 11], [2, 9], [7, 13], [10]]
for i in range(8):
    rng = random.Random(100 + i)
    brick_fill(i, 0, rng)
    for x in range(16):
        put(i, 0, x, 0, M5)
        put(i, 0, x, 1, M4)
        put(i, 0, x, 2, M3)   # moss underside, continuous at the edges
    for x in tufts[i]:
        put(i, 0, x, 0, M6); put(i, 0, x + 1, 0, M6)
    for x, y in drips[i]:
        put(i, 0, x, y + 1, M3 if y < 3 else M2)
        put(i, 0, x, y + 2, M2) if y + 2 < 8 else None
    # first course under the lip: shift the brick top light to row 3
    for x in range(16):
        if get(i, 0, x, 3) in (N2,):
            pass
    if i in (2, 5):
        mould_patch(i, 0, 10 if i == 2 else 3, 10, PATCH)
    if i == 3:
        crack(i, 0, [(12, 9), (12, 10), (11, 11)])
    if i == 6:
        crack(i, 0, [(4, 12), (5, 13), (5, 14)])

# ---- row 2: one-way platform (6 px planks with the same lit lip) ---------------
def plank(cx, x0, x1, end=None):
    for x in range(x0, x1):
        put(cx, 2, x, 0, M5)
        put(cx, 2, x, 1, W4)
        put(cx, 2, x, 2, W3)
        put(cx, 2, x, 3, W3)
        put(cx, 2, x, 4, W2)
        put(cx, 2, x, 5, W1)
for cx in (0, 1, 2):
    plank(cx, 0, 16)
# grain and joints
for cx, joints in ((0, [9]), (1, [7]), (2, [5])):
    for jx in joints:
        for y in range(1, 6):
            put(cx, 2, jx, y, W1)
    for gx in range(2, 14, 5):
        put(cx, 2, (gx + cx * 3) % 16, 3, W2); put(cx, 2, (gx + cx * 3 + 1) % 16, 3, W2)
# nails
for cx, nx in ((0, 4), (1, 3), (1, 12), (2, 11)):
    put(cx, 2, nx, 2, N6)
# rounded outer ends and iron brackets below
for y in range(0, 6):
    put(0, 2, 0, y, CLEAR)
put(0, 2, 1, 0, CLEAR); put(0, 2, 1, 5, CLEAR)
put(0, 2, 1, 1, W3); put(0, 2, 1, 4, W1)
for y in range(0, 6):
    put(2, 2, 15, y, CLEAR)
put(2, 2, 14, 0, CLEAR); put(2, 2, 14, 5, CLEAR)
put(2, 2, 14, 1, W3); put(2, 2, 14, 4, W1)
for cx, bx in ((0, 3), (2, 11)):
    # small iron bracket: vertical strap and diagonal brace
    for y in range(6, 11):
        put(cx, 2, bx, y, N3)
        put(cx, 2, bx + 1, y, N5 if y == 6 else N4)
    for k in range(4):
        put(cx, 2, bx + 2 + k if cx == 0 else bx - 1 - k, 6 + k, N3)

# ---- floor spikes (hazard: Ember red rim, jagged tips) -------------------------
cx = 3
for x in range(16):
    put(cx, 2, x, 13, N4); put(cx, 2, x, 14, N3); put(cx, 2, x, 15, N2)
for sc in (2, 7, 12):
    for y in range(3, 13):
        half = min((y - 3) // 3, 2)   # 1, 3, 5 px wide from tip to base
        for x in range(sc - half, sc + half + 1):
            edge = x in (sc - half, sc + half)
            if y < 5:
                c = F3
            elif edge:
                c = F3
            else:
                c = N6 if x < sc or (x == sc and y < 9) else N5
            put(cx, 2, x, y, c)
    put(cx, 2, sc, 2, F4)        # glinting tip
    put(cx, 2, sc - 1, 7, N7)    # top-light highlight on the lit flank
# Ink outline around the spikes (a hazard on the gameplay layer must read at a glance)
pts = [(x, y) for y in range(2, 13) for x in range(16) if get(cx, 2, x, y)[3] and get(cx, 2, x, y) != N1]
for x, y in pts:
    for nx, ny in ((x + 1, y), (x - 1, y), (x, y - 1)):
        if 0 <= nx < 16 and 0 <= ny < 16 and not get(cx, 2, nx, ny)[3]:
            put(cx, 2, nx, ny, N1)
# ---- decorations from the AI prop sheet -----------------------------------------
props = Image.open(sys.argv[1]).convert("RGB")
boxes = {"bottles": (18, 233, 124, 344), "candle": (146, 256, 235, 344),
         "cobweb": (259, 233, 356, 341), "crate": (382, 241, 484, 344)}
pal = px.palette("M")

def keyed(box):
    im = props.crop(box).convert("RGBA")
    w, h = im.size; p = im.load()
    seen = set(); q = deque()
    for x in range(w):
        q.append((x, 0)); q.append((x, h - 1))
    for y in range(h):
        q.append((0, y)); q.append((w - 1, y))
    while q:
        x, y = q.popleft()
        if (x, y) in seen or not (0 <= x < w and 0 <= y < h):
            continue
        seen.add((x, y))
        if min(p[x, y][:3]) > 222:
            p[x, y] = (0, 0, 0, 0)
            q.extend(((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)))
    return im

def shrink(im, tw, th, presence=0.4):
    """Majority colour of the opaque pixels; opaque when at least `presence` of the block is."""
    q = px.quantise(im.copy(), pal, True)
    w, h = q.size; p = q.load()
    out = Image.new("RGBA", (tw, th), CLEAR); op = out.load()
    for y in range(th):
        for x in range(tw):
            xs, xe = int(x * w / tw), max(int(x * w / tw) + 1, int((x + 1) * w / tw))
            ys, ye = int(y * h / th), max(int(y * h / th) + 1, int((y + 1) * h / th))
            cnt = {}; n = 0; o = 0
            for yy in range(ys, ye):
                for xx in range(xs, xe):
                    n += 1
                    if p[xx, yy][3]:
                        o += 1; cnt[p[xx, yy]] = cnt.get(p[xx, yy], 0) + 1
            if cnt and o >= n * presence:
                op[x, y] = max(cnt.items(), key=lambda kv: kv[1])[0]
    return out

def ink_outline(im):
    w, h = im.size; p = im.load()
    solid = [[p[x, y][3] > 0 for x in range(w)] for y in range(h)]
    for y in range(h):
        for x in range(w):
            if not solid[y][x]:
                continue
            for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if not (0 <= nx < w and 0 <= ny < h) or not solid[ny][nx]:
                    p[x, y] = N1
                    break

specs = {"bottles": (15, 14, 0.45), "candle": (13, 13, 0.4), "cobweb": (14, 14, 0.12), "crate": (14, 13, 0.45)}
def candle_cell():
    c = Image.new("RGBA", (16, 16), CLEAR); p = c.load()
    F5, F6 = H("F7A13B"), H("FFE27A")
    rows = {14: (3, 12, N4), 15: (4, 11, N3)}
    for y, (a, b, col) in rows.items():
        for x in range(a, b + 1):
            p[x, y] = col
    for x in range(4, 12):
        p[x, 14] = N5 if x < 8 else N4
    for y in range(7, 14):
        for x in range(6, 10):
            p[x, y] = N7 if x < 8 else N6
    p[10, 12] = N7; p[10, 13] = N6; p[5, 11] = N7; p[5, 12] = N7; p[5, 13] = N6  # wax drips
    p[7, 6] = N1  # wick
    for x, y, col in ((7, 2, F4), (7, 3, F5), (8, 3, F4), (6, 4, F4), (7, 4, F6), (8, 4, F5), (7, 5, F6), (6, 5, F5), (8, 5, F5)):
        p[x, y] = col
    ink_outline_keep(c, keep={F4, F5, F6})
    return c

def ink_outline_keep(im, keep):
    """Ink outline drawn outside the shape (art bible 8.2), except around emissive flame pixels."""
    w, h = im.size; p = im.load()
    pts = [(x, y) for y in range(h) for x in range(w) if p[x, y][3] and p[x, y] not in keep]
    for x, y in pts:
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < w and 0 <= ny < h and not p[nx, ny][3]:
                p[nx, ny] = N1

for k, name in enumerate(["bottles", "candle", "cobweb", "crate"]):
    tw, th, pres = specs[name]
    if name == "candle":
        cell = candle_cell()
        sheet.paste(cell, ((4 + k) * 16, 32), cell)
        continue
    im = keyed(boxes[name])
    bb = im.getbbox(); im = im.crop(bb)
    s = min(tw / im.width, th / im.height)
    small = shrink(im, max(1, round(im.width * s)), max(1, round(im.height * s)), pres)
    if name == "cobweb":
        sp = small.load()
        for y in range(small.height):
            for x in range(small.width):
                c = sp[x, y]
                if c[3] and px.lin(c) and sum(c[:3]) > 330:
                    sp[x, y] = N7 if (x + y) % 3 else N6
                elif c[3]:
                    sp[x, y] = W2  # the bracket post
    else:
        if name == "crate":
            sp = small.load()
            swap = {M1: W1, M2: W2, M3: W3, M4: W3}
            for y in range(small.height):
                for x in range(small.width):
                    if sp[x, y] in swap:
                        sp[x, y] = swap[sp[x, y]]
        ink_outline(small)
    if name == "candle":
        # make sure the flame core is emissive Spark over Flame
        sp = small.load()
        for y in range(small.height):
            for x in range(small.width):
                c = sp[x, y]
                if c[3] and c[:3] in ((0xF7, 0xA1, 0x3B), (0xFF, 0xE2, 0x7A), (0xE0, 0x60, 0x2F)):
                    pass
    cell = Image.new("RGBA", (16, 16), CLEAR)
    ox = (16 - small.width) // 2
    oy = 0 if name == "cobweb" else 16 - small.height
    cell.paste(small, (ox, oy), small)
    sheet.paste(cell, ((4 + k) * 16, 32), cell)

sheet.save(sys.argv[2])
print("wrote", sys.argv[2], sheet.size)
