"""Round 2 build specs (A1 characters). Frame lists index the processed
sheet (row-major figure order); a tuple (i, op, ...) derives a frame from
sheet frame i with effects from build.py."""

NC_LOCK = ["--head-mat", "dark", "--headlock", "newcomer_head_hand.png"]
# Scales: body size from the tunic area (idle = 66 game px); sheets whose
# frames keep their own head (balls, bows) use the mean of the area scale
# and the head-width scale so the head stays within 2 px of the model.
def sc(v):
    return ["--scale", str(v)]

SPECS = {
 "newcomer": {
  "prefix": "char_newcomer", "cell": [128, 80], "anchor": [64, 79],
  "sheets": {
   "idle": {"config": "newcomer.json", "raw": "newcomer_idle_v3.jpg", "args": NC_LOCK + sc(0.1554)},
   "run": {"config": "newcomer.json", "raw": "newcomer_run.jpg", "args": NC_LOCK + sc(0.19)},
   "jump": {"config": "newcomer.json", "raw": "newcomer_jump.jpg", "args": NC_LOCK + sc(0.215)},
   "att12": {"config": "newcomer.json", "raw": "newcomer_attack12.jpg", "args": NC_LOCK + sc(0.2)},
   "att3": {"config": "newcomer.json", "raw": "newcomer_attack3cast.jpg", "args": NC_LOCK + sc(0.225)},
   "heavy": {"config": "newcomer.json", "raw": "newcomer_heavy.jpg", "args": NC_LOCK + sc(0.205) + ["--no-lock", "1,2"]},
   "roll": {"config": "newcomer.json", "raw": "newcomer_rolldash.jpg", "args": NC_LOCK + sc(0.25) + ["--no-lock", "1,2,3,4,10,11"]},
   "hd": {"config": "newcomer.json", "raw": "newcomer_hurtdeath.jpg", "args": NC_LOCK + sc(0.215) + ["--no-lock", "0,5,6,7,8,9"]},
  },
  "anims": {
   "idle": {"sheet": "idle", "frames": [0, 1, 2, 3, 4, 5], "ms": [150] * 6, "loop": True},
   "run": {"sheet": "run", "frames": [0, 1, 2, 3, 4, 5, 6, 7], "ms": [80] * 8, "loop": True},
   "jump": {"sheet": "jump", "frames": [0, 1, 2, 3], "ms": [60, 60, 80, 80], "loop": False},
   "fall": {"sheet": "jump", "frames": [4, 5], "ms": [80, 80], "loop": True},
   "land": {"sheet": "jump", "frames": [6, 7], "ms": [50, 50], "loop": False},
   "double_jump": {"sheet": "roll", "frames": [9, 10, 11, 12], "ms": [60] * 4, "loop": False, "label": "double-jump"},
   "air_dash": {"sheet": "roll", "frames": [6, 7, 8], "ms": [40, 50, 50], "loop": False, "label": "air-dash"},
   "roll": {"sheet": "roll", "frames": [0, 1, 2, 3, 4, 5], "ms": [50, 45, 45, 45, 45, 50], "loop": False},
   "attack_1": {"sheet": "att12", "frames": [0, (1, ("auto_smear", 0, 6)), 2, 3], "ms": [50, 80, 80, 80], "loop": False, "label": "shortsword-attack1"},
   "attack_2": {"sheet": "att12", "frames": [4, (5, ("auto_smear", 4, 6)), 6, 7], "ms": [50, 80, 80, 80], "loop": False, "label": "shortsword-attack2"},
   "attack_3": {"sheet": "att3", "frames": [0, (1, ("auto_streak", 22)), 2, 3, 4], "ms": [80, 100, 90, 90, 80], "loop": False, "label": "shortsword-attack3"},
   "heavy": {"sheet": "heavy", "frames": [0, 1, (2, ("blade_flash",)), 3, (4, ("auto_smear", 3, 7, 10)), 5, 6, 7], "ms": [90, 90, 80, 60, 60, 120, 110, 110], "loop": False, "label": "shortsword-heavy"},
   "cast": {"sheet": "att3", "frames": [(5, ("auto_orb", 2, 1)), (6, ("auto_orb", 3, 4)), (7, ("auto_orb", 2, 6))], "ms": [80, 120, 150], "loop": False},
   "hurt": {"sheet": "hd", "frames": [(0, ("flash",)), 0, 1], "ms": [50, 100, 100], "loop": False},
   "death": {"sheet": "hd", "frames": [2, 3, 4, 5, 5, 6, 7, 8, 9, 9], "ms": [100] * 9 + [400], "loop": False},
  },
 },
}


