# Weapons and Relics

> **Status**: Designed
> **Author**: Christian + Claude agents
> **Last Updated**: 2026-12-05
> **Last Verified**: 2026-12-05
> **Implements Pillar**: Every hit lands; The dice tell the story; Every night is a different tale

## Summary

The run build: 5 weapons (one carried at a time), 21 relics in 3 rarities, 3 boss relics and 4 spell scrolls. Weapons set how you fight; relics bend the d20 and the economy; scrolls fill the single spell slot.

> **Quick reference**: Layer: `Feature` · Priority: `MVP` · Key deps: `combat.md, d20-resolution.md, run-economy.md, run-map.md, game-data.md`

## Overview

Every run starts with the Shortsword (or a forged weapon chosen at the Weapon Rack, see `meta-progression.md`). Weapons differ in combo length, timing, reach, heavy attack and the stat they scale with. Relics are passive items picked up from Elites, Treasure nodes, Merchants, events, the Fortune Roll and bosses; no relic appears twice in one run. A third of the relics change how the d20 behaves (crit range, advantage, fumble rerolls), so the build is as much about the dice as about damage. Spell scrolls fill the one spell slot and spend mana.

## Player Fantasy

A nobody with a borrowed sword who, by the third act, carries a weapon that fits their hands and a pocket full of trinkets that make the dice behave. The player should feel "the dice are on my side tonight" because of choices they made, not because of luck alone.

## Detailed Design

### Core Rules

**Weapons.** One weapon equipped. Combo input and timing rules come from the feel prototype (`prototypes/feel-room-concept/player.gd`): a light press during startup is ignored, a press during active or recovery queues the next hit.

| Weapon | Light combo (damage per hit) | Heavy | Reach (hitbox) | Scaling | Crit range bonus | Special trait | Unlock |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Shortsword | 3 hits: 10, 10, 20 | 35, lunge 150 px/s | 32 x 22 px | Might 0.10 | 0 | **Arrow Cutter**: active frames of any light hit destroy enemy projectiles they touch | Start |
| Warhammer | 2 hits: 22, 34 | 60 plus a 64 px ground shockwave at 50% damage | 40 x 30 px | Might 0.12 | 0 | **Poise Breaker**: heavy staggers elites, knockback x1.3; run speed -10% (135 px/s) while equipped | Forge, 50 Embers |
| Twin Daggers | 5 hits: 7, 7, 7, 7, 14 | Cross Cut: 2 hits of 12 | 24 x 20 px | Finesse 0.10 | +1 | **Roll Out**: a light hit started within 0.15 s of a roll ending gets a further +1 crit range for that swing | Forge, 75 Embers, 25 lifetime crits |
| Spear | 3 thrusts: 12, 12, 22 | Running Thrust: 38, pierces up to 3 enemies, lunge 200 px/s | 52 x 14 px | Finesse 0.06 + Might 0.06 | 0 | **Pogo**: down + attack in the air deals 12 and, on hit, bounces you up at 300 px/s and refreshes the double jump | Forge, 100 Embers, Act 2 reached |
| Oak Staff | 3 hits: 7, 7, 12 | Staff Sweep: 20, hits both sides | 34 x 22 px | Wits 0.10 | 0 | **Channel**: spell power +50%; every melee hit restores 2 mana | Forge, 100 Embers, 20 lifetime spells cast |

Frame data (startup / active / recovery, seconds):

| Weapon | Light hits | Heavy | Full light combo |
| --- | --- | --- | --- |
| Shortsword | 0.05/0.08/0.16, 0.05/0.08/0.16, 0.08/0.10/0.26 | 0.26/0.12/0.34 | 1.02 s |
| Warhammer | 0.14/0.10/0.28, 0.16/0.12/0.40 | 0.40/0.14/0.46 | 1.20 s |
| Twin Daggers | 0.03/0.06/0.10 (hits 1 to 4), 0.03/0.08/0.20 | 0.12/0.10/0.24 | 1.07 s |
| Spear | 0.07/0.08/0.20, 0.07/0.08/0.20, 0.10/0.10/0.30 | 0.30/0.12/0.36 | 1.20 s |
| Oak Staff | as Shortsword | 0.22/0.14/0.30 | 1.02 s |

