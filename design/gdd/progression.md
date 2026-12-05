# Character Progression (XP, Levels, Perks)

> **Status**: Designed
> **Author**: Christian + Claude agents
> **Last Updated**: 2026-12-05
> **Last Verified**: 2026-12-05
> **Implements Pillar**: Every night is a different tale (perk choices make builds differ); supports the core fantasy "from nobody to legend within a night"

## Summary

Within-run growth: XP from kills, room clears and events; a level curve from 1 to a cap of 10; a level-up that adds max HP at once and then, when the room is safe, pauses to offer 1 of 3 perks; Training stat increases at levels 3, 6 and 9; and a pool of 18 perks drawn by weighted rarity. Everything resets when the run ends.

> **Quick reference**: Layer: `Feature` · Priority: `MVP` · Key deps: `Combat`, `Enemies`, `d20 Resolution`, `HUD and Menus`

## Overview

Every run starts at level 1 with 100 max HP. Killing enemies, clearing rooms and passing event checks grant XP; reaching the threshold for the next level (20 x level^1.5, rounded) raises max HP by 10 and queues a perk choice. The choice opens once the room has no living enemies, pauses the game and offers three perks drawn by a rarity roll that favours rarer perks at higher levels. Levels 3, 6 and 9 also grant +1 to a stat of the player's choice. A typical route ends Act 1 at level 4, Act 2 at level 7 and Act 3 at level 9; routes heavy with fights and elites reach the cap of 10. Gold, Embers and meta upgrades are not XP and live in `design/gdd/run-economy.md` and `design/gdd/meta-progression.md`.

## Player Fantasy

"I walked in a nobody and I am leaving a legend." Each level should feel like a small reward the moment it lands (a chime, a heal, a bigger HP bar) and a real decision a few seconds later. Perk cards should read like tavern boasts: short, concrete, with numbers.

## Detailed Design

### Core Rules

**R1. Run start.** Level 1, XP 0, max HP 100, stats +0 plus the tavern Background +1 (`design/gdd/tavern-hub.md`), no perks.

**R2. XP sources.**

| Source | XP | Notes |
| - | - | - |
| Enemy kill | `base_xp x act_mult` (F2) | base_xp per enemy in `data/enemies.json` (`design/gdd/enemies.md`); guide values: swarm fodder 3 (per rat), standard 6, tank or area denial 8 (Mould Caster, Drowned Thrall, Card Knight), elite 40, boss 120 |
| Fight room cleared | `10 x act_mult` | Awarded when the last wave dies |
| Elite room cleared | `20 x act_mult` | In addition to the elite's kill XP |
| Successful event skill check | `5 x act_mult` | Unless the event authors its own XP (`design/gdd/events.md`) |
| Summoned or split enemies | 0 | Enemies flagged `no_xp` (prevents farming spawners) |

`act_mult` is 1.0, 1.75 and 2.5 for Acts 1, 2 and 3. XP is awarded in full on the kill frame and shown as a "+6 XP" tick by the XP bar.

**R3. Level curve.** XP to go from level L to L+1 is `round(20 x L^1.5)`; surplus XP carries over. Cap: level 10. At the cap the bar shows MAX and further XP is discarded.

| From level | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 |
| - | - | - | - | - | - | - | - | - | - |
| XP to next | 20 | 57 | 104 | 160 | 224 | 294 | 370 | 453 | 540 |
| Total to reach next | 20 | 77 | 181 | 341 | 565 | 859 | 1229 | 1682 | 2222 |

**R4. Level-up, immediate part.** On crossing a threshold, during combat or not: level +1, max HP +10 and current HP +10, "LEVEL UP" text over the player with a chime, and one pending choice is queued. No pause. One large XP gain can cross several thresholds; each queues its own choice.

**R5. Level-up, choice part.** Pending choices open when the current room has no living enemies and no wave left to spawn, or at once if XP was gained outside combat (events, map). After a boss, they open before the boss reward. The game is paused (player-controller.md Locked). For each pending level, in order:
1. If the new level is 3, 6 or 9, a **Training** card first: +1 to Might, Finesse, Wits or Charm. A stat already at +5 is greyed out.
2. Three **perk cards** (R6). The player must take one; there is no skip. Each card shows name, rarity frame, effect with numbers, and current stacks ("1 of 3").

**R6. Shortlist draw.** For each of the 3 slots, from the `perks` stream (`design/gdd/d20-resolution.md` R12): roll a rarity by the weights in F3 among rarities that still have an eligible perk not already in this shortlist; then pick uniformly among those perks. A perk is eligible while its stacks are below its maximum and its condition (table below) holds. **Rare pity**: if none of the previous 3 shortlists in this run contained a Rare, slot 3 is forced Rare (when one is eligible). If fewer than 3 perks are eligible in total, show those; if none, the card "Seasoned: +10 max HP" is shown instead.

