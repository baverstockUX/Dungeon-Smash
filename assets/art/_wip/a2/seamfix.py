"""Make a layer tile horizontally: the last N columns blend (2x2 ordered checker, art bible 6)
into a mirror of the first N columns, so column W-1 meets column 0 without a step."""
import sys
from PIL import Image
src, dst = sys.argv[1], sys.argv[2]; N = int(sys.argv[3]) if len(sys.argv) > 3 else 32
im = Image.open(src).convert("RGBA"); p = im.load(); W, H = im.size
orig = im.copy().load()
bayer = [[0.125, 0.625], [0.875, 0.375]]
for k in range(1, N + 1):
    x = W - k
    t = 1 - (k - 1) / N  # 1 at the edge, ~0 at N columns in
    for y in range(H):
        if t > bayer[y % 2][x % 2]:
            p[x, y] = orig[k - 1, y]
im.save(dst)
