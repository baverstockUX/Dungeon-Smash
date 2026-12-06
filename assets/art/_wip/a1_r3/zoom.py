#!/usr/bin/env python3
"""zoom.py OUT SCALE FILE NFRAMES IDX[,IDX] [pad]: crop frames to their bbox union, on Umbra, scaled."""
import sys
from PIL import Image
BG = (0x2E, 0x25, 0x36, 255)
out, s, p, n, idx = sys.argv[1], int(sys.argv[2]), sys.argv[3], int(sys.argv[4]), [int(k) for k in sys.argv[5].split(",")]
pad = int(sys.argv[6]) if len(sys.argv) > 6 else 2
im = Image.open(p).convert("RGBA"); cw = im.width // n
fr = [im.crop((i * cw, 0, (i + 1) * cw, im.height)) for i in idx]
bb = [f.getbbox() for f in fr]
x0 = max(0, min(b[0] for b in bb) - pad); y0 = max(0, min(b[1] for b in bb) - pad)
x1 = min(cw, max(b[2] for b in bb) + pad); y1 = min(im.height, max(b[3] for b in bb) + pad)
W = x1 - x0; H = y1 - y0
c = Image.new("RGBA", ((W + 1) * len(fr), H), (0x1C, 0x16, 0x22, 255))
for j, f in enumerate(fr):
    b = Image.new("RGBA", (W, H), BG); b.alpha_composite(f.crop((x0, y0, x1, y1))); c.paste(b, (j * (W + 1), 0))
c.resize((c.width * s, c.height * s), Image.NEAREST).save(out)