**R7. Perks.** Data in `data/perks.json`. Rationale for size: a Common is worth roughly 0.8 of a stat point (8% damage against 10% per stat point, F1 of combat.md), an Uncommon about 1.5 points or a new rule, a Rare a build-defining rule.

| # | Perk | Rarity | Max stacks | Effect per stack | Condition |
| - | - | - | - | - | - |
| 1 | Iron Constitution | Common | 3 | +15 max HP and heal 15 | None |
| 2 | Keen Edge | Common | 3 | +8% damage (combat.md P) | None |
| 3 | Light Feet | Common | 2 | +12% roll and air dash speed (player-controller.md F2) | None |
| 4 | Deep Reserves | Common | 2 | +20 max mana (combat.md F3) | None |
| 5 | Hearty Meal | Common | 2 | Heal 8% max HP when a Fight or Elite room is cleared | None |
| 6 | Quick Study | Common | 1 | +15% XP from all sources | Level 5 or lower |
| 7 | Light Fingers | Common | 2 | +15% gold from all sources (`design/gdd/run-economy.md`) | None |
| 8 | Old Hand | Common | 2 | +1 situational bonus on all skill checks (not saves) | None |
| 9 | Lucky Charm | Uncommon | 1 | Gain 1 Luck token now and 1 at the start of each later act (max 3 held) | None |
| 10 | Graceful Recovery | Uncommon | 1 | Fumbles deal full damage (still no knockback or stagger) | None |
| 11 | Deflection | Uncommon | 1 | Cut arrows fly back at 2x speed and deal 1.5x their damage to enemies | None |
| 12 | Shrug It Off | Uncommon | 2 | 10% damage reduction (combat.md F7, cap 50%) | None |
| 13 | Arcane Echo | Uncommon | 2 | Spells cost 20% less mana (minimum 50%) | A spell is equipped |
| 14 | Silver Tongue | Uncommon | 1 | Advantage on Charm checks | None |
| 15 | Eagle Eye | Rare | 1 | Crit range +1 (cap 17-20) | Crit range not already 17-20 |
| 16 | Fate's Favour | Rare | 1 | Advantage on all saving throws | None |
| 17 | Last Stand | Rare | 1 | Once per act, a hit that would kill leaves you at 1 HP with 1.0 s invulnerability | None |
| 18 | Brutal Critical | Rare | 1 | Crits deal x2.5 damage instead of x2 | None |

Total stack capacity is 29, more than the 9 picks a capped run can make, so the pool cannot run dry in normal play.

**R8. Stats.** Sources of stat increases in a run: Background +1 (tavern), Training +1 at levels 3, 6 and 9, and relics (`design/gdd/weapons-and-relics.md`). Hard cap +5 per stat. Effects: Might (melee and heavy damage, Might checks), Finesse (crit range at +3, roll and dash speed, Finesse checks), Wits (spell power, mana, Wits checks, trap saves), Charm (merchant prices, Charm checks).

**R9. Run end.** Death or victory clears level, XP, perks and Training. The run summary and notice board record the final level (`design/gdd/hud-and-menus.md`).

### States and Transitions

| State | Entered when | Exits to |
| - | - | - |
| Accruing | Run start; after a choice resolves | Pending (threshold crossed) |
| Pending | One or more choices queued; combat continues | Choosing (room clear or out of combat) |
| Choosing | Game paused, cards shown | Choosing (next queued level) or Accruing |
| Capped | Level 10 reached and no choices pending | Terminal until run end |

### Interactions with Other Systems

- **Combat** sends `enemy_killed(enemy_id)`; receives Keen Edge, Brutal Critical, Graceful Recovery, Shrug It Off, Arcane Echo, Deep Reserves, Deflection, Last Stand modifiers.
- **Enemies** own `base_xp` and the `no_xp` flag.
- **Rooms and Run Map** (`design/gdd/rooms-and-floors.md`, `design/gdd/run-map.md`) send `room_cleared(type, act)`.
- **Events** send check results; may grant XP or perks directly.
- **d20 Resolution** supplies the `perks` stream and applies Old Hand, Silver Tongue, Fate's Favour, Eagle Eye, Lucky Charm.
- **Player Controller** reads Light Feet and max HP.
- **Run Economy** applies Light Fingers.
- **HUD and Menus** draw the XP bar, level number, LEVEL UP text and the choice screen.

## Formulas

### F1. XP to next level

`xp_next(L) = round(20 x L^1.5)` for L 1 to 9

| Symbol | Type | Range | Description |
| - | - | - | - |
| L | int | 1 to 9 | Current level |
| xp_next | int | 20 to 540 | XP needed for L+1 |