**Weapon tiers.** A weapon has an upgrade tier 0 to 3. Each tier adds +15% weapon damage. Tiers come from the Hearth "upgrade weapon" option and the Merchant Whet service (`run-economy.md`). A weapon found in a run arrives at tier `T_found` (Formulas). Swapping drops the old weapon on the floor of the current node; it can be picked back up until the player leaves the node.

**Relics.** Passive, stack freely, no slot limit. A relic is drawn without replacement: once offered and taken it leaves the run's pool. Offered but not taken relics return to the pool.

| # | Relic | Rarity | Effect | Dice interaction |
| --- | --- | --- | --- | --- |
| 1 | Chipped Whetstone | Common | +10% melee damage | None |
| 2 | Tavern Tankard | Common | +15 max HP; on entering a Hearth node heal 10 HP | None |
| 3 | Bent Copper Penny | Common | Gain 1 Luck token on pickup; at the start of each act, if you hold 0 Luck tokens, gain 1 | Feeds Luck rerolls |
| 4 | Steady Grip | Common | Fumbles deal full damage (still no knockback) | Softens natural 1 on attacks |
| 5 | Cellar Lantern | Common | +2 on saving throws against traps; trap telegraphs start 0.5 s earlier | +2 to trap saves |
| 6 | Silver Tongue Lozenge | Common | +2 on Charm checks | +2 to Charm checks |
| 7 | Iron Knuckles | Common | +2 on Might checks; heavy attacks +10% damage | +2 to Might checks |
| 8 | Scholar's Spectacles | Common | +2 on Wits checks; +15 max mana | +2 to Wits checks |
| 9 | Soft-soled Boots | Common | +2 on Finesse checks; roll and dash cooldown -0.05 s | +2 to Finesse checks |
| 10 | Leaky Coin Purse | Common | +20% gold from enemies and room purses | None |
| 11 | Gambler's Thumb Ring | Uncommon | Crit range +1 | Widens crits |
| 12 | Weighted Die | Uncommon | Once per room, the first natural 1 on an attack roll is rerolled; the reroll stands | Rerolls one fumble per room |
| 13 | Dicer's Glove | Uncommon | Advantage on Finesse checks and Finesse saves | Advantage on one stat |
| 14 | Wine-Stained Kerchief | Uncommon | Each critical hit heals 3 HP (max 15 HP per room) | Rewards crits |
| 15 | Snake Eyes Charm | Uncommon | A fumble releases a burst: 20 + 2 x level damage to enemies within 48 px of you | Turns natural 1 into a boon |
| 16 | Merchant's Ledger Page | Uncommon | Merchant prices -10%; +2 on haggle checks | +2 to haggle |
| 17 | Bottomless Flask | Uncommon | Spells cost 25% less mana | None |
| 18 | Croupier's Marked Card | Rare | A natural 19 counts as a natural 20 on attack rolls, checks and saves | Crit range +1 and auto success on 19 |
| 19 | Twin-Faced Coin | Rare | Advantage on all event skill checks; disadvantage on all saving throws | Trade-off |
| 20 | Heart of the Hearth | Rare | Once per run, damage that would kill you leaves you at 1 HP, then heals 30% max HP; the relic goes inert | None |
| 21 | Rattling Cup | Rare | Every 6 critical hits grant 1 Luck token (up to the max of 3) | Converts crits into rerolls |

**Boss relics.** After the Act 1 and Act 2 bosses the player picks 1 boss relic from those not owned (3 offered after Act 1, 2 after Act 2), or skips for `50 x M_act` gold. The Act 3 boss ends the run, so no boss relic is offered there.

| Boss relic | Upside | Downside |
| --- | --- | --- |
| The Loaded Die | Crit range +2 | Attack fumbles on a natural 1 or 2 |
| Choir Tuning Fork | Advantage on every skill check and saving throw | Max HP -20% |
| Debtor's Golden Chain | At the start of each act, Luck tokens refill to 3 | Merchant prices +25% |

