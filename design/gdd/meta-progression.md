# Meta Progression

> **Status**: Designed
> **Author**: Christian + Claude agents
> **Last Updated**: 2026-12-05
> **Last Verified**: 2026-12-05
> **Implements Pillar**: Home between nights; Every night is a different tale

## Summary

Embers are the permanent currency. They are earned for every room, Elite and boss cleared, plus a share of leftover gold, and spent at Brenna's forge on 12 upgrades and 4 weapons that mostly widen options rather than add raw power. Tales and backgrounds unlock through story flags. The core set completes in about 15 runs for a median player.

> **Quick reference**: Layer: `Feature` · Priority: `MVP` · Key deps: `save-and-settings.md, run-economy.md, tavern-hub.md, dialogue-and-story.md, weapons-and-relics.md`

## Overview

At the end of every night (death or victory) the run's Embers are banked and the player walks back into the Hollow Flagon. Brenna Coalhand's forge turns Embers into upgrades: an extra belt slot, a starting spell scroll, a fourth Hearth option, the ability to reroll a relic offer, and the four other weapons. Only two lines add raw power (Mail Shirt and Brenna's Masterwork), and both are capped small. After the forge is exhausted, Embers go to cosmetic tavern renovations and to Pip's one consumable per visit. Story unlocks (Tales, backgrounds) are never bought; they are earned by what happens below.

## Player Fantasy

"One more Ember and Brenna can forge the spear." Every death pays something, and every purchase shows up in the next run as a new choice: a different weapon on the rack, a different option at the Hearth. The player grows in skill and options while the Newcomer stays a level 1 nobody at the start of each night.

## Detailed Design

### Core Rules

**Earning Embers.** Embers accrue during the run (shown on the HUD) and bank at run end. Sources: Fight node cleared 4, Elite cleared 10, Boss beaten 25, each times the act multiplier `M_act` (1, 1.5, 2, as in `run-economy.md`); 5 at every run end ("Mara's tip"); 25 for a won hand; and the gold conversion `E_gold`. Events and Treasure give none. Embers are kept on death (shared brief).

**Brenna's forge (12 upgrades).** Bought in any order once their condition is met; prices fixed.

| # | Upgrade | Embers | Condition | Effect | Kind |
| --- | --- | --- | --- | --- | --- |
| 1 | Belt Pouch | 15 | None | Consumable slots 2 to 3 | Option |
| 2 | Mail Shirt (3 ranks) | 15 / 45 / 90 | None | +10 max HP per rank | Raw power |
| 3 | Spare Scroll Case | 30 | None | Start each run with a random spell scroll | Option |
| 4 | Weapon Rack | 40 | One weapon forged | Choose the starting weapon from those forged (tier 0) | Option |
| 5 | Map-reader's Lens | 60 | None | Event nodes show the stat their main check uses; Elite nodes show the elite's name | Information |
| 6 | Hearth Kettle | 80 | Reached Act 2 | Hearths gain a 4th option, Brew: a random consumable | Option |
| 7 | Letter of Credit | 100 | None | Merchants stock a 4th relic slot (Common 50 / Uncommon 50) | Option |
| 8 | Honing Kit | 110 | None | Swapping weapons carries over up to 1 upgrade tier | Option |
| 9 | Lucky Nail | 130 | 10 Luck tokens spent (lifetime) | Once per act, spending your last Luck token rolls a d20; on 15 or more the token returns | Dice |
| 10 | Tinker's Tongs | 150 | None | Once per run, reroll one Elite or Treasure relic offer into another of the same rarity | Option |
| 11 | Smith's Mark | 180 | One Elite beaten in Act 3 | Elite relic rewards offer a choice of 2 | Option |
| 12 | Brenna's Masterwork | 250 | Honing Kit owned | Weapons found in runs arrive 1 tier higher (`T_found` in `weapons-and-relics.md`) | Raw power |

Forge total: 1,295 Embers.

**Weapons forged** (also at Brenna's forge; full stats in `weapons-and-relics.md`). A forged weapon joins the run pool (Treasure and Merchant offers) and the Weapon Rack.

| Weapon | Embers | Condition (lifetime stat or flag) |
| --- | --- | --- |
| Warhammer | 50 | None |
| Twin Daggers | 75 | 25 critical hits landed (`stats.crits_total`) |
| Spear | 100 | Reached Act 2 (`stats.best_act >= 2`) |
| Oak Staff | 100 | 20 spells cast (`stats.spells_cast`) |

Weapons total: 325. **Core total (forge + weapons): 1,620 Embers.**

**Backgrounds** (chosen in the tavern; each gives +1 to one stat as the shared brief requires). Unlockable backgrounds add a small starting kit worth about one Act 1 Merchant purchase (50 to 70 gold), a sidegrade rather than an upgrade.

| Background | Stat | Kit | Unlock |
| --- | --- | --- | --- |
| Brawler | +1 Might | None | Start |
| Cutpurse | +1 Finesse | None | Start |
| Hedge Scholar | +1 Wits | None | Start |
| Silver Tongue | +1 Charm | None | Start |
| Deserter | +1 Might | Flagon Ale and Firepot | `deaths_by_enemy.cellar_grunt >= 3` |
| Card Sharp | +1 Finesse | 40 gold | Any Act 1 boss beaten |
| Lapsed Acolyte | +1 Wits | Ward scroll and Mana Tonic | 50 spells cast |
| Debtor | +1 Charm | 60 gold; the first Merchant of the run charges +10% | `tale_completed.a_debt_called_in` |

**Tales** (content owned by `tales.md`; Tobin offers 3 per run, so 3 start unlocked).

| Tale | Unlock |
| --- | --- |
| The Missing Brewer, The Rat Court's Wager, A Debt Called In | Start |
| The Drowned Choir | Any Act 1 boss beaten (Act 2 reached) |
| The Ember Wedding | Act 3 reached |

**Post-forge sinks.**

- **Pip's counter**: one random consumable offered per tavern visit, priced in Embers: Healing Draught 8, Firepot 7, Mana Tonic 6, Flagon Ale 5. Renewable sink of about 6 Embers per run when bought.
- **Tavern renovations** (cosmetic; visuals and new patron lines owned by `tavern-hub.md`): Re-hung Sign 50, Fresh Rushes 75, Tobin's Little Stage 100, New Dice Table Cloth 125, Brenna's Second Anvil 150, Lanterns for the Snug 175, Stained-glass Window 225, The Founder's Portrait Restored 300. Total 1,200. Each unlocks at least one new line (Pillar 3).

### States and Transitions

Each forge item: `hidden` (renovations before the forge is half bought) to `locked` (condition unmet; shows the condition as a hint) to `available` to `purchased` (or `rank n` for Mail Shirt). Embers: `accruing` (in run, at risk of nothing: all accrued Embers are kept) to `banked` at run end, written in the same save as clearing the run snapshot.

### Interactions with Other Systems

- `run-economy.md` supplies `E_gold` and owns the effects of Belt Pouch, Hearth Kettle and Letter of Credit inside the run.
- `weapons-and-relics.md` owns weapon stats, `T_found` and the relic offer rules modified by Tinker's Tongs and Smith's Mark.
- `tavern-hub.md` presents the forge (Brenna), Pip's counter, the Ledger of Tales and renovations; Brenna's dialogue reacts to purchases (`dialogue-and-story.md`).
- `save-and-settings.md` persists `meta.embers`, forge ranks, unlocks and lifetime stats.
- `d20-resolution.md` resolves the Lucky Nail roll.
- `progression.md` owns in-run levels; meta never raises the level cap or starting level.

## Formulas

**Embers per run**:
`E_run = floor(5 + sum over acts a of M_act(a) x (4 x F_a + 10 x L_a + 25 x B_a) + E_gold + 25 x won)`, rounded down once at the end.
Variables: `F_a` Fights cleared in act a (0 to 5), `L_a` Elites cleared (0 to 4), `B_a` boss beaten (0 or 1), `E_gold = floor(G_end x 0.5 / 10)`, `won` 0 or 1. Range: 5 (died in the first room) to about 370 (a win taking an Elite in every free row, if `run-map.md` allows such a route).

Worked example (reference path win, `run-economy.md`): each act 2 Fights, 1 Elite, 1 Boss = 43; times 1 + 1.5 + 2 = 193.5; plus 5, plus `E_gold` 18 (372 gold), plus 25: 241.5, banked as 241.

**Run outcome table** (reference path):

| Run ends | Embers |
| --- | --- |
| Act 1, after 2 Fights and the Event (62 gold) | 5 + 8 + 3 = 16 |
| Act 1, at the boss (51 gold) | 5 + 18 + 2 = 25 |
| Act 2, after 2 Fights (209 gold) | 5 + 43 + 12 + 10 = 70 |
| Act 2, at the boss (120 gold) | 5 + 43 + 27 + 6 = 81 |
| Act 3, after 2 Fights (344 gold) | 5 + 43 + 64.5 + 16 + 17 = 145 |
| Act 3, at the boss (212 gold) | 5 + 43 + 64.5 + 36 + 10 = 158 |
| Victory (372 gold) | 241 |

**Price rule**: each forge price is about 0.6 to 1.0 times the Embers of one run at the stage the item is expected to be bought, so every run ends within reach of something (retention hook: "an upgrade one Ember away").

### Pacing model (median player)

| Run | Outcome | Embers | Cumulative | Affordable next (suggested order) |
| --- | --- | --- | --- | --- |
| 1 | Act 1, 2 Fights | 16 | 16 | Belt Pouch (15) |
| 2 to 3 | Act 1 boss | 25, 25 | 66 | Mail Shirt I, Spare Scroll Case |
| 4 to 5 | Act 2, 2 Fights | 70, 70 | 206 | Warhammer, Weapon Rack, Mail II |
| 6 to 8 | Act 2 boss | 81 each | 449 | Lens, Twin Daggers, Hearth Kettle |
| 9 to 10 | Act 3, 2 Fights | 145 each | 739 | Spear, Letter of Credit, Oak Staff |
| 11 | Act 3 boss | 158 | 897 | Honing Kit |
| 12 | Victory (hand 1) | 241 | 1,138 | Mail III, Lucky Nail |
| 13 | Act 3 boss | 158 | 1,296 | Tinker's Tongs |
| 14 | Victory (hand 2) | 241 | 1,537 | Smith's Mark |
| 15 | Victory (hand 3) | 241 | 1,778 | Brenna's Masterwork (core complete at 1,620) |

Cumulative cost of the suggested order: 15, 30, 60, 110, 150, 195, 255, 330, 410, 510, 610, 710, 820, 910, 1,040, 1,190, 1,370, 1,620; every row's purchases fit inside its cumulative Embers.

Targets met: first upgrade after run 1 (16 >= 15); core complete at about run 15 even after about 60 Embers spent at Pip's; the third hand (Final Hand unlock) lands at the same time, so the meta curve and the story climax peak together.

### Sink and faucet balance (Embers)

| Faucet | Per run | Sink | Capacity |
| --- | --- | --- | --- |
| Rooms, Elites, bosses | 0 to about 310 (194 reference win) | Forge and weapons | 1,620, exhaustible (about run 15) |
| Mara's tip | 5 | Tavern renovations | 1,200, exhaustible (about run 21 at 200 per run) |
| Gold conversion | 2 to 18 | Pip's counter | Renewable, about 6 per run |
| Won hand | 25 | | |

Verdict: balanced through about run 21. After that the only sink is Pip (about 6 of 200 per run), so Embers accumulate. This is accepted by design (the meta curve is finite, matching the anti-pillar "not grindy"), but it is an open sink question, recorded below. Raw power from meta is capped at +30 max HP and +1 tier on found weapons (+15% damage); a fully upgraded Newcomer is at most about 15% stronger than a new one.

## Edge Cases

- **Run ends in the first room**: 5 Embers (tip only); no upgrade reachable, which is acceptable because the median first run clears 2 rooms.
- **Crash or quit between run end and banking**: Embers and the run snapshot clear in one atomic save (`save-and-settings.md`); on reload, either both happened or neither did, so Embers are never doubled or lost.
- **Abandoning a run from the pause menu**: treated as a death at the current node (Embers kept as earned).
- **Weapon Rack with only the Shortsword**: cannot be bought until one weapon is forged (condition shown).
- **Lucky Nail return at 3 tokens**: impossible, since it only triggers when the last token is spent.
- **Lapsed Acolyte with Spare Scroll Case**: at the cellar door the player picks one of the two scrolls; the other is discarded.
- **Card Sharp or Debtor with A Debt Called In**: kit gold and Tale gold add together.
- **Unlock condition met mid-run**: the unlock applies at the next tavern visit, with a Brenna or Tobin line announcing it.
- **Data removes a forge item**: on load, its Ember cost is refunded (`save-and-settings.md`).
- **Ember total above 99,999**: clamped; displayed as "99,999".

## Dependencies

- Depends on: `save-and-settings.md` (persistence, atomic banking), `run-economy.md` (`E_gold`, `M_act`), `run-map.md` (node clears), `enemies.md` (Elite and boss ids), `weapons-and-relics.md` (weapons, `T_found`, relic offers), `d20-resolution.md` (Lucky Nail), `dialogue-and-story.md` (flags used as conditions), `tales.md` (Tale content), `game-data.md` (data files).
- Depended on by: `tavern-hub.md` (forge, Pip, renovations, Ledger), `run-economy.md`, `weapons-and-relics.md`, `hud-and-menus.md` (Ember counter, forge screen), `dialogue-and-story.md` (lines keyed to purchases), `save-and-settings.md` (schema fields).

## Tuning Knobs

| Knob | Default | Safe range | Affects | Data file |
| --- | --- | --- | --- | --- |
| Fight / Elite / Boss Embers | 4 / 10 / 25 | 2 to 6 / 6 to 15 / 15 to 40 | Pacing of all unlocks | data/balance.json |
| Run-end tip | 5 | 0 to 10 | Floor for bad runs | data/balance.json |
| Won hand bonus | 25 | 0 to 50 | Reward for winning | data/balance.json |
| Forge and weapon prices | tables | +/-30% | Runs to complete core (target 15, accept 12 to 18) | data/forge.json |
| Unlock conditions | tables | per item | When options appear | data/forge.json, data/backgrounds.json, data/tales.json |
| Mail Shirt HP per rank | 10 | 5 to 15 | Raw power from meta | data/forge.json |
| Pip prices | 5 to 8 | 3 to 15 | Renewable sink | data/consumables.json |
| Renovation prices | 50 to 300 | +/-50% | Post-core runway | data/forge.json |

## UI Requirements

The forge shows every item with price, condition and kind tag (Option, Information, Dice, Raw power). The end-of-run screen itemises Embers by source (rooms, Elites, bosses, tip, gold, hand) and shows the cheapest item now affordable.

## Acceptance Criteria

1. A run ending after clearing exactly 2 Act 1 Fights with 62 gold banks 16 Embers.
2. The reference-path victory with 372 gold left banks exactly 241 Embers.
3. A fresh profile can buy at least one forge item after a run that clears 2 rooms.
4. Every forge item shows its condition while locked and cannot be bought until it is met.
5. Buying the Warhammer adds it to Treasure and Merchant weapon offers in the next run (verified over 200 seeded runs) and not before.
6. Forging all 12 upgrades and 4 weapons costs exactly 1,620 Embers.
7. Killing the game process during end-of-run banking never results in Embers banked twice or the run snapshot surviving alongside banked Embers (fault-injection test).
8. Mail Shirt rank 3 raises run-start max HP to 130; no other forge item changes max HP, damage or level.
9. A simulated median player (pacing table outcomes) completes the core set between runs 13 and 17.
10. With fewer than 3 Tales unlocked the game cannot start (fresh profile always has 3).
11. Every unlockable background grants exactly +1 to one stat plus its kit.

## Open Questions

- Renewable Ember sink after about run 21: options include an Ember-paid Fortune Roll re-cast at Ysolde's table (`tavern-hub.md`) or harder Tale variants with Ember entry fees. Decision for Christian.
- Should Brenna's brother storyline gate Masterwork instead of the Honing Kit? Coordinate with `dialogue-and-story.md`.