# ------------------------------------------------------------ Act 1 enemies
# Sheet a: idle 0-3, walk 4-9. Sheet b: tell 0-2, attack 3-6. Sheet c: hurt
# 0-1, death 2-8. Size: sheet a by height (frame 0), the action sheets by the
# torso material's area measured on sheet a (rotation-proof), or by height
# where the area misreads (poses that hide the torso material).
# Tell (art bible 4.3): Candle flash frame, wind-up, then the F3 glint frame
# held 300 ms (boss 500 ms in total).
TELL_MS = [60, 100, 100, 300]


def enemy(prefix, cfg, cell, anchor, height, torso, tell, attack, glint, smear=None,
          b=None, c=None, weapon=None, extra=None):
    sheets = {
        "a": {"config": cfg, "raw": cfg.replace(".json", "_a.jpg"), "args": ["--height", str(height), "--ref", "0"], "area_mat": torso},
        "b": {"config": cfg, "raw": cfg.replace(".json", "_b.jpg"), "args": b or [], **({} if b else {"area_from": "a", "area_mat": torso})},
        "c": {"config": cfg, "raw": cfg.replace(".json", "_c.jpg"), "args": c or [], **({} if c else {"area_from": "a", "area_mat": torso})},
    }
    t0, t1, t2 = tell
    att = list(attack)
    if smear:
        att[0] = (att[0], smear)
    sp = {
        "prefix": prefix, "cell": cell, "anchor": anchor, "sheets": sheets,
        "smear_inner": "CBBFB8",
        "anims": {
            "idle": {"sheet": "a", "frames": [0, 1, 2, 3], "ms": [150] * 4, "loop": True},
            "move": {"sheet": "a", "frames": [4, 5, 6, 7, 8, 9], "ms": [100] * 6, "loop": True},
            "windup": {"sheet": "b", "frames": [(t0, ("flash",)), t1, t2, (t2, glint)], "ms": TELL_MS, "loop": False},
            "attack": {"sheet": "b", "frames": att, "ms": [70, 70, 80, 80][:len(att)], "loop": False},
            "hurt": {"sheet": "c", "frames": [(0, ("flash",)), 1], "ms": [80, 80], "loop": False},
            "death": {"sheet": "c", "frames": [2, 3, 4, 5, 6, 7, 8], "ms": [80] * 6 + [400], "loop": False},
        },
    }
    if weapon:
        sp["weapon"] = weapon
    if extra:
        extra(sp)
    return sp


WOOD = ["5C3324", "85502F", "B07444"]
IRON = ["6A5E6E", "988C94", "CBBFB8"]

SPECS["cellar_grunt"] = enemy(
    "enemy_cellar-grunt", "cellar_grunt.json", [96, 80], [48, 79], 40, "skin",
    tell=(0, 1, 2), attack=(3, 4, 5, 6), glint=("glint_top", WOOD),
    smear=("auto_smear", 2, 7, 10, 130), weapon=WOOD)

SPECS["cellar_archer"] = enemy(
    "enemy_cellar-archer", "cellar_archer.json", [96, 80], [48, 79], 42, "leather",
    tell=(0, 1, 2), attack=(3, 4, 5, 6), glint=("glint_right", ["6A5E6E", "988C94", "CBBFB8", "B07444", "D9A066", "85502F"]),
    b=["--height", "43", "--ref", "0"], c=["--height", "41", "--ref", "0"])

