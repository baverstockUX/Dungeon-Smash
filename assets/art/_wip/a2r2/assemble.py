#!/usr/bin/env python3
"""Round 2: copy built files to the game paths and write all evidence.

Evidence per asset in production/qa/evidence/art/<asset_id>/: raw.jpg,
the processed file, preview_4x.png on Umbra N3, plus composites. Shared:
palette_check_round2.txt (scenepix.report on every shipped file),
composite mock-ups at 640 x 360 with the tiles and the Newcomer (and a
Cellar Grunt in Act 1), source values and an in-game approximation.
"""
import json
import os
import random
import shutil
import sys

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "asset-pipeline"))
import scenepix as sp  # noqa: E402

W = os.path.join(ROOT, "assets/art/_wip/a2r2")
EV = os.path.join(ROOT, "production/qa/evidence/art")
ART = os.path.join(ROOT, "assets/art")
N3 = (0x2E, 0x25, 0x36, 255)

# asset id: (built file, game path, raw source, ramp, cap)
ASSETS = {
    "bg_act1_far": ("act1_far.png", "backgrounds/act1/far.png", os.path.join(EV, "bg_act1_far/raw.jpg"), "M", "N4"),
    "bg_act1_mid": ("act1_mid.png", "backgrounds/act1/mid.png", os.path.join(W, "act1_mid_A_zRer.jpg"), "M", "N4"),
    "tile_act1": ("tiles_act1.png", "tiles/act1/tiles.png", None, "M", None),
    "tile_tavern": ("tiles_tavern.png", "tiles/tavern/tiles.png", None, "H", None),
    "bg_tavern_near": ("tavern_near.png", "backgrounds/tavern/near.png", os.path.join(W, "tavern_wall_B_8ZLW.jpg"), "H", "N5"),
    "bg_tavern_far": ("tavern_far.png", "backgrounds/tavern/far.png", os.path.join(W, "tavern_road_e5bW.jpg"), "H", "N4"),
    "bg_tavern_mid": ("tavern_mid.png", "backgrounds/tavern/mid.png", os.path.join(EV, "bg_tavern_mid/raw.jpg"), "H", None),
    "bg_title_far": ("title_far.png", "backgrounds/title/far.png", os.path.join(W, "title_tPL5.jpg"), "H", None),
}
for n in ("mara", "tobin", "brenna", "ysolde", "pip", "hal"):
    sheet = "portraits_B_KSYG.jpg" if n in ("tobin", "pip") else "portraits_A_a0G9.jpg"
    ASSETS[f"portrait_{n}"] = (f"portrait_{n}.png", f"portraits/{n}.png", os.path.join(W, sheet), "H", None)

# Ysolde alone may carry Velvet V3 and V4 (bible 5.3); her check runs against H plus those two.
EXTRA = {"portrait_ysolde": ["631C55", "8E2C6E"]}


def preview(img, scale=4):
    bg = Image.new("RGBA", img.size, N3)
    bg.alpha_composite(img.convert("RGBA"))
    return bg.resize((img.width * scale, img.height * scale), Image.NEAREST)


def frame(sprite_dir, anim):
    d = json.load(open(os.path.join(ART, "sprites", sprite_dir, "sprite.json")))
    cw, ch = d["cell"]
    strip = Image.open(os.path.join(ART, "sprites", sprite_dir, d["anims"][anim]["file"])).convert("RGBA")
    return strip.crop((0, 0, cw, ch)), d["anchor"]


def place(canvas, spr, anchor, x, y, flip=False):
    if flip:
        spr = spr.transpose(Image.FLIP_LEFT_RIGHT)
        anchor = (spr.width - 1 - anchor[0], anchor[1])
    canvas.alpha_composite(spr, (x - anchor[0], y - anchor[1] - 1))


def shade(img, k):
    a = np.array(img.convert("RGBA")).astype(float)
    a[..., :3] *= k
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")


def modulate(img, hexcol):
    c = np.array(sp.rgb(hexcol), float) / 255
    a = np.array(img.convert("RGBA")).astype(float)
    a[..., :3] *= c
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")


def tile(atlas, c, r):
    return atlas.crop((c * 16, r * 16, c * 16 + 16, r * 16 + 16))


