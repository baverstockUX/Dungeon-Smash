"""Segment the raw sheet into game-resolution material maps (lute player)."""
import os, sys, json
import numpy as np
from PIL import Image
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../.."))
sys.path.insert(0, os.path.join(REPO, "tools/asset-pipeline"))
import matpix as mp

HERE = os.path.dirname(os.path.abspath(__file__))
cfg = mp.Cfg(os.path.join(HERE, "seg.json"))
figs = mp.load_figures(os.path.join(HERE, "raw/L2_tNe48_sheet3.jpg"), cfg, 1500, 3, 120)
for rgb, al, box in figs:
    print(box, box[3] - box[1] + 1, box[2] - box[0] + 1)
H = float(sys.argv[1]) if len(sys.argv) > 1 else 44
scale = H / (figs[0][2][3] - figs[0][2][1] + 1)
print("scale", scale)
COL = {-1: (255, 0, 255), -2: (14, 10, 18), 0: (230, 150, 90), 1: (235, 230, 220), 2: (240, 180, 30),
       3: (70, 100, 40), 4: (150, 110, 50), 5: (220, 100, 30), 6: (110, 60, 20), 7: (110, 110, 140), 8: (190, 120, 70)}
maps = []
for i, (rgb, al, box) in enumerate(figs):
    nw = max(1, round(rgb.shape[1] * scale)); nh = max(1, round(rgb.shape[0] * scale))
    mat, L = mp.classify(rgb, al, cfg)
    gm, gl = mp.vote_down(mat, L, nw, nh, cfg)
    np.save(os.path.join(HERE, f"seg_{i}.npy"), gm)
    np.save(os.path.join(HERE, f"segL_{i}.npy"), gl)
    im = np.zeros(gm.shape + (3,), np.uint8)
    for k, c in COL.items():
        im[gm == k] = c
    Image.fromarray(im).resize((nw * 10, nh * 10), Image.NEAREST).save(f"/tmp/lute_seg_{i}.png")
    print(i, gm.shape)
