"""act1 mid: brown 'wood' pixels isolated on brick were damp stains, not wood.
Turn them into Cellar Mould tones so the stone reads mouldy rather than rusty."""
import sys
from PIL import Image
def H(h): return tuple(int(h[i:i+2], 16) for i in (0, 2, 4)) + (255,)
W1, W2 = H("3A1F1A"), H("5C3324")
STONE = {H("0E0A12"), H("1C1622"), H("2E2536"), H("463B4F")}
SWAP = {W2: H("36341C"), W1: H("1B1A10")}
im = Image.open(sys.argv[1]).convert("RGBA"); p = im.load(); src = im.copy().load()
w, h = im.size; R = 5; n = 0
TOP = int(sys.argv[3]) if len(sys.argv) > 3 else 0  # rows above this hold no wooden props
for y in range(h):
    for x in range(w):
        c = src[x, y]
        if c not in SWAP:
            continue
        stone = wood = 0
        for yy in range(max(0, y - R), min(h, y + R + 1)):
            for xx in range(max(0, x - R), min(w, x + R + 1)):
                d = src[xx, yy]
                if d in STONE: stone += 1
                elif d in SWAP: wood += 1
        if y < TOP or stone > 1.2 * wood:
            p[x, y] = SWAP[c]; n += 1
im.save(sys.argv[2]); print("converted", n)
