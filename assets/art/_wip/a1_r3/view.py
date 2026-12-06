#!/usr/bin/env python3
"""view.py OUT SCALE FILE[:frames] ... : stack strips on Umbra at SCALE for inspection."""
import sys
from PIL import Image
BG = (0x2E, 0x25, 0x36, 255)
out, s = sys.argv[1], int(sys.argv[2])
ims = []
for a in sys.argv[3:]:
    p, _, fr = a.partition(":")
    im = Image.open(p).convert("RGBA")
    if fr:
        n, sel = fr.split("/") if "/" in fr else (fr, None)
        n = int(n); cw = im.width // n
        idx = [int(k) for k in sel.split(",")] if sel else range(n)
        t = Image.new("RGBA", (cw * len(idx), im.height))
        for j, i in enumerate(idx):
            t.paste(im.crop((i * cw, 0, (i + 1) * cw, im.height)), (j * cw, 0))
        im = t
    ims.append(im)
W = max(i.width for i in ims); H = sum(i.height + 2 for i in ims)
c = Image.new("RGBA", (W, H), (0x1C, 0x16, 0x22, 255)); y = 0
for i in ims:
    b = Image.new("RGBA", i.size, BG); b.alpha_composite(i); c.paste(b, (0, y)); y += i.height + 2
c.resize((W * s, H * s), Image.NEAREST).save(out)
