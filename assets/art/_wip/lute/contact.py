"""Contact sheet: every frame of every animation, cropped to the figure,
nearest-neighbour zoom, on Umbra N3, one row per animation."""
import sys, os
from PIL import Image, ImageDraw
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build as B

def sheet(z=6, crop=(26, 30, 72, 80)):
    st = B.strips()
    cw, ch = crop[2] - crop[0], crop[3] - crop[1]
    n = max(len(c) for _, c in st.values())
    W, H = n * (cw * z + 8) + 8, len(st) * (ch * z + 8) + 8
    out = Image.new("RGBA", (W, H), (0x1C, 0x16, 0x22, 255))
    for r, (name, (_, cells)) in enumerate(st.items()):
        for i, c in enumerate(cells):
            bg = Image.new("RGBA", (cw, ch), (0x2E, 0x25, 0x36, 255))
            bg.alpha_composite(c.crop(crop))
            out.paste(bg.resize((cw * z, ch * z), Image.NEAREST), (8 + i * (cw * z + 8), 8 + r * (ch * z + 8)))
    return out

if __name__ == "__main__":
    sheet().save(sys.argv[1] if len(sys.argv) > 1 else "/tmp/lute/contact.png")
