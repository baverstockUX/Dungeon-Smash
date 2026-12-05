"""Crops, keys and pixelises the tavern cast lineup into 96 x 96 portraits.
Eyes land on rows 36 to 40 (art bible 5.1); master palette plus Hearthlight
(Ysolde: master plus Velvet V3 and V4 only, art bible 5.3). Binary alpha,
Ink outline on the silhouette except where the bust is cut by the frame bottom.
usage: portraits.py SHEET_JPG OUT_DIR
"""
import colorsys, os, sys
from PIL import Image
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../../tools/asset-pipeline"))
import pixelize as px
import envpix as ep

# id: (cell box, face centre x, eye y, crop size)
CAST = {
    "mara":   ((0, 0, 341, 288),     190, 92, 238),
    "tobin":  ((341, 0, 683, 288),   530, 86, 238),
    "brenna": ((683, 0, 1024, 288),  855, 79, 232),
    "ysolde": ((0, 288, 341, 576),   198, 376, 240),
    "pip":    ((341, 288, 683, 576), 515, 381, 238),
    "hal":    ((683, 288, 1024, 576), 852, 381, 262),
}
EYE_ROW = 38
MODE = os.environ.get("PMODE", "box")
INK = (0x0E, 0x0A, 0x12, 255)

def is_green(c):
    r, g, b = c[:3]
    return g > 140 and g - max(r, b) > 60

def build(sheet, pid):
    cell, fx, ey, S = CAST[pid]
    top = round(ey - EYE_ROW / 96 * S)
    left = round(fx - S / 2)
    src = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    sp = sheet.load(); dp = src.load()
    for y in range(S):
        for x in range(S):
            gx, gy = left + x, top + y
            if cell[0] <= gx < cell[2] and cell[1] <= gy < cell[3]:
                c = sp[gx, gy]
                if not is_green(c):
                    dp[x, y] = c + (255,)
    # skin and cloth come from the master ramps; Hearthlight only for its dark warm
    # shadows and its bright firelight rim (H3 and H4 turned skin into orange blotches)
    hearth = [(0x2A, 0x14, 0x0F), (0x5E, 0x2A, 0x12), (0xFF, 0xB5, 0x4D), (0xFF, 0xE8, 0xB0)]
    if pid == "ysolde":
        pal = px.palette(None) + [(0x63, 0x1C, 0x55), (0x8E, 0x2C, 0x6E)]
    else:
        pal = px.palette(None) + hearth
    # per-character exclusions: Flame F4 made blotchy cheeks (only Hal's lantern needs it);
    # Blood and Ember red turned Brenna's auburn hair pink (it should match her brother's)
    drop = {(0xE0, 0x60, 0x2F)} if pid != "hal" else set()
    if pid == "ysolde":
        # her hood lining is the Croupier hint: Velvet V3 and V4, not the master reds
        drop |= {(0x4A, 0x14, 0x20), (0x7A, 0x1F, 0x2B), (0xB3, 0x32, 0x2F)}
    if pid == "brenna":
        drop |= {(0x7A, 0x1F, 0x2B), (0xB3, 0x32, 0x2F)}
    pal = [c for c in pal if c not in drop]
    if MODE == "box":
        a = src.split()[3].resize((96, 96), Image.BOX)
        black = Image.new("RGB", src.size)
        rgb = Image.composite(src.convert("RGB"), black, src.split()[3]).resize((96, 96), Image.BOX)
        small = Image.new("RGBA", (96, 96), (0, 0, 0, 0))
        ap, rp, op = a.load(), rgb.load(), small.load()
        cache = {}
        for y in range(96):
            for x in range(96):
                al = ap[x, y]
                if al >= 128:
                    c = tuple(min(255, int(v * 255 / al)) for v in rp[x, y])
                    n = px.nearest(c, pal, cache)
                    if pid == "ysolde":
                        hh, ss, vv = colorsys.rgb_to_hsv(*[t / 255 for t in c])
                        if (hh * 360 > 325 or hh * 360 < 8) and ss > 0.5 and vv > 0.14:
                            n = (0x8E, 0x2C, 0x6E) if vv > 0.34 else (0x63, 0x1C, 0x55)
                    op[x, y] = n + (255,)
    else:
        q = px.quantise(src, pal, True)
        small = px.mode_downscale(q, 96, 96)
    p = small.load()
    # despill: pixels next to transparency that came out green-ish get Ink
    solid = [[p[x, y][3] > 0 for x in range(96)] for y in range(96)]
    for y in range(96):
        for x in range(96):
            if not solid[y][x]:
                continue
            for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if ny >= 96:
                    continue  # the frame bottom cuts the bust: no outline there
                if not (0 <= nx < 96 and 0 <= ny) or not solid[ny][nx]:
                    p[x, y] = INK
                    break
    ep.orphans(small, 1)
    # orphans() may copy a neighbour into a transparent-adjacent slot; keep alpha binary
    for y in range(96):
        for x in range(96):
            c = p[x, y]
            p[x, y] = c[:3] + (255,) if c[3] else (0, 0, 0, 0)
    return small

sheet = Image.open(sys.argv[1]).convert("RGB")
os.makedirs(sys.argv[2], exist_ok=True)
for pid in CAST:
    im = build(sheet, pid)
    im.save(os.path.join(sys.argv[2], pid + ".png"))
    print(pid, "ok")