**Spell scrolls.** One spell slot. Picking up a scroll replaces the equipped spell; the old scroll drops and can be retaken until the player leaves the node. Mana: 100 + 10 per Wits point, regenerates 5 per second (shared brief).

| Spell | Mana | Effect (base, before spell power) | Cooldown | Notes |
| --- | --- | --- | --- | --- |
| Firebolt | 25 | Projectile, 300 px/s, range 320 px, 30 damage plus burn 3 per second for 3 s | 0.4 s | Burn does not stack; a new hit refreshes it |
| Frost Nova | 40 | 64 px radius around you, 15 damage, freeze 1.5 s (elites 0.75 s; bosses slowed 30% for 1.5 s) | 1.0 s | Frozen enemies take +25% damage from the next hit |
| Ward | 35 | Shield absorbing 25 damage for 5 s; the hit that breaks it causes no hurt stun | 6.0 s | Recasting refreshes to full, never stacks |
| Blink | 20 | Teleport 96 px in the held direction (facing if none), 0.25 s invulnerable; stops at solid walls | 0.6 s | Not scaled by spell power; at spell power 1.5 or more leaves a 10 x SP damage flash at the origin |

Scroll sources: Treasure (25% chance), Merchant (1 per visit), events, and the Spare Scroll Case forge upgrade.

### Relic drop weights

Rarity is rolled first, then a relic of that rarity is drawn uniformly from the remaining pool. Weights out of 100:

| Source | Act 1 (C / U / R) | Act 2 (C / U / R) | Act 3 (C / U / R) |
| --- | --- | --- | --- |
| Elite reward | 60 / 33 / 7 | 45 / 40 / 15 | 30 / 45 / 25 |
| Treasure node | 70 / 25 / 5 | 55 / 35 / 10 | 40 / 42 / 18 |
| Event reward (default) | 75 / 22 / 3 | 60 / 32 / 8 | 45 / 40 / 15 |
| Merchant slot A | 100 / 0 / 0 | 100 / 0 / 0 | 100 / 0 / 0 |
| Merchant slot B | 60 / 40 / 0 | 60 / 40 / 0 | 50 / 50 / 0 |
| Merchant slot C | 0 / 75 / 25 | 0 / 75 / 25 | 0 / 70 / 30 |
| Fortune Roll 14 to 19 / 20 | Common / Uncommon (fixed by the shared brief) | | |

**Bad luck protection.** Every non-merchant relic roll that is not Rare adds +2 to the Rare weight (taken from Common) for the rest of the run; a Rare result resets the bonus to 0.

### States and Transitions

Weapon: `equipped(tier)` to `dropped_on_floor` (on swap) to `gone` (node left). Relic: `in_pool` to `offered` to `owned` (or back to `in_pool` if declined). Single-use relics (Heart of the Hearth) go `owned` to `inert` and stay visible. Per-room relic counters (Weighted Die, Wine-Stained Kerchief) reset on room entry; Rattling Cup's crit counter persists across the run.

### Interactions with Other Systems

