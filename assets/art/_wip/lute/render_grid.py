import sys, importlib, numpy as np
from PIL import Image
sys.path.insert(0, '.')
import build as B

def grid_from(mod, W=33, H=42, shift=(0, -1)):
    g = np.full((H, W), '.', dtype='<U1')
    for layer in (mod.LAYERS if hasattr(mod, 'LAYERS') else [mod.S]):
      for y, sp in layer.items():
        for x, s in sp:
            for i, c in enumerate(s):
                yy, xx = y + shift[1], x + i + shift[0]
                if c != '_' and 0 <= yy < H and 0 <= xx < W:
                    g[yy, xx] = c
    return g

def show(g, path='/tmp/lute/v.png', z=12):
    o = B.outline_and_rim(g)
    im = B.to_img(o)
    bg = Image.new('RGBA', (im.width + 8, im.height + 8), (0x2E, 0x25, 0x36, 255))
    bg.alpha_composite(im, (4, 4))
    bg.resize((bg.width * z, bg.height * z), Image.NEAREST).save(path)
    return o

if __name__ == '__main__':
    m = importlib.import_module(sys.argv[1])
    show(grid_from(m))
