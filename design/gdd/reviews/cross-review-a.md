# Cross-Document Review A

> **Date**: 2026-12-05
> **Reviewer**: systems-designer (owner away; decisions taken, not asked)
> **Scope**: `tavern-hub.md`, `d20-resolution.md`, `progression.md`, `run-map.md`, `design/registry/entities.yaml`
> **Read for reference only**: `player-controller.md`, `combat.md`, `enemies.md`, `weapons-and-relics.md` (weapon, relic and spell tables), `run-economy.md`, `meta-progression.md`
> **Not touched**: events, weapons-and-relics, run-economy, meta-progression, tales, dialogue (another agent owns them this pass)

The earlier reviewer's `git diff` could not be inspected (this session had no shell and the folder is not a git repository). The scale rules below were taken from `player-controller.md` R15 and the current text of `combat.md` and `enemies.md`.

## Conflicts and resolutions

### C1. Tavern world values at the old scale (resolved)

`tavern-hub.md` quoted the prototype run speed (150 px/s), a 24 px interaction range, a 32 px camera look-ahead and a 40 px/s patrol for Pip. `player-controller.md` R15 keeps 16 px tiles and a 640 by 360 viewport but doubles every speed and every distance measured from the player.

Resolution: room geometry stays in tiles (72 by 22.5 tiles, the same choice `rooms-and-floors.md` made). Doubled: run speed reference 300 px/s, interaction range 3 tiles (48 px; knob default 48, safe range 32 to 80; acceptance 48 / 49 px), look-ahead 64 px, Pip 80 px/s and his stop radius 6 tiles, and the jump-teaching props (bench 2 tiles, hearth step 2 tiles, keg stack 4 tiles) so they keep the prototype's share of the jump. Unchanged as screen space: letterbox bars, prompt plates. Audio zones in tiles of the room stay as they are. No `world_scale` mention existed in my files.

### C2. Tavern walk time halved (open, see Q1)

With the room size unchanged and speed doubled, the end-to-end walk is 3.8 s instead of 7.7 s, which weakens the "gathering courage" walk in Player Fantasy. Documented in the layout text and as a tavern Open Question; acceptance 13 pins the new value.

### C3. Fortune Roll rules (resolved)

The core formula already matched (natural 20 only route to row 20, `clamp(d + P + F, 1, 19)`, pity +5 at a streak of 2, natural 1 under pity gives row 6). Gaps and differences:

| Item | d20-resolution.md | tavern-hub.md | Resolution |
| - | - | - | - |
| Pity knobs | `fortune_pity_bonus` / `fortune_pity_streak`, safe 3 to 6 / 2 to 3, section `d20` | `pity_bonus` / `pity_streak`, safe 3 to 8 | Tavern now cites the d20 knobs and ranges; d20 owns them |
| Luck reroll | R8 only | Stated | Added to d20 R11; both now say the reroll keeps P and the second result stands |
| Which result moves the streak | Unstated | Unstated | Both: the standing result only, updated once |
| Advantage on `fortune` | Allowed | Absent | Added to tavern rules |
| Effect of F on the Cursed row | Unstated | Unstated | Both: any F of 1 or more makes row 1 unreachable; F 2 distribution added (bane 25%, minor boon 30%, boon 40%, major 5%) |
| Result plate terms | "must list the same terms" | Example without F | Plate shows every non-zero term including "fortune F" |

### C4. Fortune bonus F has no source (open, see Q2)

Both docs say F (0 to 2) is bought in meta progression, but `meta-progression.md` lists no such upgrade among its 12 forge items. Not my file. Recommendation for its owner: a two-rank forge line at Ysolde's table (for example "Ysolde's Favour", F +1 per rank) priced against the post-core sink gap its own Open Questions already raise.

### C5. Embers tally against E_run (partly resolved, see Q3)

`tavern-hub.md` used `E = E_nodes + E_tale + E_gold`; `meta-progression.md` `E_run` has Mara's tip (5) and the won hand (25) but no Tale bonus. Tavern now follows E_run (tip, won hand, a single floor) and keeps E_tale (20 on a Tale's first completion) as a flagged extra. The worked example and acceptance 7 move from 50 to 55 Embers.

### C6. Background names (decided; needs a change in meta-progression.md)

