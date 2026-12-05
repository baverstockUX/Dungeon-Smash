# Run Economy

> **Status**: Designed
> **Author**: Christian + Claude agents
> **Last Updated**: 2026-12-05
> **Last Verified**: 2026-12-05
> **Implements Pillar**: Every night is a different tale; The dice tell the story

## Summary

Gold is the per-run currency: earned from enemies, room purses, Treasure and events, spent at Merchant nodes, and half-converted to Embers when the run ends. Hearth nodes are free choices (heal, upgrade, Luck). Consumables fill two belt slots.

> **Quick reference**: Layer: `Feature` · Priority: `MVP` · Key deps: `run-map.md, weapons-and-relics.md, enemies.md, d20-resolution.md, meta-progression.md`

## Overview

Gold income scales by act (x1, x1.5, x2) while prices scale more slowly (x1, x1.15, x1.3), so the player's buying power grows through the night: in Act 1 they can afford one Common relic, by Act 3 a Rare. Merchants always stock far more than the player can buy, so every visit is a choice. Charm lowers prices and powers one haggle check per Merchant. Unspent gold is not wasted: half of it converts to Embers at 10 gold to 1 Ember when the run ends, but spending it to survive another room is usually worth more.

## Player Fantasy

Coins spill from every barrel-bellied brute, and by the third act the Newcomer walks into the merchant's alcove with a heavy purse. The merchant is a small drama: a Charm roll to haggle, an agonising choice between a potion and a relic.

## Detailed Design

### Core Rules

**Reference path.** Balance numbers assume one node per row on this path per act: R1 Fight, R2 Fight, R3 Event, R4 Treasure, R5 Merchant, R6 Elite, R7 Hearth, Boss. `run-map.md` owns real node frequencies; if they differ, recompute the gold curve below.

**Gold from enemies.** Each enemy drops coins on death according to its gold tier (enemy list from `enemies.md`):

| Gold tier `g` | Enemies |
| --- | --- |
| 1 (swarm) | Rat Swarm |
| 3 (standard) | Cellar Grunt, Drowned Thrall, Dice Imp |
| 4 (ranged or caster) | Cellar Archer, Mould Caster, Eel Lurker, Choir Wisp, Card Knight |
| 20 (elite) | Barrel Brute, Siren Matron, Debt Collector |
| 50 (boss) | The Cellar Warden, The Rat King, The Drowned Choirmaster, The Croupier's Champion |
| 0 | The Croupier (Final Hand awards no gold) |

Coins are collected automatically after 0.6 s (magnetised to the player); any left when the room is cleared are banked.

**Room purses.** Clearing a node pays a purse: Fight 8, Elite 15, Boss 30 (times `M_act`).

**Merchant node.** Stock is generated on entry and saved with the run snapshot (`save-and-settings.md`), so reloading never rerolls it.

| Slot | Contents | Base price |
| --- | --- | --- |
| Relic A, B, C | Rarity per `weapons-and-relics.md` merchant slots | Common 90, Uncommon 140, Rare 220 |
| Relic D | Only with the Letter of Credit forge upgrade: Common 50 / Uncommon 50 | as above |
| Spell scroll | 1 random scroll, never the equipped one | 70 |
| Consumables | 2 random from the consumable table (may repeat) | per table |
| Luck token | 1, only if the player holds fewer than 3 | 60 |
| Weapon | 40% chance; only if an unlocked weapon other than the equipped one exists; tier `T_found` | 110 |
| Whet service | Weapon tier +1 (max 3), once per visit | 100 |
| Reroll stock | Rerolls relics, scroll and consumables (not the weapon or services) | 25, then +15 per reroll this visit |

**Haggle.** Once per Merchant visit the player picks one item and makes a Charm check (d20 + Charm modifier + bonuses) against DC 12 (Medium). Success: that item -15%. Natural 20: -30%. Failure: no change. Natural 1: that item +10%. A Luck token may reroll the check (it is a check, not an attack roll). Rerolling stock afterwards keeps the haggle used.

**Hearth node** (row 7 of every act). Choose one:

