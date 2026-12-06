#!/usr/bin/env python3
"""Writes assets/art/manifest-characters.md from sprite.json + the round 2
generation record below. Scores and weaknesses are the producer's own."""
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "../../../.."))
import specs  # noqa: E402

FLOW = "Ay2WVHoMn4j9cDIiTjGq"
# sheet raw -> (log id, generation id, Change line)
GENS = {
 "newcomer_idle_v3.jpg": ("R2-3", "tOxoGN0Yb4lfzeQWt6lj", "row of 6 idle breathing frames, sword sheathed, narrow Honey scarf tails with fold stripes"),
 "newcomer_run.jpg": ("R2-4", "u8e9nYYpZ0mPmNUQzcwj", "two rows of 4: 8-frame run cycle (contact, down, passing, up per leg), scarf streaming back"),
 "newcomer_jump.jpg": ("R2-5", "qv3RxgiA4PYIJvjWz7ym", "two rows of 4: crouch, take-off, rise, apex tuck; fall x2 legs extending, land x2 squash"),
 "newcomer_attack12.jpg": ("R2-6", "HczprWWIMMZfbttsDyMw", "two rows of 4: slash 1 (wind-up, downward slash, follow-through, guard); slash 2 (low guard, rising slash, sword high, guard)"),
 "newcomer_heavy.jpg": ("R2-7", "ltxlB8at6DXE2oJFE4tS", "two rows of 4: two-handed overhead heavy chop, 8 frames from crouch wind-up to recovery"),
 "newcomer_attack3cast.jpg": ("R2-8", "3wX9eKU7kDMcZc0FEyKU", "row of 5 lunge thrust (pull-back, lunge, held lunge, recover x2) and row of 3 cast (gather at chest, palm thrust, hold)"),
 "newcomer_rolldash.jpg": ("R2-9", "UiTxZ1lTPGxyjJpX30uZ", "row of 6 roll (dive, tucked ball turning, exit crouch), row of 3 air dash, row of 4 double-jump flip"),
 "newcomer_hurtdeath.jpg": ("R2-10", "t21eeoRQftD3zi3jfyiX", "row of 2 hurt (struck, stagger) and 8 death (buckle, kneel, topple, lie still)"),
}
ENEMY_ROWS = {
 "a": "row of 4 idle breathing frames, then 6-frame walk cycle",
 "b": "row of 3 tell frames (wind-up, the third with a small red glint on the weapon), then 4 attack frames (strike with a flat cream crescent smear, impact, recovery x2)",
 "c": "row of 2 hurt frames (recoil, stagger), then 7 death frames (collapse to lying still)",
}
EGENS = {
 "cellar_grunt": {"a": ("R2-11", "Dso53Nx7qfQWf1IsGFFM"), "b": ("R2-17", "rugqZH27Hr0IiFTSi36m"), "c": ("R2-18", "3I7hSRgcZ988E9YfbFRH")},
 "cellar_archer": {"a": ("R2-12", "80LnyCB24fxefubPxvPG"), "b": ("R2-19", "2llPWHYN8toeu9gMQOh4"), "c": ("R2-20", "EY1aZVqYgzCboFJKgft2")},
 "mould_caster": {"a": ("R2-13", "fnzHgdOjiW40OhOZ6EXk"), "b": ("R2-21", "2jb9Sa0OIFdDTa0JpvqI"), "c": ("R2-22", "6YFaA7H5zzkIgcJrCfXI")},
 "rat_swarm": {"a": ("R2-14", "J5eMtZ9NpTc8NxUS7GMC"), "b": ("R2-23", "uipBf9YhlX3culYwmi6w"), "c": ("R2-24", "TJSjqhxXgTeaoE2Jp0VI")},
 "barrel_brute": {"a": ("R2-15", "iX74TYTaLKundkhgUUhC"), "b": ("R2-25", "nTmUxa7sT2RQIIQnBcJB"), "c": ("R2-26", "lsuntVMzvNOTnRC3fvUP")},
 "cellar_warden": {"a": ("R2-16", "GaAEyFPAPsDTXHBxsKa5"), "b": ("R2-27", "OwiWdE3ViyuTr0XJ1be2"), "c": ("R2-28", "3RqKVyh9t4bufQcEXVGq"), "d": ("R2-29", "qVJrocHoLjUSsh7bkS9R")},
}
WARDEN_ROWS = {"a": "row of 8 idle frames (breathing, key ring swaying in the front hand)",
               "b": "two rows of 4: tell (crouch, swing the key ring back, overhead, overhead with red glint), slam attack (smash down with smear, impact, drag, recover)",
               "c": "two rows of 4: 6-frame heavy walk, 2 hurt frames", "d": "two rows of 4: 8-frame death (stagger, kneel, fall, lie still, keys dropped)"}