def _caster(sp):
    # the hurt recoil is drawn larger than the rest of sheet c: scaled alone
    sp["sheets"]["ch"] = {"config": "mould_caster.json", "raw": "mould_caster_c.jpg",
                          "args": ["--frames", "0", "--height", "45", "--ref", "0", "--expect", "9"]}
    sp["anims"]["hurt"] = {"sheet": "c", "frames": [("ch:0", ("flash",)), 1], "ms": [80, 80], "loop": False}


SPECS["mould_caster"] = enemy(
    "enemy_mould-caster", "mould_caster.json", [96, 80], [48, 79], 46, "robe",
    tell=(0, 1, 2), attack=(3, 4, 5, 6), glint=("glint_top", ["DCD98E", "B8B254", "8A8638"], 3),
    c=["--height", "46", "--ref", "2", "--expect", "9"], extra=lambda sp: _caster(sp))


def _rats(sp):
    # the idle row and the walk row are drawn at different sizes on sheet a:
    # each row is scaled to the same pack height on its own
    sp["sheets"] = {
        "ai": {"config": "rat_swarm.json", "raw": "rat_swarm_a.jpg", "args": ["--frames", "0,1,2,3", "--height", "22", "--ref", "0"]},
        "aw": {"config": "rat_swarm.json", "raw": "rat_swarm_a.jpg", "args": ["--frames", "4,5,6,7,8,9", "--height", "22", "--ref", "4"]},
        "b": {"config": "rat_swarm.json", "raw": "rat_swarm_b.jpg", "args": ["--height", "20", "--ref", "0"]},
        "c": {"config": "rat_swarm.json", "raw": "rat_swarm_c.jpg", "args": ["--height", "20", "--ref", "0"]},
    }
    sp["anims"]["idle"]["sheet"] = "ai"
    sp["anims"]["move"] = {"sheet": "aw", "frames": [0, 1, 2, 3, 4, 5], "ms": [100] * 6, "loop": True}


SPECS["rat_swarm"] = enemy(
    "enemy_rat", "rat_swarm.json", [128, 48], [64, 47], 22, "fur",
    tell=(0, 1, 2), attack=(3, 4, 5, 6), glint=("glint_right", ["CBBFB8", "B3322F"]), extra=_rats)

SPECS["barrel_brute"] = enemy(
    "enemy_barrel-brute", "barrel_brute.json", [160, 112], [80, 111], 72, "wood",
    tell=(0, 1, 2), attack=(3, 4, 5, 6), glint=("glint_top", ["5C5A2A", "8A8638", "B8B254"], 3),
    c=["--height", "74", "--ref", "0"])


def _warden(sp):
    # boss: idle 8 at 120 ms; walk 6 + hurt 2 on sheet c, death 8 on sheet d;
    # tell 4 frames, 620 ms (art bible 5.5: boss tells at least 500 ms)
    sp["sheets"]["d"] = {"config": "cellar_warden.json", "raw": "cellar_warden_d.jpg", "args": ["--height", "148", "--ref", "0"]}
    a = sp["anims"]
    a["idle"] = {"sheet": "a", "frames": list(range(8)), "ms": [120] * 8, "loop": True}
    a["move"] = {"sheet": "c", "frames": [0, 1, 2, 3, 4, 5], "ms": [100] * 6, "loop": True}
    a["windup"] = {"sheet": "b", "frames": [(0, ("flash",)), 1, 2, (3, ("glint_top", IRON + ["F4EDE1"], 4))], "ms": [60, 120, 140, 300], "loop": False}
    a["attack"] = {"sheet": "b", "frames": [(4, ("auto_smear", 3, 11, 50, 150)), 5, 6, 7], "ms": [70, 70, 80, 120], "loop": False}
    a["hurt"] = {"sheet": "c", "frames": [(6, ("flash",)), 7], "ms": [80, 80], "loop": False}
    a["death"] = {"sheet": "d", "frames": list(range(8)), "ms": [80] * 7 + [500], "loop": False}


SPECS["cellar_warden"] = enemy(
    "boss_cellar-warden", "cellar_warden.json", [320, 224], [160, 223], 144, "coat",
    tell=(0, 1, 2), attack=(4, 5, 6, 7), glint=None, weapon=IRON + ["F4EDE1"], extra=_warden)
