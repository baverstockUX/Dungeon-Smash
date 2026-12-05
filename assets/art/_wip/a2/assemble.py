"""Copies A2's processed art into the game folders and writes QA evidence.
Run after the per-asset scripts; WORK is the folder holding raw/ and out/."""
import os, shutil, sys
from PIL import Image
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../.."))
WORK = sys.argv[1] if len(sys.argv) > 1 else "/tmp/a2"
EV = os.path.join(REPO, "production/qa/evidence/art")
N3 = (0x2E, 0x25, 0x36, 255)

ASSETS = [
    # asset id, raw preview, processed file, game path
    ("bg_tavern_far", "tavern_far.jpg", "tavern_far2.png", "assets/art/backgrounds/tavern/far.png"),
    ("bg_tavern_mid", "tavern_mid.jpg", "tavern_mid_t.png", "assets/art/backgrounds/tavern/mid.png"),
    ("bg_act1_far", "act1_far_v2.jpg", "act1_far2_s.png", "assets/art/backgrounds/act1/far.png"),
    ("bg_act1_mid", "act1_mid.jpg", "act1_mid.png", "assets/art/backgrounds/act1/mid.png"),
    ("tile_act1", "act1_props.jpg", "tiles.png", "assets/art/tiles/act1/tiles.png"),
    ("bg_title_far", "title_far.jpg", "title_far.png", "assets/art/backgrounds/title/far.png"),
]
for pid in ["mara", "tobin", "brenna", "ysolde", "pip", "hal"]:
    ASSETS.append(("portrait_" + pid, "portraits.jpg", "portraits/%s.png" % pid, "assets/art/portraits/%s.png" % pid))

def preview4(src, dst):
    im = Image.open(src).convert("RGBA")
    bg = Image.new("RGBA", im.size, N3); bg.alpha_composite(im)
    bg.resize((im.width * 4, im.height * 4), Image.NEAREST).save(dst)

for aid, raw, proc, game in ASSETS:
    d = os.path.join(EV, aid); os.makedirs(d, exist_ok=True)
    shutil.copy(os.path.join(WORK, "raw", raw), os.path.join(d, "raw.jpg"))
    g = os.path.join(REPO, game); os.makedirs(os.path.dirname(g), exist_ok=True)
    im = Image.open(os.path.join(WORK, "out", proc)).convert("RGBA")
    if aid in ("bg_tavern_far", "bg_act1_far", "bg_title_far"):
        im = im.convert("RGB").convert("RGBA")  # opaque layers
    im.save(g)
    shutil.copy(g, os.path.join(d, os.path.basename(game)))
    preview4(g, os.path.join(d, "preview_4x.png"))
    print(aid, "->", game, im.size)

# composites and checks
def comp(layers):
    base = Image.open(os.path.join(REPO, layers[0])).convert("RGBA")
    for l in layers[1:]:
        base.alpha_composite(Image.open(os.path.join(REPO, l)).convert("RGBA"))
    return base
c = comp(["assets/art/backgrounds/tavern/far.png", "assets/art/backgrounds/tavern/mid.png"])
c.save(os.path.join(EV, "bg_tavern_mid", "composite_1x.png"))
c.resize((1280, 720), Image.NEAREST).save(os.path.join(EV, "bg_tavern_mid", "composite_2x.png"))
c = comp(["assets/art/backgrounds/act1/far.png", "assets/art/backgrounds/act1/mid.png"])
c.save(os.path.join(EV, "bg_act1_mid", "composite_1x.png"))
c.resize((1280, 720), Image.NEAREST).save(os.path.join(EV, "bg_act1_mid", "composite_2x.png"))
# seam checks: each repeating layer tiled twice, 160 px either side of the join at 3x
for aid, layers in (("bg_tavern_far", ["assets/art/backgrounds/tavern/far.png"]),
                    ("bg_tavern_mid", ["assets/art/backgrounds/tavern/far.png", "assets/art/backgrounds/tavern/mid.png"]),
                    ("bg_act1_far", ["assets/art/backgrounds/act1/far.png"]),
                    ("bg_act1_mid", ["assets/art/backgrounds/act1/far.png", "assets/art/backgrounds/act1/mid.png"])):
    im = comp(layers)
    t = Image.new("RGBA", (1280, 360)); t.paste(im, (0, 0)); t.paste(im, (640, 0))
    t.crop((480, 0, 800, 360)).resize((960, 1080), Image.NEAREST).save(os.path.join(EV, aid, "seam_check_3x.png"))
    t.save(os.path.join(EV, aid, "tiled_twice_1x.png"))
# portraits contact sheet
ids = ["mara", "tobin", "brenna", "ysolde", "pip", "hal"]
sheet = Image.new("RGBA", (6 * 100, 100), N3)
for i, k in enumerate(ids):
    sheet.alpha_composite(Image.open(os.path.join(REPO, "assets/art/portraits/%s.png" % k)), (i * 100 + 2, 2))
for k in ids:
    sheet.save(os.path.join(EV, "portrait_" + k, "cast_contact_1x.png"))
    sheet.resize((2400, 400), Image.NEAREST).save(os.path.join(EV, "portrait_" + k, "cast_contact_4x.png"))
# tiles: 10x4 seamless test and an in-context mock-up over the act1 layers
tiles = Image.open(os.path.join(REPO, "assets/art/tiles/act1/tiles.png"))
T = lambda c, r: tiles.crop((c * 16, r * 16, c * 16 + 16, r * 16 + 16))
s = Image.new("RGBA", (160, 64), N3)
for x in range(10):
    s.alpha_composite(T(x % 8, 0), (x * 16, 0))
    for r in (1, 2, 3):
        s.alpha_composite(T((x + r * 3) % 8, 1), (x * 16, r * 16))
s.save(os.path.join(EV, "tile_act1", "mockup_10x4_1x.png"))
s.resize((640, 256), Image.NEAREST).save(os.path.join(EV, "tile_act1", "mockup_10x4_4x.png"))
bg = comp(["assets/art/backgrounds/act1/far.png", "assets/art/backgrounds/act1/mid.png"])
m = bg.copy()
gy = 18 * 16  # ground surface at y = 288
for x in range(40):
    m.alpha_composite(T(x % 8, 0), (x * 16, gy))
    for r in (1, 2, 3, 4):
        if gy + r * 16 < 360:
            m.alpha_composite(T((x * 3 + r * 5) % 8, 1), (x * 16, gy + r * 16))
for i, x in enumerate((3, 12, 21, 33)):
    m.alpha_composite(T(4 + i, 2), (x * 16, gy - 16))
for x in (16, 17):
    m.alpha_composite(T(3, 2), (x * 16, gy - 16))
for k, x in enumerate((25, 26, 27, 28)):
    m.alpha_composite(T(0 if k == 0 else (2 if k == 3 else 1), 2), (x * 16, gy - 64))
m.save(os.path.join(EV, "tile_act1", "in_context_1x.png"))
m.resize((1920, 1080), Image.NEAREST).save(os.path.join(EV, "tile_act1", "in_context_3x.png"))
print("evidence written to", EV)