Tavern: Dockhand, Cutpurse, Hedge Scholar, Travelling Player. Meta progression: Brawler, Cutpurse, Hedge Scholar, Silver Tongue. Decision: the tavern names stand, because "Silver Tongue" already names perk 14 in `progression.md` and the Silver Tongue Lozenge relic, and Tobin's tale fragments use "a dockhand". `meta-progression.md` should rename Brawler to Dockhand and Silver Tongue to Travelling Player. Tavern now points to meta progression for the unlockable backgrounds.

### C7. XP pacing against run-map frequencies and enemy base_xp (checked, no change to multipliers)

`progression.md` F4 reproduces its own targets (levels 4, 7, 9) from n_F 3, n_E 0.7, e 6, x_e 6. A uniformly random path through `run-map.md` weights gives n_F 3.34 / 3.17 / 3.11 and n_E 0.37 / 0.49 / 0.60, so 311, 547 and 799 XP per act: levels 4, 6 and 8 at the act ends (1 XP and 25 XP short of 7 and 9). `enemies.md` base_xp matches the guide values (6 standard, 8 tank or area denial, 3 per rat, 40 elite, 120 boss) and every quoted per-act XP figure (11, 14, 15, 20, 70, 100, 210, 300) checks out. The gap is one level at most, inside the tolerance, so `act_xp_mult` and base_xp references are unchanged. Edits: the guide line now names the 8 XP enemies (it said "caster 8" while the Choir Wisp caster is 6), and F4 gained a cross-check paragraph naming Elites as the pacing lever.

### C8. Weapon and spell tables disagree (open, handed to the weapons-and-relics owner)

`combat.md` R6 and R7 declare themselves the single owner of weapon moves and spell numbers, at the 48 px scale. The `weapons-and-relics.md` tables still carry different and prototype-scale numbers, for example: Shortsword hitbox 32 x 22 against 64 x 44; Warhammer light 22, 34 against 18, 30 and run speed 135 px/s against 270; dagger light hits 7 against 6; Spear pogo bounce 300 against 600 px/s; Firebolt 300 px/s, 30 damage against 600 px/s, 22; Frost Nova radius 64 against 112 px; Blink 96 against 160 px; frame data and cooldowns differ throughout. The registry uses the `combat.md` values and says so. The other agent should replace those tables with references to `combat.md`.

### C9. Gold tier table incomplete (open, handed to the run-economy owner)

`run-economy.md` lists no gold tier for Cinder Guest (3), Hollow Cantor (20), the Rat King or the Lantern-Keeper (50), which `enemies.md` defines. Its Elite room model also assumes 3 support adds where `progression.md` F4 assumes 4.

### C10. Run map (no change)

Every pixel value in `run-map.md` is on the 640 by 360 map screen (screen space), so nothing was doubled. Its F2 (about 3.7 combat nodes per Act 1 path) matches my recomputation (3.71).

### C11. Registry populated

`design/registry/entities.yaml`: 20 enemy, elite and boss entities (home-act hp and damage, base_xp, gold tier), 5 weapons, 13 formulas (damage, attack roll result, crit threshold, skill check, save DC, Fortune row, XP curve, kill XP, M_act, M_price, price, E_gold, E_run) and 12 constants (crit cap, crit and fumble multipliers, DC tiers, stat names, Luck max, Fortune pity, Fortune bonus range, act XP multipliers, level targets, player scale, run speed).

## Open questions for the owner

1. **Tavern walk length.** Widen the Hollow Flagon (for example to 96 tiles) to restore a 5 s or longer walk, or keep 3.8 s for faster restarts?
2. **Fortune bonus F.** Approve a forge line that grants it (suggested two ranks), or drop F from both docs?
3. **Tale Embers.** Does a Tale's first completion pay 20 Embers? If yes, `meta-progression.md` `E_run` must add it; if no, tavern-hub drops the line.
4. **Background names.** Confirm Dockhand and Travelling Player over Brawler and Silver Tongue.
5. **Pacing intent.** Should an Elite-avoiding player reach levels 4, 7, 9 (raise Act 2 and 3 multipliers to about 1.8 and 2.6), or is one level under target the intended cost of avoiding Elites (current decision)?
6. **Enemies per Fight room (e = 6).** Taken from `progression.md` and `run-economy.md`; not re-checked against `rooms-and-floors.md` budgets in this pass.
