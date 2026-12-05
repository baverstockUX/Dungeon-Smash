"""Material-banded quantiser for dim background layers (art bible 4.5 value caps).

Each source pixel is classified into a material by hue and saturation, then given one
of that material's palette tones by its luma rank inside the material (quantile bands).
This keeps form (3 tones plus highlight per material, 4.6 rule 2) where plain nearest
colour quantisation collapses everything dark into one or two colours.

usage: banded.py IN OUT --preset act1_far|act1_mid [--key] [--w 640 --h 360]
"""
import argparse, colorsys, os, sys
from PIL import Image
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../../tools/asset-pipeline"))
import pixelize as px
import envpix as ep

def H(h): return tuple(int(h[i:i+2], 16) for i in (0, 2, 4))

PRESETS = {
    # far: darkest layer, capped at Umbra N3 so the mid layer (capped at Dusk N4) reads in front
    "act1_far": {
        "_abs": True, "_median": 5,
        "stone": (["0E0A12", "1C1622", "2E2536"], [23, 33]),
        "wood":  (["0E0A12", "1C1622", "3A1F1A"], [23, 33]),
        "mould": (["1C1622", "1B1A10", "36341C"], [24, 36]),
        "light": (["E0602F", "F7A13B"], [120]),
    },
    "act1_mid": {
        "stone": (["0E0A12", "1C1622", "2E2536", "463B4F"], [0.08, 0.30, 0.66]),
        "wood":  (["0E0A12", "1C1622", "3A1F1A", "5C3324"], [0.10, 0.35, 0.75]),
        "mould": (["1B1A10", "25381F", "36341C"], [0.25, 0.6]),
        "glass": (["0E0A12", "25381F"], [0.6]),
        "web":   (["463B4F"], []),
        "light": (["E0602F", "F7A13B"], [0.6]),
    },
}

def classify(c):
    r, g, b = [v / 255 for v in c[:3]]
    h, s, v = colorsys.rgb_to_hsv(r, g, b)
    hd = h * 360
    if v > 0.55 and s > 0.55 and 10 <= hd <= 55:
        return "light"
    if 30 <= hd <= 100 and s > 0.38 and v > 0.18:
        return "mould"
    if 100 < hd <= 170 and s > 0.25:
        return "glass"
    if (hd < 30 or hd > 352) and s > 0.2:
        return "wood"
    if s < 0.12 and v > 0.55:
        return "web"
    return "stone"

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("input"); ap.add_argument("output")
    ap.add_argument("--preset", required=True); ap.add_argument("--key", action="store_true")
    ap.add_argument("--w", type=int, default=640); ap.add_argument("--h", type=int, default=360)
    ap.add_argument("--lights", default="", help="x,y;x,y extra 2x2 lantern specks (far layers)")
    a = ap.parse_args()
    P = PRESETS[a.preset]
    src = Image.open(a.input).convert("RGBA")
    if a.key:
        src.putdata([(0, 0, 0, 0) if px.is_key(c) else c for c in src.get_flattened_data()])
    # alpha by majority, colour by box average of opaque pixels
    alpha = src.split()[3].resize((a.w, a.h), Image.BOX)
    pre = Image.new("RGBA", src.size); pre.paste(src, (0, 0))
    # premultiplied average to avoid magenta bleed
    rgb = src.convert("RGB")
    m = src.split()[3]
    black = Image.new("RGB", src.size)
    rgbm = Image.composite(rgb, black, m).resize((a.w, a.h), Image.BOX)
    if P.get("_median"):
        from PIL import ImageFilter
        rgbm = rgbm.filter(ImageFilter.MedianFilter(P["_median"]))
    am = alpha.load(); cm = rgbm.load()
    out = Image.new("RGBA", (a.w, a.h), (0, 0, 0, 0)); op = out.load()
    groups = {}
    for y in range(a.h):
        for x in range(a.w):
            al = am[x, y]
            if al < 128:
                continue
            c = tuple(min(255, int(v * 255 / max(al, 1))) for v in cm[x, y])
            mat = classify(c)
            if mat not in P or mat.startswith("_"):
                mat = "stone"
            groups.setdefault(mat, []).append((ep.luma(c), x, y))
    for mat, items in groups.items():
        tones, qs = P[mat]
        items.sort()
        n = len(items)
        cuts = qs if P.get("_abs") else [items[min(n - 1, int(q * n))][0] for q in qs]
        for l, x, y in items:
            k = sum(1 for t in cuts if l > t)
            col = H(tones[k])
            op[x, y] = col + (255,)
    for spec in filter(None, a.lights.split(";")):
        x, y = map(int, spec.split(","))
        for dx in (0, 1):
            for dy in (0, 1):
                op[x + dx, y + dy] = H("F7A13B") + (255,)
        op[x, y + 2] = H("E0602F") + (255,); op[x + 1, y + 2] = H("E0602F") + (255,)
    ep.orphans(out, 2)
    out.save(a.output)
    print("wrote", a.output, {k: len(v) for k, v in groups.items()})

main()