INFO = {
 "newcomer": ("The Newcomer (player, about 46 px)", "7.8", "P8.5 S8 T8 O7.5 C7.5 L7.5 V8 St8 A7.5 Or8",
   "Fixed since round 1: frame counts now meet art bible 5.5 (idle 6, run 8, roll 6, attack 3 5, heavy 8, hurt 3 with a Candle flash frame, death 10); the scarf is Honey W5 with Tan shadow and Straw tips (no Gold); one hand-drawn model head (`newcomer_head_hand.png`, Dusk hair, Straw rim) is pasted on every upright frame, so hair colour and head size no longer drift; mottle gone (median filter, per-material ramps, 2 px clusters). New: land, double_jump, air_dash. Weak: the run is a 4-pose cycle drawn twice (frames 4 to 7 near copies of 0 to 3); death holds two frames; the attack stances are 41 to 43 px against 46 idle; tumbling frames (roll, hurt, death) keep their own head, 2 to 3 px larger than the model head."),
 "cellar_grunt": ("Cellar Grunt (40 px)", "7.2", "P8 S7.5 T7.5 O7 C7.5 L7 V7.5 St7.5 A6.5 Or7",
   "Single club-carrying silhouette, Mould M3 to M5 skin with Bone rim on top. Tell: Candle flash, wind-up, club overhead, then the F3 glint frame held 300 ms (the generated sparkle plus a 2 px F3 star at the club's top). Attack frame 1 carries a tapered Candle and Bone crescent. Weak: the club-back tell pose is low and wide, so the flash frame reads as a crouch; the head is small for 40 px; idle breathing is subtle (four near frames)."),
 "cellar_archer": ("Cellar Archer (44 px)", "6.8", "P8 S6.5 T7 O7 C7 L6.5 V7 St7 A6.5 Or7",
   "Slender leather-clad archer with a Honey and Tan bow on the front side; the bow is present in every frame (round 1 lost it). Distinct from the caster in silhouette (thin, vertical bow line) and colour (brown and grey, against the green hooded caster). Weak: the body is only 19 to 23 px wide, so the face and quiver are 2 to 3 px details; the drawn bowstring is lost in processing (a thin pale line in the source), and the tell glint sits on the bow tip rather than an arrowhead; attack frames 3 and 4 bend the bow into short pieces."),
 "mould_caster": ("Mould Caster (46 px)", "7.0", "P8 S7.5 T7 O7 C7 L6.5 V6.5 St7.5 A6.5 Or7.5",
   "Hooded robe with glowing Mould sacs (emissive M4 to M6); arms raised for the tell, the glint is a 3 px F3 star on the top sac. Attack frame 2 throws a Mould orb with an F3 rim. The hurt recoil is scaled on its own (it was drawn larger). Weak: the robe is dark M1 to M3 and close in value to the Act 1 walls; the eye is a 3 x 4 F3 patch, larger than the bible's 1 to 2 px eye; walk cycle bobs little."),
 "rat_swarm": ("Rat Swarm (a pack of 3, about 22 px)", "6.3", "P8 S6 T6.5 O6.5 C6 L6 V6.5 St7 A6 Or6.5",
   "Now a pack of three overlapping rats as one sprite (round 1: one rat). Cell changed to 128 x 48, anchor [64, 47] (was 64 x 32); sprite.json updated. Idle and walk rows are scaled separately (the walk row was drawn smaller). Weak: at 22 px the three bodies merge into one brown mass with three heads, tails and F3 eyes; the eyes are 2 to 3 px blobs; the tell reads mostly through the flash and the snout glint."),
 "barrel_brute": ("Barrel Brute, Act 1 elite (72 px)", "7.4", "P8 S8 T7.5 O7 C7.5 L7.5 V7.5 St7.5 A6.5 Or7.5",
   "Mould-skinned brute wearing a hooped barrel, Gold F7A13B elite rim on the barrel top. Tell: Candle flash, fists raised, then a 3 px F3 star on the top fist held 300 ms (the generated red sparkle also stays on the chest). Death sheds staves and a hoop. Weak: no smear on the slam; hurt frame 1 and the first death frames are drawn a little smaller than the idle (scale set from the hurt frame); the barrel's grain is two flat tones."),
 "cellar_warden": ("The Cellar Warden, Act 1 boss (144 px)", "7.3", "P8 S8 T7.5 O7 C7 L7 V7.5 St7.5 A7 Or7.5",
   "Gaoler in a mouldy coat with a ring of keys; the keys stay in the front hand in every frame (round 1 swapped hands). Idle 8 at 120 ms; boss rim is 2 px M6. Tell (special attack): Candle flash, swing back, overhead, then a 4 px F3 star on the keys held 300 ms, 620 ms in total (bible: 500 ms or more). Slam frame 1 carries a large tapered crescent. Weak: one special move only (the bible asks a tell per special: more specials need more rows); coat folds are broad flat shapes, a little plain at 144 px; the death's final frames keep the bent key ring as a small grey tangle."),
}


