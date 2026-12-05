# d20 Resolution

> **Status**: Designed
> **Author**: Christian + Claude agents
> **Last Updated**: 2026-12-05
> **Last Verified**: 2026-12-05
> **Implements Pillar**: The dice tell the story (primary); Every hit lands (attack rolls never decide whether a hit connects)

## Summary

One shared service that rolls every d20 in the game: attack rolls (crit, normal, fumble), skill checks, saving throws and the Fortune Roll. It owns advantage, disadvantage, Luck tokens, both pity rules, the seeded random streams and the rules for how a roll is shown.

> **Quick reference**: Layer: `Core` · Priority: `MVP` · Key deps: `Game Data`, `Save and Settings`, `HUD and Menus`

## Overview

Every random outcome the player is meant to notice goes through one d20 service. In combat, the hitbox decides whether a swing connects and the d20 only decides how well it lands: 20 (or the widened crit range) is a critical, 1 is a fumble, anything else is a normal hit. Out of combat, events and merchants call skill checks (d20 + stat modifier + bonuses against a Difficulty Class), and hazards call saving throws. Luck tokens let the player reroll a failed check. Advantage and disadvantage come from perks, relics, banes and events. All rolls are drawn from named, seeded streams derived from one run seed, so a seed plus the same inputs reproduces the same run. The Fortune Roll at Sister Ysolde's table uses the same service; its prize table belongs to `design/gdd/tavern-hub.md`.

## Player Fantasy

"The dice are on my side tonight, and when they are not, I can see exactly why." The player should feel the drama of a natural 20 landing on a boss and the groan of a fumble, but never feel cheated: every check lists its modifiers, a fumble can never follow a fumble, and good play (stats, perks, Luck) visibly tilts the odds. Pillar 2 design test: every roll shows its modifiers, and no single roll ends a run.

## Detailed Design

### Core Rules

**R1. The die.** A d20 is a uniform integer 1 to 20 drawn from the stream named for the roll's category (R12). The face shown is the *natural* roll.

**R2. Stats.** Might, Finesse, Wits, Charm each have a modifier from -1 to +5 (clamped). The Newcomer starts at +0 in all four, plus +1 to the stat chosen as Background in the tavern. Sources that would push a stat above +5 are wasted; the HUD shows "(max)".

**R3. Skill checks.** `total = natural + stat modifier + situational bonus` (situational bonus clamped to -5..+5, see F1). Success if `total >= DC`. Natural 20 always succeeds; natural 1 always fails. DC tiers: Easy 8, Medium 12, Hard 16, Heroic 20. Which stat and DC a check uses is authored per check in `data/events.json` (`design/gdd/events.md`) or by the merchant (`design/gdd/run-economy.md`).

**R4. Attack rolls.** One d20 per swing, rolled on the first frame of the swing's active phase (one roll per spell cast for damaging spells, see `design/gdd/combat.md`). The result applies to every target that swing hits. Attack rolls have no DC and no modifier: they never decide whether a hit connects.
- `natural >= crit_threshold` (F3): **critical**. Damage x2, knockback x1.5, extended hit-stop (combat.md).
- `natural == 1`: **fumble**. Half damage, no knockback, no stagger, no hit-stop.
- Otherwise: **normal** hit.
- Crit range: base 20. Widened by 1 at Finesse +3 or higher, by 1 for Twin Daggers, and by relics or perks (`design/gdd/weapons-and-relics.md`, `design/gdd/progression.md`). Never wider than 17-20.

**R5. Fumble pity.** A fumble cannot follow a fumble. If the previous attack roll's kept result was a natural 1 and the new kept result is also 1, the roll is redrawn from the same stream until it is not 1. The "previous attack roll" persists across rooms and nodes for the whole run and is saved with the run. Enemy attacks never roll (Pillar 1: enemy threat must be readable, not random).

**R6. Saving throws.** Hazards flagged `save` in data (traps, spell blasts, boss specials) call `d20 + stat modifier + situational bonus` against the hazard's save DC (F5). The stat is named per hazard (`save_stat`); default Wits for traps and spell blasts, Might for shoves and grabs, Finesse for falling debris. Success applies the hazard's `on_save` result: `half` (half damage, rounded down, minimum 1) or `negate` (effect avoided). Natural 20 and natural 1 rules apply. A hazard that touches the player while invulnerable (roll i-frames, hurt invulnerability) never calls a save.