- `combat.md` applies the weapon damage multiplier and relic damage bonuses inside its damage pipeline and owns hit-stop and knockback.
- `d20-resolution.md` owns crit range clamping (never wider than 17-20), advantage, the fumble pity rule and Luck token rerolls; relics only supply modifiers to it.
- `run-economy.md` prices weapons, relics and scrolls and owns the Hearth and Whet upgrade services.
- `run-map.md` decides which node types appear; this doc decides what Elites and Treasure give.
- `meta-progression.md` gates weapon unlocks and the forge upgrades that change offers (Tinker's Tongs, Smith's Mark, Brenna's Masterwork).

## Formulas

**Weapon stat multiplier**: `S_w = 1 + sum(c_stat x mod_stat)`, plus `0.05 x mod_Might` on heavy attacks for every weapon (Might governs heavies per the shared brief). `c_stat` from the weapon table; `mod` ranges -1 to +5. Range: 0.88 (Warhammer, Might -1) to 1.85 (Warhammer heavy, Might +5).

**Weapon hit damage** (before combat.md multipliers): `D_hit = round(B_hit x S_w x (1 + 0.15 x T))`, T = tier 0 to 3.
Example: Warhammer heavy, Might +3, tier 1: `60 x (1 + 0.36 + 0.15) x 1.15 = 60 x 1.51 x 1.15 = 104.2`, so 104; a crit doubles it to 208.

**Crit range**: lower bound `L = max(17, 20 - (F + W + R))`, where F = 1 if Finesse is +3 or more, W = weapon bonus (daggers 1, plus Roll Out 1), R = relic bonuses. Crit chance `p_crit = (21 - L) / 20`, range 5% to 20%.

**Expected d20 damage factor**: `E = 1 + p_crit - 0.5 x p_fumble`, `p_fumble` about 0.05. Shortsword at L = 20: 1.025; daggers at L = 19: 1.075.

**Reference DPS** (mod 0, tier 0, light combo looped, `DPS = combo damage / combo time x E`): Shortsword 40 / 1.02 x 1.025 = 40.2; Warhammer 56 / 1.20 x 1.025 = 47.8; Twin Daggers 42 / 1.07 x 1.075 = 42.2; Spear 46 / 1.20 x 1.025 = 39.3; Oak Staff 26 / 1.02 x 1.025 = 26.1 melee, plus about 19.6 from Firebolt sustained by regen and Channel (10.9 mana/s / 25 x 45). All five sit in a 39 to 48 band; the Warhammer's lead is paid for by long startup and slower movement, the Spear's deficit by reach.

**Spell power**: `SP = 1 + 0.10 x mod_Wits + 0.50 x staff + relic bonuses`. Range 0.90 to 2.00. Spell damage = base x SP. Example: Oak Staff, Wits +3: SP = 1.80; Firebolt hits for 54.

**Found weapon tier**: `T_found = min(3, max(0, act - 1) + masterwork)`, masterwork = 1 with Brenna's Masterwork. Act 3 with Masterwork: tier 3.

**Expected relics per full run** (reference path in `run-economy.md`: 3 Elites, 3 Treasure, 3 events at 30% relic chance, 2 boss relics, Fortune Roll 35% for 14+): `3 + 3 + 0.9 + 2 + 0.35 = 9.25`, plus merchant purchases (about 1.5), so about 10 to 11 of 24 possible relics.

**Expected Rares offered per full run**: Elite (0.07 + 0.15 + 0.25) + Treasure (0.05 + 0.10 + 0.18) + Merchant slot C (0.25 + 0.25 + 0.30) = 1.60; chance of at least one non-merchant Rare without pity = 1 - (0.93 x 0.95 x 0.85 x 0.90 x 0.75 x 0.82) = 58%, about 65% with pity.

## Edge Cases

- **Crit bonuses above the cap**: Finesse +3, daggers, Roll Out and the Thumb Ring give 4; the range clamps at 17-20 and the extra point is wasted. The relic tooltip shows "(capped)".
- **Loaded Die with the Marked Card**: fumble range 1-2 and crit range from 17 still apply; a natural 19 is a crit under both. The fumble pity rule (no fumble after a fumble) applies to natural 2 under the Loaded Die too.
- **Weighted Die reroll lands on 1**: the reroll stands as a fumble; the pity rule still blocks a second consecutive fumble on the next swing.
- **Loaded Die affects checks?** No. Its fumble widening applies to attack rolls only; skill checks and saves keep natural 1 as the only automatic failure.
- **Advantage and disadvantage together** (Twin-Faced Coin with Tuning Fork on a save): they cancel to a single d20, per `d20-resolution.md`.
- **Rattling Cup at 3 Luck tokens**: the counter stops at 5 of 6 and resumes once a token is spent.
- **Bent Copper Penny or Hearth Luck at max**: the token is lost; the Hearth Luck option is greyed out at 3.
- **Pool exhausted for a rarity**: fall to the next lower rarity, then the next higher; if all relics are owned, give `25 x M_act` gold instead.
- **No other weapon unlocked**: Treasure and Merchant weapon offers are skipped (the slot is not generated).
- **Heart of the Hearth with Ward active**: Ward absorbs first; the relic triggers only if HP would still reach 0.
- **Golden Chain bought with Merchant discounts**: surcharge and discounts combine as in `run-economy.md` Formulas.
- **Spell swap while on cooldown**: the new spell starts ready; mana is unchanged.

## Dependencies

- Depends on: `combat.md` (damage pipeline, hitboxes), `d20-resolution.md` (crit range, advantage, pity, Luck), `run-map.md` (node types), `run-economy.md` (prices, Hearth, Whet), `meta-progression.md` (weapon unlocks, forge upgrades), `game-data.md` (data files), `progression.md` (player level used by Snake Eyes Charm, max HP).
- Depended on by: `combat.md`, `run-economy.md`, `meta-progression.md`, `enemies.md` (Elite and boss reward hooks), `save-and-settings.md` (relic states in the run snapshot), `tavern-hub.md` (Weapon Rack), `dialogue-and-story.md` (lines keyed to carried relics).

## Tuning Knobs

| Knob | Default | Safe range | Affects | Data file |
| --- | --- | --- | --- | --- |
| Per-hit damage and frame data | tables above | +/-20% | Weapon feel and DPS band | data/weapons.json |
| Stat coefficient `c_stat` | 0.10 (0.12 hammer) | 0.06 to 0.15 | Reward for stat investment | data/weapons.json |
| Heavy Might bonus | 0.05 | 0.03 to 0.08 | Might identity | data/balance.json |
| Tier damage step | 0.15 | 0.10 to 0.20 | Value of Hearth upgrades | data/balance.json |
| Crit cap lower bound | 17 | 17 to 19 | Crit build ceiling (17 is a shared-brief rule) | data/balance.json |
| Rarity weights | tables above | Rare 3 to 35 | Build power per act | data/balance.json |
| Rare pity step | 2 | 0 to 5 | Streak protection | data/balance.json |
| Relic effect values | relic table | +/-50% | Individual relic strength | data/relics.json |
| Spell mana, damage, cooldown | spell table | +/-25% | Spell economy | data/spells.json |
| Boss relic skip gold | 50 x M_act | 25 to 100 | Value of skipping | data/balance.json |

## Visual/Audio Requirements

Each relic needs a 16 x 16 icon and a pickup sting. Crit-range changes show on the HUD dice icon as a number range ("18-20"). Loaded Die fumbles on a 2 use the normal fumble effect.

## UI Requirements

Relic tooltips show the effect with resolved numbers (never "+X"), and dice-bending relics show a d20 badge. Weapon pickup compares current and offered DPS, reach and scaling side by side.

## Cross-References

`combat.md`, `d20-resolution.md`, `run-economy.md`, `run-map.md`, `meta-progression.md`, `progression.md`, `enemies.md`, `game-data.md`.

## Acceptance Criteria

1. With Finesse +0, no relics, Shortsword: a seeded test of 10,000 attack rolls yields crits only on natural 20 (5% +/-0.5%).
2. Finesse +3, Twin Daggers, Thumb Ring, Roll Out active: the crit range shown and applied is 17-20, never 16-20.
3. A full Shortsword light combo with no input lag takes 1.02 s +/-1 frame and deals 10, 10, 20 at mod 0, tier 0.
4. Warhammer heavy at Might +3, tier 1 deals 104 on a normal roll and 208 on a crit.
5. No relic appears twice in one run across 1,000 simulated runs.
6. Weighted Die rerolls only the first natural 1 per room; a second natural 1 in the same room (not consecutive) is a fumble.
7. After 10 consecutive non-Rare relic rolls in a run, the next roll's Rare weight equals base + 20.
8. Loaded Die: a natural 2 on an attack is a fumble; a natural 2 on a skill check is not an automatic failure.
9. Heart of the Hearth prevents exactly one death per run and then shows as inert.
10. Picking up a scroll drops the old one; it can be retaken in the same node and is gone after leaving.
11. Oak Staff with Wits +3 makes Firebolt deal 54 base damage; each staff melee hit restores 2 mana.
12. With only the Shortsword unlocked, no weapon offer ever appears at Treasure or Merchant nodes.

## Open Questions

- Should the Warhammer's -10% run speed apply in the air? Proposed: ground only; confirm in a feel pass.
- Is 21 relics enough for 10 per run without runs feeling samey? Revisit after Alpha playtests.