Output range 20 (L 1) to 540 (L 9); bounded by the cap. Exponent 1.5 makes each level cost more while act multipliers make XP income grow faster, so levels arrive at a steady 2 to 3 per act. Example: L 4: 20 x 8 = 160.

### F2. Kill XP

`xp = round(base_xp x act_mult x (1 + 0.15 x q))`

| Symbol | Type | Range | Description |
| - | - | - | - |
| base_xp | int | 0 to 120 | Per enemy (enemies.md) |
| act_mult | float | 1.0, 1.75, 2.5 | Act scaling |
| q | int | 0 or 1 | Quick Study held |
| xp | int | 0 to 345 | Awarded XP |

Example: Act 2 standard enemy with Quick Study: round(6 x 1.75 x 1.15) = round(12.075) = 12.

### F3. Rarity weights

`W_R = 8 + 2L`; `W_U = 30`; `W_C = 62 - 2L`; `P(slot is Rare) = W_R / 100`; `P(at least one Rare in 3) ≈ 1 - (1 - W_R/100)^3`

| Symbol | Type | Range | Description |
| - | - | - | - |
| L | int | 2 to 10 | Level just reached |
| W_C, W_U, W_R | int | 42 to 58, 30, 12 to 28 | Weights (sum always 100) |

| Level reached | 2 | 5 | 8 | 10 |
| - | - | - | - | - |
| Common / Uncommon / Rare | 58 / 30 / 12 | 52 / 30 / 18 | 46 / 30 / 24 | 42 / 30 / 28 |
| At least one Rare offered | 32% | 45% | 56% | 63% |

The pity rule raises the floor: the chance of 3 shortlists in a row without a Rare at level 5 is (0.82^3)^3 = 17%, which the forced slot removes.

### F4. Expected XP per act (pacing check)

`XP_act = act_mult x (n_F x (e x x_e + 10) + n_E x (40 + 4 x x_e + 20) + 120 + 6)`

| Symbol | Type | Range | Description |
| - | - | - | - |
| n_F | float | 2 to 5 | Fight rooms on the route |
| n_E | float | 0 to 2 | Elite rooms on the route |
| e | int | 4 to 9 | Enemies per Fight room (enemies.md and rooms-and-floors.md) |
| x_e | float | 6 | Average standard enemy base XP |

Typical route (n_F 3, n_E 0.7, e 6): 322.8 per act at mult 1.0. Cumulative: Act 1 323 (level 4), Act 2 888 (level 7), Act 3 1695 (level 9). Aggressive route (n_F 5, n_E 2): 524 per act at mult 1.0, cumulative 524, 1441, 2751: level 10 is reached mid-Act 3. Picks per run: 8 (typical) to 9 (cap).

**Cross-check with `run-map.md` (2026-12-05).** A uniformly random path through the run-map type weights (`run-map.md` F1, F2) has n_F 3.34 / 3.17 / 3.11 and n_E 0.37 / 0.49 / 0.60 in Acts 1 to 3. With e 6 and the `base_xp` values of `enemies.md` (average x_e 6) this gives 311, 547 and 799 XP per act: cumulative 311 (level 4), 858 (level 6, 1 XP short of 7) and 1657 (level 8, 25 XP short of 9). The typical route above (n_F 3, n_E 0.7) is a player who takes roughly one Elite every act and a half; a player who avoids Elites ends Acts 2 and 3 one level under target, inside the one-level tolerance, so `act_xp_mult` and the `base_xp` references are unchanged. Elites are the pacing lever: each Elite room is worth 84, 147 and 210 XP in Acts 1 to 3.

### F5. Max HP

`HP_max = 100 + 10 x (L - 1) + 15 x s_IC + H_other`

| Symbol | Type | Range | Description |
| - | - | - | - |
| L | int | 1 to 10 | Level |
| s_IC | int | 0 to 3 | Iron Constitution stacks |
| H_other | int | 0 to 60 | Relics and meta upgrades (weapons-and-relics.md, meta-progression.md) |
| HP_max | int | 100 to 295 | Maximum HP |

Example: level 7 with two Iron Constitution: 100 + 60 + 30 = 190.

## Edge Cases

- **XP crosses two thresholds at once** (boss kill): two queued choices, each opened in turn; a Training card appears only for levels 3, 6, 9.
- **Player dies on the same frame as the killing blow**: the kill XP is recorded for the run summary; no level-up effects apply and no choice opens.
- **Level-up during a roll panel or event**: the choice opens after the panel closes.
- **Quit during the choice screen and reload**: the node restarts from its saved stream states, so the same shortlist is offered (d20-resolution.md R13).
- **Rarity has no eligible perks**: its weight is treated as 0 for that slot.
- **Eagle Eye when the range is already 17-20**: not eligible, so never offered.
- **Lucky Charm at 3 tokens held**: the immediate token is lost, shown as "Luck full".
- **Last Stand and a saving throw on the same lethal hit**: the save resolves first; Last Stand only triggers if the result is still lethal. Resets at the start of each act.
- **Training with all four stats at +5**: card skipped.
- **Arcane Echo held, spell later swapped away**: effect stays and applies to the next spell.
- **Level 10 reached with a choice pending**: the choice still opens.

