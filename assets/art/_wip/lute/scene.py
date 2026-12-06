"""Tavern composite (same recipe as a2r3/assemble.py tavern_mockup) with the
lute player beside the hearth and the Newcomer for scale."""
import os, random, json
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "../../../.."))
ART = os.path.join(ROOT, "assets/art")


def tile(atlas, c, r):
    return atlas.crop((c * 16, r * 16, c * 16 + 16, r * 16 + 16))


def base():
    far = Image.open(os.path.join(ART, "backgrounds/tavern/far.png")).convert("RGBA")
    near = Image.open(os.path.join(ART, "backgrounds/tavern/near.png")).convert("RGBA")
    atlas = Image.open(os.path.join(ART, "tiles/tavern/tiles.png")).convert("RGBA")
    c = Image.new("RGBA", (640, 360), (0, 0, 0, 255))
    c.alpha_composite(far)
    c.alpha_composite(Image.new("RGBA", (640, 98), (0x3A, 0x1F, 0x1A, 255)), (0, 262))
    c.alpha_composite(near)
    rng = random.Random(3)
    for x in range(0, 640, 16):
        c.alpha_composite(tile(atlas, rng.randrange(8), 0), (x, 304))
        for y in range(320, 360, 16):
            c.alpha_composite(tile(atlas, rng.randrange(8), 1), (x, y))
    return c


def newcomer():
    d = json.load(open(os.path.join(ART, "sprites/newcomer/sprite.json")))
    cw, ch = d["cell"]
    s = Image.open(os.path.join(ART, "sprites/newcomer", d["anims"]["idle"]["file"])).convert("RGBA")
    return s.crop((0, 0, cw, ch)), d["anchor"]


def place(c, spr, anchor, x, y):
    c.alpha_composite(spr, (x - anchor[0], y - anchor[1] - 1 + 1))