def act1_mockup():
    far = Image.open(os.path.join(ART, "backgrounds/act1/far.png")).convert("RGBA")
    mid = Image.open(os.path.join(ART, "backgrounds/act1/mid.png")).convert("RGBA")
    atlas = Image.open(os.path.join(ART, "tiles/act1/tiles.png")).convert("RGBA")
    hero, ha = frame("newcomer", "idle")
    grunt, ga = frame("cellar_grunt", "idle")
    rng = random.Random(4)
    fg = Image.new("RGBA", (640, 360), (0, 0, 0, 0))
    floor = 312
    for x in range(0, 640, 16):
        fg.alpha_composite(tile(atlas, rng.randrange(8), 0), (x, floor))
        for y in range(floor + 16, 360, 16):
            fg.alpha_composite(tile(atlas, rng.randrange(8), 1), (x, y))
    # a raised stone block (3 x 3) with caps, and a one-way plank
    bx, by = 448, floor - 48
    for i, x in enumerate(range(bx, bx + 48, 16)):
        cap = tile(atlas, 0, 3) if i == 0 else (tile(atlas, 1, 3) if i == 2 else tile(atlas, rng.randrange(8), 0))
        fg.alpha_composite(cap, (x, by))
        for y in (by + 16, by + 32):
            face = tile(atlas, 3, 3) if i == 0 else (tile(atlas, 4, 3) if i == 2 else tile(atlas, rng.randrange(8), 1))
            fg.alpha_composite(face, (x, y))
    for i, x in enumerate(range(176, 176 + 80, 16)):
        k = 0 if i == 0 else (2 if i == 4 else 1)
        fg.alpha_composite(tile(atlas, k, 2), (x, 232))
    fg.alpha_composite(tile(atlas, 5, 2), (128, floor - 16))   # candle
    fg.alpha_composite(tile(atlas, 7, 2), (96, floor - 16))    # cask
    fg.alpha_composite(tile(atlas, 3, 2), (352, floor - 16))   # spikes
    place(fg, hero, ha, 240, floor)
    place(fg, grunt, ga, 420, floor, flip=True)
    out = {}
    for label, (fk, mk, tint) in {"source": (1.0, 1.0, None), "ingame": (0.6, 0.72, "8a7fa6")}.items():
        c = Image.new("RGBA", (640, 360), (0x0E, 0x0A, 0x12, 255))
        c.alpha_composite(shade(far, fk), (0, -8))
        c.alpha_composite(shade(mid, mk), (0, -8))
        c.alpha_composite(fg)
        if tint:
            c = modulate(c, tint)
        out[label] = c
    return out


def tavern_mockup():
    far = Image.open(os.path.join(ART, "backgrounds/tavern/far.png")).convert("RGBA")
    near = Image.open(os.path.join(ART, "backgrounds/tavern/near.png")).convert("RGBA")
    fgl = Image.open(os.path.join(ART, "backgrounds/tavern/mid.png")).convert("RGBA").crop((0, 0, 640, 120))
    hero, ha = frame("newcomer", "idle")
    c = Image.new("RGBA", (640, 360), (0, 0, 0, 255))
    c.alpha_composite(far)                                         # 0.15, behind the windows
    c.alpha_composite(Image.new("RGBA", (640, 98), (0x3A, 0x1F, 0x1A, 255)), (0, 262))  # code's plank band
    c.alpha_composite(near)
    atlas = Image.open(os.path.join(ART, "tiles/tavern/tiles.png")).convert("RGBA")
    rng = random.Random(3)
    for x in range(0, 640, 16):
        c.alpha_composite(tile(atlas, rng.randrange(8), 0), (x, 304))
        for y in range(320, 360, 16):
            c.alpha_composite(tile(atlas, rng.randrange(8), 1), (x, y))
    c.alpha_composite(tile(atlas, 6, 2), (236, 288))   # stool
    c.alpha_composite(tile(atlas, 7, 2), (560, 288))   # cask
    place(c, hero, ha, 300, 304)
    c.alpha_composite(fgl)                                         # 1.25 foreground, top 120 rows
    return c