1. **Rest**: heal `floor(0.30 x max HP)`.
2. **Upgrade weapon**: tier +1 (greyed out at tier 3).
3. **Luck**: gain 1 Luck token (greyed out at 3).
4. **Brew** (only with the Hearth Kettle forge upgrade): gain a random consumable.

The Tavern Tankard relic heals 10 HP on entry before the choice. Hearths cost nothing; their price is the opportunity cost.

**Treasure node** (at least one in row 4 of every act). A chest always contains `30 x M_act` gold and 1 relic (Treasure weights). It also has a 25% chance of a spell scroll and a 20% chance of a weapon offer (same rules as the Merchant weapon slot). 30% of chests are **locked**: the player chooses to pick it (Finesse check) or force it (Might check), DC 12. Success: +`20 x M_act` bonus gold; natural 20: +`40 x M_act`. Failure: a needle trap, Wits saving throw DC 12, fail takes `8 x M_act` damage, success takes half. The chest opens either way; no roll can deny the relic.

**Consumables.** Two belt slots (three with Belt Pouch). Using one plays a 0.5 s drink or throw animation; a hit during it cancels the use and the item is kept.

| Consumable | Base price | Effect |
| --- | --- | --- |
| Healing Draught | 40 | Heal 35% max HP |
| Mana Tonic | 30 | Restore 100 mana; +50% mana regen for 10 s |
| Flagon Ale | 25 | Heal 15% max HP; +1 to all skill checks and saves until the end of the next node; "tipsy": -10% run speed for 20 s. Does not stack; a second Ale refreshes it |
| Firepot | 35 | Thrown 160 px arc, bursts for `40 + 10 x (act - 1)` damage in a 48 px radius |

Pip sells one consumable per tavern visit for Embers (price in `meta-progression.md`); the tavern never takes gold.

**End of run.** On death or victory, `E_gold` Embers are banked (Formulas) and the remaining gold is lost.

### States and Transitions