## Dependencies

| System | Direction | Nature |
| - | - | - |
| `design/gdd/combat.md` | bidirectional | Kill events in; perk modifiers out |
| `design/gdd/enemies.md` | depends on | `base_xp`, `no_xp` |
| `design/gdd/d20-resolution.md` | bidirectional | `perks` stream; perk effects on checks, saves, crits, Luck |
| `design/gdd/player-controller.md` | depended on by | Light Feet, max HP, Last Stand hook |
| `design/gdd/events.md` | bidirectional | Check results in; event XP and perk grants |
| `design/gdd/run-economy.md` | depended on by | Light Fingers gold bonus |
| `design/gdd/weapons-and-relics.md` | depends on | Relic stat and HP bonuses |
| `design/gdd/run-map.md`, `design/gdd/rooms-and-floors.md` | depends on | Room clear and act signals |
| `design/gdd/tavern-hub.md` | depends on | Background stat |
| `design/gdd/hud-and-menus.md` | depended on by | XP bar, choice screen, run summary |
| `design/gdd/input-and-controls.md` | depends on | Card navigation and confirm |
| `design/gdd/game-data.md` | depends on | `data/perks.json`, `data/balance.json` section `progression` |

## Tuning Knobs

All in `data/balance.json` section `progression` unless noted.

| Knob | Default | Safe range | Affects |
| - | - | - | - |
| `xp_base` / `xp_exponent` | 20 / 1.5 | 15 to 30 / 1.3 to 1.8 | Level pace |
| `level_cap` | 10 | 8 to 12 | Run power ceiling |
| `hp_per_level` | 10 | 8 to 15 | Survivability growth |
| `act_xp_mult` | 1.0 / 1.75 / 2.5 | keep increasing | Levels per act |
| `room_clear_xp` / `elite_clear_xp` / `check_xp` | 10 / 20 / 5 | 0 to 30 | Non-kill XP share |
| `training_levels` | 3, 6, 9 | any 2 to 4 levels | Stat growth |
| `rarity_rare_base` / `rarity_rare_per_level` | 8 / 2 | 4 to 12 / 1 to 3 | Rare frequency |
| `rare_pity_shortlists` | 3 | 2 to 5 | Rare drought limit |
| `shortlist_size` | 3 | 2 to 4 | Choice breadth |
| Perk rows (R7) | `data/perks.json` | per table | Perk power |

## Visual/Audio Requirements

Level-up: a rising chime, a gold ring around the player and a brief HP bar glow. Rarity frames: Common pewter, Uncommon green-bronze, Rare gold.

## Game Feel

The choice screen must accept input within 0.3 s of opening and close within 0.2 s of confirming.

## UI Requirements

XP bar under the mana bar with the level number; LEVEL UP text; choice screen with 3 cards navigable by gamepad, keyboard and touch (`design/gdd/hud-and-menus.md`).

## Cross-References

Shared brief (HP +10 per level, cap 10, XP formula, 1 of 3 perks); `design/game-brief.md` first minute (first level-up after the first room).

## Acceptance Criteria

1. `xp_next` returns 20, 57, 104, 160, 224, 294, 370, 453, 540 for levels 1 to 9 (unit test).
2. With 15 XP held, a 10 XP gain at level 1 gives level 2 with 5 XP carried over.
3. At level-up, max HP and current HP both rise by 10 on the same frame, with no pause.
4. The choice screen never opens while a living enemy is in the room; it opens within 0.5 s of the last enemy dying.
5. Reaching levels 3, 6 and 9 shows a Training card before the perk cards; other levels do not.
6. Over 10,000 seeded shortlists at level 5 with all perks eligible, Rare slot frequency is 18% plus or minus 1% before pity.
7. No shortlist ever contains the same perk twice or a perk at its max stacks.
8. After 3 shortlists without a Rare, the 4th always contains one.
9. At level 10 further XP leaves level and XP unchanged and the bar shows MAX.
10. A simulated typical route (F4 inputs) ends Act 1 at level 4 and Act 3 at level 9.
11. Dying clears level, XP, perks and Training; the next run starts at level 1 with 100 max HP.

## Open Questions

- Should a Luck token buy a shortlist reroll? Would deepen Pillar 2; test after MVP.
- Should meta upgrades (forge) add perks to the pool over time? Owner: `design/gdd/meta-progression.md`.