**R7. Advantage and disadvantage.** Advantage: roll two d20, keep the higher. Disadvantage: keep the lower. Sources (perks, relics, banes, events) each grant one or the other for a named roll category (`attack`, `check:<stat>`, `check:any`, `save`, `fortune`). They do not stack: any number of advantage sources gives one extra die. If at least one advantage and at least one disadvantage source apply, they cancel and one die is rolled. Both dice are always shown; natural 20 and 1 rules and pity apply to the kept die.

**R8. Luck tokens.** Maximum 3 held. Each run starts with 1 (granted when the run is created, R13). Gained at Hearth nodes and some events (`design/gdd/run-economy.md`, `design/gdd/events.md`). Spending: after a **failed** skill check or saving throw shown in a roll panel (R10), the player may spend 1 token to reroll the whole roll (both dice if advantage or disadvantage applied). The new result must be taken. Repeat while tokens remain. Exception, the Fortune Roll: the run's starting token may reroll it once, whatever the result, and the second result stands (`design/gdd/tavern-hub.md`). Luck tokens cannot reroll attack rolls or real-time saves (R10). Tokens gained at 3 held are lost, and the gain popup says "Luck full".

**R9. No roll ends a run.** Event and check consequences may cost HP but cannot reduce HP below 1 (events.md enforces). A failed real-time saving throw deals the hazard's full damage, which enemies.md and rooms-and-floors.md must author at no more than 35% of the expected player max HP for that act (F5 note).