Gold: `0` at run start (or a Tale's starting gold, `tales.md`) to `held` to `converted` at run end. Merchant: `generated` on entry, `haggle_available` to `haggle_used`, `left` (stock discarded). Hearth: `choice_pending` to `chosen` (one per node, saved immediately).

### Interactions with Other Systems

- `weapons-and-relics.md`: relic rarity weights, `T_found`, Leaky Coin Purse, Merchant's Ledger Page, Debtor's Golden Chain.
- `d20-resolution.md`: haggle and lock checks, the needle trap save, Luck rerolls.
- `meta-progression.md`: Ember conversion, forge upgrades that add stock (Letter of Credit), slots (Belt Pouch) and Hearth options (Hearth Kettle).
- `enemies.md` assigns each enemy its gold tier; `run-map.md` places the nodes; `events.md` defines event gold outcomes (assumed average +`10 x M_act`).

## Formulas

**Act multiplier**: `M_act = 1 + 0.5 x (act - 1)` gives 1, 1.5, 2.

**Enemy gold**: `G_enemy = round(g x M_act x (1 + B_gold))`, g from the tier table, `B_gold` = 0.20 with Leaky Coin Purse else 0. Range 1 (swarm, Act 1) to 120 (boss, Act 3 with Purse).

**Room purse**: `G_purse = round(p x M_act x (1 + B_gold))`, p = 8 Fight, 15 Elite, 30 Boss.

**Average node gold** (assumes 6 enemies per Fight at mean tier 3, an Elite room with 3 standard adds; `enemies.md` and `rooms-and-floors.md` own counts): Fight `(18 + 8) x M_act = 26 x M_act`; Elite `(20 + 9 + 15) x M_act = 44 x M_act`; Boss `80 x M_act`; Treasure `30 x M_act`; Event `10 x M_act`. Act gross = `216 x M_act`: 216, 324, 432; run gross 972.

**Price**: `P = max(1, round(P_base x M_price x (1 - D_total) x (1 + S_total)))`, where `M_price = 1 + 0.15 x (act - 1)` (1, 1.15, 1.30), `D_total = min(0.40, D_charm + D_relic + D_haggle)`, `D_charm = 0.05 x mod_Charm` (-0.05 to +0.25), `D_relic` = 0.10 with Ledger Page, `D_haggle` = 0.15 or 0.30, `S_total` = 0.25 with Golden Chain plus 0.10 on a haggle natural 1.
Example: Act 2 Uncommon, Charm +2, Ledger Page, haggle success: `140 x 1.15 x (1 - 0.35) = 104.65`, so 105.
Cap example: Charm +5, Ledger Page, natural 20 haggle: 0.25 + 0.10 + 0.30 = 0.65, clamped to 0.40.

**Haggle success chance**: `p = (21 - (12 - mod_Charm - bonus)) / 20`, clamped 5% to 95%. Charm +0: 45%; Charm +2 with Lozenge: 75%.

**Reroll cost**: `R_n = 25 + 15 x n`, n = rerolls already made this visit (25, 40, 55).

**Ember conversion**: `E_gold = floor(G_end x 0.5 / 10)`. Example: 372 gold left gives 18 Embers.

**Purchasing power index**: `M_act / M_price` = 1.00, 1.30, 1.54. This is the rags-to-riches curve: by Act 3 the same fight buys 54% more.

### Price table (Charm +0, no relics)

| Item | Act 1 | Act 2 | Act 3 |
| --- | --- | --- | --- |
| Common / Uncommon / Rare relic | 90 / 140 / 220 | 104 / 161 / 253 | 117 / 182 / 286 |
| Weapon / Spell scroll / Luck token | 110 / 70 / 60 | 127 / 81 / 69 | 143 / 91 / 78 |
| Draught / Tonic / Ale / Firepot | 40 / 30 / 25 / 35 | 46 / 35 / 29 / 40 | 52 / 39 / 33 / 46 |
| Whet service | 100 | 115 | 130 |

Rationale: a Common relic costs about 3.5 Act 1 Fights of gold; a Rare is 2.4 times a Common; a Healing Draught costs about 1 gold per HP at level 1 and is worse value than a free Hearth rest, so potions are insurance, not a heal loop.

### Expected gold curve (reference path, Charm +0)

| Act | On arrival at R5 Merchant | Typical spend | After Elite and Boss | Typical purchase |
| --- | --- | --- | --- | --- |
| 1 | 92 | 85 | 131 | One Common relic |
| 2 | 269 (131 carried + 138) | 215 | 240 | Uncommon relic + Draught |
| 3 | 424 (240 carried + 184) | 300 | 372 at run end | Rare relic, or Uncommon + Whet |

### Sink and faucet balance

| Faucets (per full reference run) | Gold | Sinks | Capacity |
| --- | --- | --- | --- |
| Enemy drops (`115 x M_act` per act) | 517 | Merchant stock and services | about 700 / 805 / 910 per visit (Acts 1 to 3), 2,400 total |
| Room purses (`61 x M_act` per act) | 275 | Stock rerolls | Unlimited (25 + 15n) |
| Treasure gold (+ locked bonus) | 135 (+ about 14) | Event payments | per `events.md` |
| Events (net) | 45 | Run-end conversion | 100% of leftover (50% to Embers, 50% destroyed) |
| **Total** | **972** | **Reference spend** | **600 (62%); 372 converted** |

Verdict: balanced for a per-run currency. Gold cannot inflate across runs because it resets; within a run, sink capacity (about 2,400) is 2.5 times income (972), so a Merchant is never exhausted and gold is always scarce at the moment of choice. The conversion sink guarantees no gold is worthless. Hoarding check: holding 90 gold to convert yields 4 Embers; spending it on a relic that lets the player clear one more Act 2 Fight yields 6 Embers (`meta-progression.md`), so spending is the better play unless the run is about to end.

## Edge Cases

- **Not enough gold**: unaffordable items show their price in red and cannot be bought; there is no debt.
- **Event demands more gold than held**: the event takes all held gold, never going negative (`events.md` may offer an alternative).
- **Belt full when buying or Brewing**: the player chooses an item to discard or cancels; a cancelled purchase refunds fully.
- **Luck token at 3**: the Merchant slot is not generated and the Hearth option is greyed.
- **Weapon at tier 3**: Whet and the Hearth upgrade option are greyed out.
- **Haggle then reroll**: the haggled item is replaced; the haggle stays used and the discount is lost.
- **Golden Chain bought at the same Merchant**: the surcharge applies to purchases after it is bought, not retroactively.
- **Quit while in a Merchant**: every purchase writes the run snapshot, so stock, gold and haggle state resume exactly.
- **Gold above 9,999**: stored as an integer, displayed as "9,999+".
- **Death with gold held**: `E_gold` still applies (the conversion happens on every run end).

## Dependencies

- Depends on: `run-map.md` (node types, reference path), `enemies.md` (gold tiers, counts), `weapons-and-relics.md` (rarity weights, relic effects, `T_found`), `d20-resolution.md` (checks, saves, Luck), `meta-progression.md` (forge upgrades, Ember conversion), `events.md` (event gold), `tales.md` (starting gold), `progression.md` (max HP for heals), `game-data.md` (data files).
- Depended on by: `meta-progression.md` (`E_gold`), `weapons-and-relics.md` (prices, Hearth, Whet), `save-and-settings.md` (gold, Merchant and Hearth state in the snapshot), `hud-and-menus.md` (gold display, shop screen), `tavern-hub.md` (Pip's sale).

## Tuning Knobs

| Knob | Default | Safe range | Affects | Data file |
| --- | --- | --- | --- | --- |
| Enemy gold tiers | 1 / 3 / 4 / 20 / 50 | +/-50% | Income per room | data/enemies.json |
| Room purses | 8 / 15 / 30 | 0 to 2x | Reward for clearing | data/balance.json |
| `M_act` step | 0.5 | 0.3 to 0.7 | Late-run richness | data/balance.json |
| `M_price` step | 0.15 | 0.05 to 0.25 | Purchasing power curve | data/balance.json |
| Base prices | price table | +/-30% | Items per visit | data/merchant.json |
| Charm discount per point | 0.05 | 0.03 to 0.08 | Charm value | data/balance.json |
| Discount cap | 0.40 | 0.25 to 0.50 | Charm plus relic ceiling | data/balance.json |
| Haggle DC / effects | 12 / -15% / -30% / +10% | DC 8 to 16 | Merchant drama | data/balance.json |
| Reroll base and step | 25 / 15 | 10 to 50 | Stock fishing | data/merchant.json |
| Hearth heal | 0.30 | 0.20 to 0.40 | Survival into bosses | data/balance.json |
| Locked chest chance, DC | 30%, 12 | 0 to 50%, 8 to 16 | Treasure drama | data/balance.json |
| Consumable effects and prices | table | +/-30% | Insurance value | data/consumables.json |
| Ember conversion share and rate | 0.5, 10 | 0.25 to 0.75, 5 to 20 | Hoard versus spend | data/balance.json |

## UI Requirements

The shop shows final prices with the discount breakdown on hover or focus (Charm, relics, haggle). The haggle roll shows the d20, modifiers and DC. The Hearth shows all options with greyed reasons ("Luck full").

## Acceptance Criteria

1. A Cellar Archer in Act 2 without relics drops 6 gold (`4 x 1.5`); with Leaky Coin Purse it drops 7 (`round(7.2)`).
2. An Act 2 Uncommon relic with Charm +2, Ledger Page and a successful haggle costs exactly 105.
3. Total discount never exceeds 40% in any combination (automated test over all relic and Charm combinations).
4. Charm -1 raises every price by 5% before other modifiers.
5. Haggling is possible once per Merchant visit; the button is disabled afterwards, including after a stock reroll.
6. Reroll costs read 25, 40, 55 for consecutive rerolls in one visit and reset at the next Merchant.
7. Reloading a save inside a Merchant shows identical stock, prices and haggle state.
8. Hearth Rest at 140 max HP heals exactly 42 HP; Upgrade and Luck are greyed at tier 3 and 3 tokens.
9. A locked chest always yields its relic and base gold whether the check passes or fails.
10. Ending a run with 372 gold (death or win) banks exactly 18 Embers from gold.
11. A 1,000-run simulation of the reference path (Charm 0, no relics) gives mean gross gold 972 +/-10%.
12. Gold never goes negative from any event, purchase or bane.

## Open Questions

- Should Merchants buy relics back (a second sink-to-faucet loop)? Proposed: no, to keep relic choices final.
- Event gold averages are assumed; confirm with `events.md` once its outcome tables exist.