def main():
    report = ["# Round 2 automated checks (scenepix.report): observations, not verdicts", ""]
    for aid, (built, game, raw, ramp, cap) in ASSETS.items():
        src = os.path.join(W, built)
        dst = os.path.join(ART, game)
        img = Image.open(src).convert("RGBA")
        a = np.array(img)
        a[a[..., 3] < 128] = 0
        a[a[..., 3] >= 128, 3] = 255
        Image.fromarray(a, "RGBA").save(dst)
        ed = os.path.join(EV, aid)
        os.makedirs(ed, exist_ok=True)
        if raw and os.path.abspath(raw) != os.path.abspath(os.path.join(ed, "raw.jpg")):
            shutil.copy(raw, os.path.join(ed, "raw.jpg"))
        # stale round 1 files in this folder are replaced
        for f in os.listdir(ed):
            if f.endswith(".png") and f not in ("preview_4x.png",):
                os.remove(os.path.join(ed, f))
        shutil.copy(dst, os.path.join(ed, os.path.basename(dst)))
        preview(Image.open(dst)).save(os.path.join(ed, "preview_4x.png"))
        rep = sp.report(dst, ramp, cap)
        if aid in EXTRA:
            pal = {tuple(c) for c in __import__("pixelize").palette(ramp)} | {sp.rgb(h) for h in EXTRA[aid]}
            op = a[..., 3] == 255
            off = sum(1 for c in map(tuple, a[..., :3][op]) if c not in pal)
            rep += f"\n  with Velvet V3, V4 (bible 5.3, Ysolde only): off-palette {off}"
        report.append(f"## {aid}\n```\n{rep}\n```")
        print(rep)
    # seams: tiled twice
    for aid in ("bg_act1_far", "bg_act1_mid", "bg_tavern_far", "bg_tavern_near", "bg_tavern_mid"):
        img = Image.open(os.path.join(ART, ASSETS[aid][1])).convert("RGBA")
        t = Image.new("RGBA", (1280, 360), N3)
        t.alpha_composite(img, (0, 0)); t.alpha_composite(img, (640, 0))
        t.save(os.path.join(EV, aid, "tiled_twice_1x.png"))
        t.crop((640 - 80, 0, 640 + 80, 360)).resize((480, 1080), Image.NEAREST).save(os.path.join(EV, aid, "seam_check_3x.png"))
    # composites
    m = act1_mockup()
    for k, img in m.items():
        for aid in ("bg_act1_far", "bg_act1_mid", "tile_act1"):
            img.save(os.path.join(EV, aid, f"composite_{k}_1x.png"))
            img.resize((1280, 720), Image.NEAREST).save(os.path.join(EV, aid, f"composite_{k}_2x.png"))
    tv = tavern_mockup()
    for aid in ("bg_tavern_near", "bg_tavern_far", "bg_tavern_mid", "tile_tavern"):
        tv.save(os.path.join(EV, aid, "composite_1x.png"))
        tv.resize((1280, 720), Image.NEAREST).save(os.path.join(EV, aid, "composite_2x.png"))
    # tiling mock-up: every top and fill variant in a random 20 x 6 field plus extras row
    atlas = Image.open(os.path.join(ART, "tiles/act1/tiles.png")).convert("RGBA")
    rng = random.Random(7)
    mk = Image.new("RGBA", (320, 112), (0x1C, 0x16, 0x22, 255))
    for x in range(0, 320, 16):
        mk.alpha_composite(tile(atlas, rng.randrange(8), 0), (x, 48))
        for y in (64, 80, 96):
            mk.alpha_composite(tile(atlas, rng.randrange(8), 1), (x, y))
    # a ledge with caps and a ceiling strip
    mk.alpha_composite(tile(atlas, 0, 3), (32, 16)); mk.alpha_composite(tile(atlas, 3, 0), (48, 16)); mk.alpha_composite(tile(atlas, 1, 3), (64, 16))
    for i, x in enumerate(range(160, 240, 16)):
        mk.alpha_composite(tile(atlas, 6 if i == 0 else (7 if i == 4 else 5), 3), (x, 0))
    for i, x in enumerate(range(256, 304, 16)):
        mk.alpha_composite(tile(atlas, 0 if i == 0 else (2 if i == 2 else 1), 2), (x, 24))
    ed = os.path.join(EV, "tile_act1")
    mk.save(os.path.join(ed, "tiling_mockup_1x.png"))
    mk.resize((1280, 448), Image.NEAREST).save(os.path.join(ed, "tiling_mockup_4x.png"))
    # portrait cast sheet
    cast = Image.new("RGBA", (6 * 104 - 8, 96), N3)
    for i, n in enumerate(("mara", "tobin", "brenna", "ysolde", "pip", "hal")):
        cast.alpha_composite(Image.open(os.path.join(ART, f"portraits/{n}.png")).convert("RGBA"), (i * 104, 0))
    for n in ("mara", "tobin", "brenna", "ysolde", "pip", "hal"):
        cast.save(os.path.join(EV, f"portrait_{n}", "cast_contact_1x.png"))
        cast.resize((cast.width * 4, 384), Image.NEAREST).save(os.path.join(EV, f"portrait_{n}", "cast_contact_4x.png"))
    with open(os.path.join(EV, "palette_check_round2.md"), "w") as f:
        f.write("\n".join(report).replace(ROOT + "/", "") + "\n")


if __name__ == "__main__":
    main()