**R10. How rolls are shown.** Three presentations:
- **Roll panel** (skill checks, saves inside events, merchant checks). The game pauses. (The Fortune Roll uses Ysolde's physical die and result plate from `design/gdd/tavern-hub.md`, which must list the same terms.) A large die tumbles for 0.6 s and lands on the natural; any second die (advantage or disadvantage) lands beside it and the dropped die greys out. Modifier lines appear one by one every 0.15 s: stat ("+2 Wits"), each perk or relic by its own name ("+1 Old Hand"), situational lines, then the total against the DC. Banner: SUCCESS or FAILURE, plus "NATURAL 20" or "NATURAL 1" when it applies. On failure with tokens held: buttons "Spend Luck (n left)" and "Accept". Any input after 0.3 s skips the animation to the final state.
- **Real-time save pop-up** (hazards during combat). No pause. A small die icon above the player for 0.8 s: "SAVE 15 vs 12: HALF". Luck cannot be spent (a pause mid-fight breaks Pillar 1).
- **Attack roll text**. Normal hits show nothing by default. Crit on a natural 20: gold "NAT 20! CRIT". Crit inside a widened range: gold "CRIT (18)". Fumble: grey "Fumble...". Setting "Show every attack roll" (`design/gdd/hud-and-menus.md`) adds the natural as small white text over each hit spark.

**R11. Fortune Roll.** One d20 per run at Sister Ysolde's table, required before the cellar door opens. The row is found by F4: a natural 20 is always row 20 (major boon) and nothing else reaches it; otherwise `natural + pity + fortune bonus`, clamped to 1..19. The Fortune bonus F (0 to 2) is bought in meta progression (`design/gdd/meta-progression.md`). Bands: row 1 Cursed, 2-7 minor bane, 8-13 minor boon, 14-19 boon, 20 major boon. Row contents, the die animation and the result plate are in `design/gdd/tavern-hub.md`; this document owns the arithmetic, stream and pity. **Pity**: a result in rows 1 to 7 is "bad"; when the bad streak is 2, the next roll gets +5 (so a natural 1 lands on row 6 at F 0), and the streak resets to 0 after any roll that used the bonus or any result of 8 or more. **Luck**: the run's starting Luck token may reroll the Fortune Roll once, whatever the result (R8); the reroll keeps the first roll's pity, and the second result stands. The streak updates once, from the result that stands. The streak is stored in `user://save.json` and survives across runs. The result is saved the moment the die lands.

**R12. Seeded streams.** Each run has one `run_seed` (64-bit integer, shown as an 8-character code on the run summary and pause menu). Each category draws from its own generator, seeded from the run seed and the stream name (F6), so extra swings in a fight never change the map, loot or event rolls. Streams: `map`, `rooms`, `loot`, `perks`, `attack`, `checks` (skill checks and saves), `fortune`, `events`, `ai`. Cosmetic randomness (particle spread, shake jitter, idle animations) uses an unseeded generator so visual settings never shift a game roll.

**R13. Seed lifecycle.** A run seed is created when the player arrives at the bar at the start of a night (new profile or after the bell), so the Tale offers and Fortune Roll are already seeded. The Luck pool (1 token) is created at the same moment. At each map node the state of every stream is written to the run save (`design/gdd/save-and-settings.md`); reloading restores those states, so quitting on a failed check and reloading produces the same failure for the same inputs.

### States and Transitions

| Roll state | Entered when | Exits to |
| - | - | - |
| Idle | No roll pending | Rolling (a system requests a roll) |
| Rolling | Dice drawn from stream; panel animates (0.6 s, skippable after 0.3 s) | Resolved |
| Resolved | Total compared with DC or band | Luck Offer (failure, tokens > 0, panel roll) or Applied |
| Luck Offer | Player chooses | Rolling (spend) or Applied (accept) |
| Applied | Result returned to caller, roll logged | Idle |

Attack rolls skip the panel: Idle, Rolling (instant), Applied in one frame.

### Interactions with Other Systems

- **Combat** (`design/gdd/combat.md`) calls `roll_attack()` per swing and per damaging spell; receives `crit | normal | fumble` and the natural.
- **Events** (`design/gdd/events.md`) and **Run Economy** (`design/gdd/run-economy.md`) call `roll_check(stat, dc, sources)`.
- **Enemies** (`design/gdd/enemies.md`) and rooms flag hazards with `save`, `save_stat`, `save_dc`, `on_save`.
- **Weapons and Relics** and **Progression** register crit-range widening and advantage sources.
- **Tavern Hub** (`design/gdd/tavern-hub.md`) calls `roll_fortune()` and owns its prize table.
- **HUD and Menus** (`design/gdd/hud-and-menus.md`) draws the roll panel, pop-ups and Luck counter.
- **Save** stores stream states, Luck tokens, last attack natural and the Fortune bad streak.

## Formulas

### F1. Skill check and save total

`total = n + M + clamp(B, -5, 5)`; success = `n == 20 or (n != 1 and total >= DC)`

| Symbol | Type | Range | Description |
| - | - | - | - |
| n | int | 1 to 20 | Kept natural roll |
| M | int | -1 to +5 | Stat modifier |
| B | int | unbounded sum, clamped -5 to +5 | Situational bonuses (perks, relics, banes, event context) |
| DC | int | 8, 12, 16, 20 (saves up to 20) | Difficulty Class |
| total | int | -5 to 30 | Compared with DC |

Output range: -5 (n 1, M -1, B -5) to 30 (n 20, M +5, B +5). The B clamp stops stacking bonuses from trivialising Heroic checks: at M +5, B +5 a Heroic DC 20 still needs n 10 (55%).

### F2. Chance of success

`r = DC - M - clamp(B, -5, 5)`; `p = clamp((21 - r) / 20, 0.05, 0.95)`; with advantage `p_adv = 1 - (1 - p)^2`; with disadvantage `p_dis = p^2`; with k Luck rerolls `p_luck = 1 - (1 - p)^(k + 1)`

| Symbol | Type | Range | Description |
| - | - | - | - |
| r | int | -2 to 26 | Natural needed |
| p | float | 0.05 to 0.95 | Single-die success chance (clamp is the natural 1 and 20 rule) |
| k | int | 0 to 3 | Luck tokens the player will spend |

Example: Wits +2, a +1 relic, Hard DC 16: r = 13, p = 8/20 = 0.40; advantage 0.64; disadvantage 0.16; one Luck token 0.64; two tokens 0.784.

### F3. Crit threshold and expected attack multiplier

`W = (Finesse >= 3 ? 1 : 0) + W_weapon + W_relic + W_perk`; `C = max(17, 20 - W)`; `p_crit = (21 - C) / 20`; `E = p_crit * X_crit + p_fum * X_fum + (1 - p_crit - p_fum) * 1`

| Symbol | Type | Range | Description |
| - | - | - | - |
| W | int | 0 to 5+ | Total crit widening |
| C | int | 17 to 20 | Lowest natural that crits |
| p_crit | float | 0.05 to 0.20 | Crit chance per swing (no advantage) |
| p_fum | float | 1/21 (about 0.048) | Long-run fumble rate with pity: f = (1 - f)/20 gives f = 1/21 |
| X_crit | float | 2.0 (2.5 with Brutal Critical perk) | Crit damage multiplier |
| X_fum | float | 0.5 (1.0 with Graceful Recovery perk) | Fumble damage multiplier |
| E | float | about 1.03 to 1.30 | Expected damage multiplier per swing |

Output range: E minimum 1.026 (C 20: 0.05 x 2 + 0.048 x 0.5 + 0.902), maximum 1.300 (C 17, X_crit 2.5, X_fum 1.0: 0.5 + 0.048 + 0.752). Bounded; no unusable values. With advantage on attack rolls, `p_crit = 1 - (1 - p_crit)^2` and `p_fum = 1/400`.

Example: Twin Daggers (W_weapon 1) at Finesse +3 (1): W = 2, C = 18, p_crit = 0.15, E = 0.15 x 2 + 0.048 x 0.5 + 0.802 = 1.126.

### F4. Fortune Roll

`row = 20 if n == 20, else clamp(n + P + F, 1, 19)` where `P = 5 if bad_streak >= 2 else 0` (same formula as `design/gdd/tavern-hub.md` Formulas)

| Symbol | Type | Range | Description |
| - | - | - | - |
| n | int | 1 to 20 | Natural (advantage allowed from `fortune` sources) |
| P | int | 0 or 5 | Pity bonus |
| F | int | 0 to +2 | Fortune bonus from meta upgrades (`design/gdd/meta-progression.md`) |
| bad_streak | int | 0 to 2 | Consecutive standing rows 1 to 7 (after any Luck reroll); reset to 0 by a row of 8 or more or by any roll that used P |
| row | int | 1 to 20 | Table row; clamped so bonuses never reach the major boon |

Output range 1 to 20, bounded by the clamp. Distribution with P 0, F 0: Cursed 5%, minor bane 30%, minor boon 30%, boon 30%, major boon 5%. Bad chance 35%; two bad in a row 12.25%. With P 5 (F 0): Cursed 0%, minor bane 10% (n 1 or 2), minor boon 30% (n 3 to 8), boon 55% (n 9 to 19), major boon 5%. With F 2 (P 0): Cursed 0% (any F of 1 or more makes row 1 unreachable), minor bane 25% (n 1 to 5), minor boon 30%, boon 40%, major boon 5%. Example: two minor banes in a row, then n = 11: row 16, a boon; streak resets to 0.

### F5. Saving throw DC

`DC_save = min(20, D_hazard + 2 * (act - 1))`

| Symbol | Type | Range | Description |
| - | - | - | - |
| D_hazard | int | 8 to 16 | Base DC in hazard data; default 12 |
| act | int | 1 to 3 | Current act |
| DC_save | int | 8 to 20 | Final DC |

Example: Mould Caster spore burst, D 12, act 1: DC 12. Player Wits +1: p = (21 - 11)/20 = 0.50. Full damage cap guideline: `hazard_full_damage <= 0.35 * (100 + 10 * (L_expected - 1))` with L_expected 4, 7, 9 for acts 1, 2, 3 (`design/gdd/progression.md`), giving 45, 56, 63 HP.

### F6. Stream seed

`stream_seed = fnv1a_64(str(run_seed) + ":" + stream_name)` (a fixed FNV-1a implementation in GDScript, never the engine's `hash()`, which may change between engine versions; seeds are stored as decimal strings per ADR-0004); each stream is an independent `RandomNumberGenerator` with that seed. Inputs: run_seed (any 64-bit integer), stream_name (one of the nine names in R12). Output: 32-bit integer. Example: run_seed 4815162342 and stream "attack" always produce the same sequence of naturals on every platform.

## Edge Cases

- **Advantage and a fumble pity trigger together**: pity checks the kept die. Both dice show 1 after a fumble: both are redrawn.
- **Crit range wider than 17-20 from stacking**: W above 3 is wasted; the HUD crit stat reads "17-20 (max)".
- **Natural 20 against an impossible DC** (total below DC): success, banner "NATURAL 20".
- **Natural 1 with total above DC**: failure, banner "NATURAL 1".
- **Luck offered on a success**: never; the button only appears on failure.
- **Luck token gained mid-panel**: available for the current Luck Offer.
- **Two hazards hit in the same frame**: one save each, in hazard spawn order, one pop-up stacked 10 px above the other.
- **Real-time save while the player dies from the same hit**: the save resolves first; half damage may save the player.
- **Save loaded mid-node**: streams restore to node entry; the fumble pity flag restores too.
- **Fortune Roll with bad_streak 2 and an advantage source**: keep the higher natural, then apply F4 (a kept 20 is row 20).
- **Fortune Luck reroll after a pity roll**: the reroll keeps P = 5; the streak still resets afterwards.
- **Fortune Luck reroll of a bad result that lands on row 8 or more**: only the standing result counts, so the streak resets to 0; the first result never adds to the streak.
- **Player-entered seed** (Open Questions): same rules; streams derive identically.
- **Spell cast with no target hit**: the roll is still consumed and counts for fumble pity, so pity cannot be gamed by whiffing.

## Dependencies

| System | Direction | Nature |
| - | - | - |
| `design/gdd/game-data.md` | depends on | Loads `data/balance.json` section `d20` and hazard fields |
| `design/gdd/save-and-settings.md` | depends on | Persists stream states, Luck, pity flags, Fortune bad streak |
| `design/gdd/hud-and-menus.md` | depends on | Draws roll panel, pop-ups, Luck counter, attack roll text |
| `design/gdd/input-and-controls.md` | depends on | Confirm, cancel and skip inputs in the roll panel |
| `design/gdd/combat.md` | depended on by | Attack rolls for swings and spells |
| `design/gdd/events.md` | depended on by | Skill checks, Luck gains, event saves |
| `design/gdd/enemies.md` | depended on by | Hazard save fields, 35% damage cap guideline |
| `design/gdd/weapons-and-relics.md` | depended on by | Crit widening, advantage sources |
| `design/gdd/progression.md` | depended on by | Perks that alter crits, saves, advantage; perk stream |
| `design/gdd/run-economy.md` | depended on by | Merchant Charm checks, Luck at Hearth, loot stream |
| `design/gdd/tavern-hub.md` | depended on by | Fortune Roll prize table, Background stat |
| `design/gdd/run-map.md` | depended on by | Map stream |

## Tuning Knobs

All in `data/balance.json`, section `d20`.

| Knob | Default | Safe range | Affects |
| - | - | - | - |
| `dc_easy / medium / hard / heroic` | 8 / 12 / 16 / 20 | keep 4 apart | Check difficulty bands |
| `situational_cap` | 5 | 3 to 6 | How far gear can trivialise checks |
| `crit_floor` | 17 | 16 to 19 | Widest crit range |
| `finesse_crit_threshold` | 3 | 2 to 5 | Finesse needed for +1 width |
| `crit_damage_mult` / `crit_knock_mult` | 2.0 / 1.5 | 1.5 to 2.5 / 1.0 to 2.0 | Crit payoff |
| `fumble_damage_mult` | 0.5 | 0.25 to 0.75 | Fumble sting |
| `luck_max` / `luck_start` | 3 / 1 | 2 to 5 / 0 to 2 | Player control over checks |
| `fortune_pity_streak` / `fortune_pity_bonus` | 2 / 5 | 2 to 3 / 3 to 6 | Fortune frustration relief |
| `save_dc_per_act` | 2 | 1 to 3 | Hazard difficulty growth |
| `panel_tumble_s` / `panel_line_s` | 0.6 / 0.15 | 0.3 to 1.0 / 0.05 to 0.3 | Roll panel pacing |

## Visual/Audio Requirements

Die tumble sound with a distinct landing clack; natural 20 gets a bright chime and a gold flash; natural 1 a low wooden thud. Advantage shows two dice of different tint (warm for kept, grey for dropped).

## Game Feel

Crit and fumble text must appear on the same frame as the hit spark. Roll panels must never delay more than 1.5 s before input is accepted.

## UI Requirements

Luck tokens shown as up to 3 coin pips on the HUD. Crit range shown on the character sheet as "Crit 19-20". Specified in `design/gdd/hud-and-menus.md`.

## Cross-References

Shared brief core numbers; `design/gdd/game-concept.md` Pillar 2; prototype `prototypes/feel-room-concept/player.gd` (`swing_roll`).

## Acceptance Criteria

1. With a fixed run seed and a scripted input sequence, two runs produce identical naturals on every stream (unit test over 10,000 draws per stream).
2. Adding 50 extra swings in room 1 does not change any `map`, `loot` or `checks` draw (unit test compares stream outputs).
3. Over 100,000 seeded attack rolls with C 20, no two consecutive kept naturals are both 1, and the fumble rate is 4.76% plus or minus 0.2%.
4. Crit threshold returns 17 for any W of 3 or more; returns 19 for Finesse +3 with no other source.
5. A check with total below DC and natural 20 returns success; total above DC and natural 1 returns failure.
6. Advantage plus disadvantage on the same roll draws exactly one die.
7. Situational bonus +8 is applied as +5 (unit test).
8. The Luck button appears only on failed panel rolls with tokens above 0 and once on the Fortune Roll, and never for attack rolls or real-time saves.
9. Fortune: after two rows of 7 or less, the next roll shows a "pity 5" term; a natural 1 under pity gives row 6, a natural 19 gives row 19, a natural 20 gives row 20; the streak is 0 afterwards.
10. Quitting after a failed event check and reloading the run produces the same natural for the same choice.
11. The roll panel lists every non-zero modifier by source name, and the sum of listed lines equals the total shown.

## Open Questions

- Should players be able to enter a seed for a "Seeded Night", and do such runs count for story flags? Owner: Christian.
- Should Luck be spendable on real-time saves via an optional slow-motion prompt? Deferred to playtest.