def main():
    L = []
    L += ["# Art manifest: characters (A1)", "",
          "Producer A1, round 2, 2026-12-06. Game files under `assets/art/sprites/<id>/` (one horizontal strip per animation plus `sprite.json`, read by `SpriteLibrary`). Evidence per animation under `production/qa/evidence/art/<id>_<anim>/`: `raw.jpg` (the generator preview the strip came from), the processed strip, `preview_4x.png` on Umbra N3 #2E2536, `contact.png` (frames side by side, 4x, Dusk baseline guide drawn outside the sprite), `anim_4x.gif` at the `frame_ms` timings. Per entity `production/qa/evidence/art/<id>/contact_all.png` (every animation) and `model_sheet_raw.jpg`. Line-up `production/qa/evidence/art/lineup_act1_{1x,4x}.png` and over the Act 1 far and mid layers `lineup_act1_on_bg_{1x,3x}.png`. Automated checks `production/qa/evidence/art/check_characters_round2.md`: 0 off-palette pixels, 0 semi-transparent pixels, every canvas equals cell x frames.", "",
          "## Generation record", "",
          f"- Flow `{FLOW}`, model gpt-image-2.5-sunburst, `generations_count` 1 every time. **Round 2: 29 generations of the 60 allowed** (Newcomer 10 including 2 idle tests, enemy model rows 6, enemy action rows 13). No retries, no failures. Full log with node, session and reference ids: `assets/art/_wip/a1_r2/gens_r2.log`.",
          "- Newcomer: R2-1 is an edit of the round 1 model sheet (node `nwl1gUblFd8KxpDlODcO`); R2-3 (node `auN35qofoae8Mn6O5LdI`) became the pinned reference, passed as `connect_from` to R2-4 to R2-10. Enemies: each model row (sheet a, text to image) is the `connect_from` reference for that enemy's action rows.",
          "- Prompt = \"Change: <row below>\" + \"Preserve: identity, outfit, colours, proportions, pixel style, background\" + the chunky block (`assets/art/_wip/prompts/r2/chunky_block.txt`; the enemies use `flat_block.txt`) + the subject block (`prompts/r2/<id>_subject.txt`) + `style_tail.txt` (style, magenta background, negatives). No names of games, studios or artists.",
          "- Root cause of round 1's mottle: the generator drew at high detail and the downscale averaged it into speckle. Round 2 asks for chunky, low-resolution pixel art with few flat shapes and three tones per material, so the source already sits near the target resolution.", "",
          "## Pipeline (reproducible)", "",
          "`tools/asset-pipeline/matpix.py` (new, material-aware): median filter at source resolution; CIELAB classification of every pixel into the entity's materials (`assets/art/_wip/a1_r2/<id>.json`: reference colours and a palette ramp per material); per-block majority vote (Ink and emissive win ties); tones from each material's median lightness, majority-smoothed, top light; 2 px minimum clusters; selective interior outline; Ink outer outline (drawn outside thin materials such as blades and bows); flat-run rim light in the bible's rim colour; island removal; optional head lock (a hand-drawn model head pasted on every upright Newcomer frame). Scale per sheet from a reference frame's height or from the median area of the torso material. `sprite_strip.py` now attaches detached fragments (orbs, sparks) to the nearest figure in x and y, and matpix keeps row membership from the row's first figure (an orb between rows no longer merges the rows). `pixelize.py` is unchanged.", "",
          "`assets/art/_wip/a1_r2/build.py <id>` runs matpix on every sheet in `specs.py`, cuts the animations, applies the effects (Candle flash frame, F3 glint star, crescent smear, streak, orb), writes the strips, `sprite.json` and the evidence. `evidence_r2.py` writes the checks, line-up and contact sheets; `manifest_r2.py` writes this file.", "",
          "## Scoring key", "",
          "Own honest scores against Appendix A, criteria in order: P palette, S silhouette, T scale/technical, O outline, C cleanliness, L light/form, V value, St set consistency, A animation, Or originality. None reaches the 8.0 ship bar by my own reading except the Newcomer's palette and silhouette lines; the critics decide.", ""]
    for eid in ["newcomer", "cellar_grunt", "cellar_archer", "mould_caster", "rat_swarm", "barrel_brute", "cellar_warden"]:
        sp = specs.SPECS[eid]
        sj = json.load(open(f"{REPO}/assets/art/sprites/{eid}/sprite.json"))
        title, score, parts, notes = INFO[eid]
        L += [f"## {eid} ({title})", "", f"Score **{score}** ({parts}).", "",
              f"Cell {sj['cell'][0]} x {sj['cell'][1]}, anchor {sj['anchor']} (feet, bottom centre). Config `assets/art/_wip/a1_r2/{sp['sheets'][next(iter(sp['sheets']))]['config']}`.", "",
              "| Animation | File | Frames | fps | frame_ms | Loop | Generation | Prompt (Change part) |",
              "|:-|:-|:-|:-|:-|:-|:-|:-|"]
        for k, a in sj["anims"].items():
            sh = sp["sheets"][sp["anims"][k]["sheet"]]
            raw = sh["raw"]
            if eid == "newcomer":
                lid, gid, change = GENS[raw]
            else:
                key = raw.rsplit("_", 1)[1][0]
                lid, gid = EGENS[eid][key]
                change = (WARDEN_ROWS if eid == "cellar_warden" else ENEMY_ROWS)[key]
            L.append(f"| {k} | `{a['file']}` | {a['frames']} | {a['fps']} | {a['frame_ms']} | {a['loop']} | `{gid}` ({lid}) | {change} |")
        L += ["", notes, ""]
    L += ["## Notes for code", "",
          "- Anchor = feet at bottom centre of every cell; `SpriteLibrary.offset()` handles it. Art faces right.",
          "- `SpriteLibrary` reads only `fps` (frames / total time) and ignores `frame_ms`, so uneven timings play evenly: the tell's 300 ms glint frame plays at the average rate. To honour the bible's timings, set per-frame durations from `frame_ms` (SpriteFrames `add_frame(anim, tex, duration)` with duration = frame_ms / average).",
          "- The Candle flash frames (hurt frame 1, windup frame 1) and the F3 tell glint (last windup frame) are now baked into the strips. A runtime hit flash on top is optional.",
          "- Non-looping animations hold their last frame; the windup's last frame is the glint, hold it for the rest of the tell.",
          "- Rat swarm cell changed from 64 x 32 to 128 x 48 (anchor [64, 47]); hurtboxes sized from the old cell need widening. All other cells and anchors are unchanged. File names gained frame counts (for example `enemy_cellar-grunt_idle_strip04.png`); code reads them from sprite.json.",
          "- Extra Newcomer animations `land`, `double_jump`, `air_dash` are available; unused names are harmless.", ""]
    open(f"{REPO}/assets/art/manifest-characters.md", "w").write("\n".join(L))


if __name__ == "__main__":
    main()
