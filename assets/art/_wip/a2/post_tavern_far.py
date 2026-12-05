"""Hand clean-up for bg tavern far: removes letter-like barrel marks, adds floorboards, checks seam."""
import sys
from PIL import Image
src, dst = sys.argv[1], sys.argv[2]
im = Image.open(src).convert("RGBA"); p = im.load(); W, H = im.size
def luma(c): return .299*c[0]+.587*c[1]+.114*c[2]
# 1. barrel faces on the lower shelf: flatten bright marks to the face colour
for box in [(162,194,186,211),(189,194,213,211)]:
    x0,y0,x1,y1 = box
    cnt = {}
    for y in range(y0,y1):
        for x in range(x0,x1):
            cnt[p[x,y]] = cnt.get(p[x,y],0)+1
    base = max(cnt.items(), key=lambda kv: kv[1])[0]
    for y in range(y0,y1):
        for x in range(x0,x1):
            if luma(p[x,y]) > luma(base) + 6 and p[x,y][0] > p[x,y][2]:
                p[x,y] = base
# 2. floor band: find first row (from the bottom up) that is not flat
H1=(0x2A,0x14,0x0F,255); W1=(0x3A,0x1F,0x1A,255); N2=(0x1C,0x16,0x22,255); H2=(0x5E,0x2A,0x12,255)
top = H-1
while top > 0:
    row = [p[x,top] for x in range(W)]
    if len(set(row)) > 3: break
    top -= 1
top += 2
# skirting: 2px dark line then planks of 6px with staggered seams
for x in range(W):
    p[x, top] = N2; p[x, top+1] = W1
y = top + 2; k = 0
while y < H:
    for x in range(W):
        for yy in range(y, min(H, y+6)):
            p[x, yy] = H1
        p[x, y] = W1 if (x//2) % 2 == 0 or True else H1
    # seams every 96 px, offset per plank
    off = (k*37) % 96
    for x in range(off, W, 96):
        for yy in range(y, min(H, y+6)):
            p[x, yy] = N2
            if x+1 < W: p[x+1, yy] = N2
    # occasional knot / lighter grain clusters (2x1)
    for x in range((k*53) % 61 + 10, W - 2, 61):
        if y+3 < H:
            p[x, y+3] = W1; p[x+1, y+3] = W1
    y += 6; k += 1
im.save(dst)
print("floor band from y", top)
