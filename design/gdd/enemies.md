# Enemies and Bosses

> **Status**: Designed
> **Author**: Christian + Claude agents
> **Last Updated**: 2026-12-05
> **Last Verified**: 2026-12-05
> **Implements Pillar**: Every hit lands (primary); The dice tell the story; Every night is a different tale

## Summary

Every enemy, elite and boss in Acts 1 to 3, the Tale variants and the Final Hand: role, stats, behaviour state machine, tell, counterplay and drops, with one scaling model per act.

> **Quick reference**: Layer: `Feature` · Priority: `MVP` (Act 1), `Alpha` (Acts 2 and 3), `Full Vision` (Lantern-Keeper, Croupier) · Key deps: `Combat, d20 Resolution, Progression, Run Economy, Rooms and Floors, Tales`

## Overview

Enemies are data-driven actors sharing one state machine (spawning, move, windup, attack, recover, stagger, frozen, dead) proven in `prototypes/feel-room-concept/enemy.gd`. The prototype grunt (40 HP, 15 damage, 0.45 s tell) and archer (25 HP, 10 damage, 0.75 s tell) are the Act 1 baselines; every other enemy is defined against them and against the Shortsword's 57.1 light DPS (`combat.md` F4). Each enemy has a home act; its numbers are final there, and F1 rescales it if a Tale or holdover rule spawns it elsewhere. Elites add poise and a relic reward; bosses add phases and d20 "save" specials. Stats live in `data/enemies.json`; multipliers in `data/balance.json` section `enemies`.

## Player Fantasy

Fights feel like reading an opponent across a gaming table: every enemy announces its move with a pose, a colour flash and a sound, and a player who watches can always roll through, cut the arrow or punish the recovery. In the world's own terms, House Rule 2 (`dialogue-and-story.md`): the House must show its tells. Aesthetics (MDA): Challenge first, then Fantasy and Discovery (bosses change with the night's Tale). Competence (SDT): deaths come from a missed read, never an unseen hit.

## Detailed Design

### Core Rules

1. **No contact damage.** Only attacks that pass through a windup deal damage; body attacks (charges) are authored attacks with tells (`combat.md` R9).
2. **Tell floor.** Windup ≥ 0.40 s for normal enemies, ≥ 0.60 s for elite and boss standard attacks, ≥ 1.00 s for attacks flagged `save`. Rationale: about 0.25 s visual reaction plus 0.15 s to choose and press roll (roll i-frames start instantly, 0.28 s).
3. **Three channels per tell**: pose, colour pip or ground marker, and a sound on the tell's first frame. Attackers outside the 640 px camera get an edge arrow for the tell's duration.
4. **Hit reactions** follow `combat.md` R8 and F5 to F6: normal enemies have poise 0 (every non-fumble hit staggers and cancels the windup); elites stagger when poise breaks; bosses have knock multiplier 0 and never stagger, but are Dazed by F6 below. Frost Nova freezes non-bosses 1.2 s.
5. **Attack tokens.** At most `tokens(act)` enemies may be in WINDUP or ATTACK at once (F5); an enemy without a token keeps moving and retries after 0.3 s.
6. **Aggro.** Rooms are sealed arenas; every enemy targets the player when its spawn state ends.
7. **Drops.** XP = `base_xp × act_mult` on the kill frame (`progression.md` F2). Gold = gold tier `g` × `M_act` as coins (`run-economy.md`). Embers come from rooms, elites and bosses (`meta-progression.md`). Enemies flagged `no_xp` (all summons) give no XP and no gold.
8. **Enemies never roll attack dice** (`d20-resolution.md` R5). Two enemies show a random number as part of their tell (Dice Imp face, Champion's Roulette roll): drawn from the `ai` stream at tell start and shown for the whole tell, so the threat is fully readable before it lands.
9. **Saving throws.** Attacks flagged `save` carry `save_stat`, `save_dc` (the base D of `d20-resolution.md` F5, final DC = D + 2 × (act - 1)) and `on_save` (`half` or `negate`). Positioning always avoids a save attack entirely; the save is the second chance. A failed save never exceeds 30% of the act's expected max HP (F4), inside the 35% cap of `d20-resolution.md` R9.

### Enemy Roster

Stats final at home act. Cost feeds `rooms-and-floors.md`; `g` is the gold tier (`run-economy.md`); XP shown at home act. Speeds and every distance below are at the 48 px scale (`player-controller.md` R15: prototype values doubled; times unchanged). The full per-id field list (poise, knock and damage-taken multipliers, `no_xp`) is the **Data fields** table after the Bosses section.

| Enemy (id) | Act | Role | HP | Damage | Speed (px/s) | Tell (s) | Cost | base_xp (XP) | g |
| - | - | - | - | - | - | - | - | - | - |
| Cellar Grunt (`cellar_grunt`) | 1 | Melee bruiser | 40 | 15 | 124 | 0.45 | 2 | 6 (6) | 3 |
| Rat Swarm (`rat_swarm`, 3 rats) | 1 | Fast swarmer | 12 each | 5 | 240 | 0.40 | 3 per pack | 3 each (3) | 1 each |
| Cellar Archer (`cellar_archer`) | 1 | Ranged | 25 | 10 | 116 | 0.75 | 2 | 6 (6) | 4 |
| Mould Caster (`mould_caster`) | 1 | Area denial | 30 | 12 + mould | 90 | 1.00 | 3 | 8 (8) | 4 |
| Drowned Thrall (`drowned_thrall`) | 2 | Slow tank; knock 0.6 | 88 | 19 | 90 | 0.55 | 3 | 8 (14) | 3 |
| Eel Lurker (`eel_lurker`) | 2 | Ambusher | 48 | 24 | 200 swim | 0.60 | 2 | 6 (11) | 4 |
| Choir Wisp (`choir_wisp`) | 2 | Flying caster | 32 | 12 | 140 | 0.70 | 2 | 6 (11) | 4 |
| Card Knight (`card_knight`) | 3 | Shielded melee; knock 0.7 | 132 | 27 | 110 | 0.50 | 3 | 8 (20) | 4 |
| Dice Imp (`dice_imp`) | 3 | Teleporting bomber | 48 | 12 + 2 × face | 180 | 0.40 blink, 0.60 face | 2 | 6 (15) | 3 |
| Cinder Guest (`cinder_guest`, Tale) | 1 | Grunt variant | 40 | 15 | 124 | 0.45 | 2 | 6 (6) | 3 |

**Behaviour and counterplay**

- **Cellar Grunt**: prototype grunt. Walks in, hops walls and onto platforms up to 128 px above it (hop launch 780 px/s, 160 px apex); at 60 px raises its club (red pip, 0.45 s), lunges 340 px/s for 0.14 s, recovers 0.7 s. Counterplay: interrupt the windup with any non-fumble hit, roll through the lunge, punish the recovery. A full Shortsword combo (40) kills it.
- **Rat Swarm**: three rats. Scurry at 240 px/s (below the player's 300, so the player can outrun them); at 80 px they bunch, eyes flash, squeak (0.40 s), then leap 400 px/s. Counterplay: the heavy's 88 px box clears a pack; jump the leap; Frost Nova.
- **Cellar Archer**: prototype archer. Keeps 240 to 460 px away; aim line brightens over 0.75 s; fires a `cuttable` 480 px/s arrow; recovers 1.1 s; within 80 px of a wall it stands and shoots. Counterplay: cut the arrow, close in during recovery, hide behind solid blocks.
- **Mould Caster**: keeps 320 to 520 px away. A green ring (radius 80 px) appears under the player's position at tell start and does not track. After 1.00 s spores burst: 12 damage, `save` Wits D 12, `half`; leaves a 6 s poison mould patch (`rooms-and-floors.md`). Cooldown 4 s. Not cuttable. Counterplay: step out of the ring; Firebolt burns patches; lowest HP per cost, so dive it.
- **Drowned Thrall**: two-handed swipe (0.55 s tell, 96 px reach). On death it collapses for 2.0 s (glowing puddle) and rises once at 40% HP, unless it took a heavy, a crit or fire damage (Firebolt, fire patches) while down. Counterplay: finish downed Thralls with a heavy.
- **Eel Lurker**: only in rooms tagged `water`. Untargetable while submerged; ripples and bubbles mark an emerge point within 128 px of the player for 0.60 s, then it lunges up 160 px for 24; stays exposed 1.5 s; submerges. Counterplay: move off the ripple; punish the exposure; fight from platforms.
- **Choir Wisp**: floats at 140 px/s, 200 to 400 px away. Glow brightens with a rising tone (0.70 s), then a homing orb: 220 px/s, turn 90°/s, 3 s life, 12 damage, `cuttable`. Counterplay: cut it; outturn it with a dash; double jump to reach the wisp.
- **Card Knight**: shield on its facing side: frontal light attacks deal 0 and push the player back 80 px; a heavy or a crit breaks guard (stagger 1.0 s); attacks from behind or above deal full damage. Suit-thrust: 0.50 s tell (suit glyph flashes), 120 px reach. Counterplay: heavy to break guard, jump over and strike its back, bait the thrust and roll.
- **Dice Imp**: blinks every 3 s to a point 160 to 400 px from the player (pips flicker at the destination for 0.40 s first). Throws a die that lands showing its face (d6, `ai` stream) for 0.60 s, then bursts: damage 12 + 2 × face (14 to 24), radius 48 + 16 × face px (64 to 144). Counterplay: read the face, leave the radius; kill it in the blink tell.
- **Cinder Guest** (replaces the Cellar Grunt under "The Ember Wedding", `tales.md`; also replaces the extra grunt of Fortune row 6, Bad Company, on that Tale): grunt moveset; on death leaves a 96 px fire patch for 2 s (4 damage per 0.5 s while inside; `save` Finesse D 12, `half`).

**Holdovers.** Act 3's own roster has two normal enemies, too thin for variety, so Act 3 waves also draw the Cellar Archer and Choir Wisp at Act 3 scaling (F1): Archer 55 HP, 17 damage; Wisp 44 HP, 15 damage; 15 XP each.

### Elites

Elites spawn with a support wave (`rooms-and-floors.md`), award a relic (`weapons-and-relics.md`), choose attacks by weight and never use the same attack three times in a row. Poise per `combat.md` F6 (accumulator resets after 2.0 s without a hit; stagger 1.0 s).

| Elite (id) | Act | HP | Poise | Speed (px/s) | base_xp (XP) | g |
| - | - | - | - | - | - | - |
| Barrel Brute (`barrel_brute`) | 1 | 530 | 60 | 100 | 40 (40) | 20 |
| Siren Matron (`siren_matron`) | 2 | 770 | 80 | 120 hover | 40 (70) | 20 |
| Hollow Cantor (`hollow_cantor`, Tale) | 2 | 700 | 80 | 110 | 40 (70) | 20 |
| Debt Collector (`debt_collector`) | 3 | 1330 | 110 | 160 | 40 (100) | 20 |

- **Barrel Brute**: Barrel Slam (0.70 s tell, lifts barrel overhead; 25 in front plus a 120 px ground shockwave each side, jump it). Barrel Roll (0.60 s, hoists barrel back; rolls 360 px/s along the floor, 18, jumpable, breaks on walls). Charge (0.80 s, stamps twice; body attack 440 px/s, 20; stunned 1.2 s if it hits a wall). Weights 40/35/25.
- **Siren Matron**: Tidal Slap (0.60 s, 32, 112 px reach). Wave (0.70 s, 22, ground wave 300 px/s, jump it). Lure Song (`save` Wits D 12, `negate`, 1.0 s tell, 400 px cone; caught = pulled 120 px towards her over 1.0 s, no damage; leaving the cone or breaking line of sight behind solid tiles avoids it). At 50% HP summons 2 Choir Wisps once (`no_xp`).
- **Hollow Cantor** (first Act 2 Elite under "The Drowned Choir"; sings Tobin's stolen verse): Toll (0.65 s, 30, 128 px). Hollow Note (0.70 s, a ring expands to 192 px radius, 22; jump or roll through its edge). Echo (`save` Wits D 12, `half`, 1.0 s tell: marks the player's position with a ringing glyph; burst there for 24 after the tell, 12 on a save). At 50% HP summons 2 Choir Wisps once (`no_xp`).
- **Debt Collector**: Ledger Slam (0.65 s, 37). Chain Hook (0.70 s, chain line shown; 26 and pulls the player 160 px). Collect (`save` Charm D 12, `negate`, 1.0 s tell, 320 px cone; caught = he takes 15% of held gold, minimum 10 if held; on a save he is Dazed 1.5 s). Killing him returns all collected gold. **Ambush scaling** ("A Debt Called In", `tales.md`, knobs `collector_scale_act1` / `_act2` in `data/tales.json`): Act 1 at 50% of his Act 3 HP and damage (665 HP, Slam 19, Hook 13), Act 2 at 75% (998 HP, Slam 28, Hook 20); poise scales the same way (55, 83); Collect DC follows the current act. An ambush Collector gives elite XP and gold at the current act's multipliers (Act 1: 40 XP, 20 gold; Act 2: 70 XP, 30 gold) and counts as an Elite kill for Embers (`meta-progression.md`).

### Bosses

Bosses have knock multiplier 0, phase thresholds, a 1.5 s invulnerable PHASE_SHIFT that clears projectiles, and at least one `save` special. XP = 120 × `act_mult`; gold tier 50 (every boss including the Rat King and the Lantern-Keeper; the Croupier 0). Summons are `no_xp`.

| Boss (id) | Act | HP | Phases (HP) | XP |
| - | - | - | - | - |
| The Cellar Warden (`cellar_warden`) | 1 | 1230 | P1 100 to 50%, P2 below 50% | 120 |
| The Rat King (`rat_king`, Tale) | 1 | 1030 | P1 throne 100 to 50%, P2 dismounted | 120 |
| The Drowned Choirmaster (`drowned_choirmaster`) | 2 | 2300 | P1 100 to 60%, P2 60 to 25%, P3 below 25% | 210 |
| The Lantern-Keeper (`lantern_keeper`, Tale) | 2 | 3 chains × 750 | One phase per chain | 210 |
| The Croupier's Champion (`croupiers_champion`) | 3 | 3900 | P1 100 to 60%, P2 60 to 25%, P3 below 25% | 300 |
| The Croupier (`croupier`, Final Hand) | Final | 4700 | Dice, Cards, Wheel (thirds) | none, g 0 |

**The Cellar Warden.** A gaoler in rusted keys. Key Ring Sweep (0.60 s tell, keys rattle; 18, 140 px arc). Keg Toss (0.70 s; 2 kegs, landing circles shown 1.0 s; 16 each). Shoulder Charge (0.80 s; 22). Special **Lockdown** (`save` Wits D 12, `half`, 1.0 s tell: 3 of 5 floor lanes glow): bars spring from the glowing lanes; standing on a platform or in a dark lane avoids it; caught = 30, saved = 15. P2: Keg Toss throws 3; every 20 s summons 2 Cellar Grunts (max 2 alive).
Tale variants: *The Ember Wedding*: kegs leave 3 s fire patches (Cinder Guest rules). *Missing Brewer*, *A Debt Called In*: opening line only (`data/dialogue/bosses.json`).

**The Rat King** (replaces the Warden under "The Rat Court's Wager"). Tail Lash (0.60 s, 18). Crown Toss (0.70 s; boomerang crown out and back, 16, `cuttable`). Rat Tide (1.0 s, rumble and squeaks from one wall; a floor-hugging rat wave crosses the arena, 14, jump it). Special **Plague Cough** (`save` Might D 12, `half`, 1.0 s tell: cheeks swell, green glow; the cloud's half of the arena is outlined): caught = 20 plus poison 4/s for 3 s; saved = 10 and no poison. P1 summons a Rat Swarm every 15 s (`no_xp`); P2 he dismounts, speed 220 px/s, tells unchanged.

**The Drowned Choirmaster.** P1 conducts from a pulpit: Baton Wave (0.70 s, slow wave 22), summons Choir Wisps (max 3 alive), Undertow (1.0 s tell, water rises in floor channels for 4 s; 6 per 0.5 s while in water; stand on platforms). P2 descends: Crescendo Slam (0.80 s, 34). P3 special **Final Verse** (`save` Wits D 12, `half`, 1.2 s tell: runes circle the arena) on entering P3 and every 20 s: standing in either lit "silent bell" alcove avoids it; caught = 40, saved = 20.
Tale variant: *The Drowned Choir*: P1 keeps up to 4 Wisps alive and Final Verse also fires on entering P2.

**The Lantern-Keeper** (Hal Coalhand, bound; replaces the Choirmaster under "The Coalhand Lantern"; never killed). The player breaks 3 chains on the lantern he carries; only the glowing chain takes damage, and the lantern swings low (reachable from the floor) for 1.2 s after each of his attacks. Hammer Fall (0.70 s, 28, 96 px shockwave each side). Chain Lash (0.65 s, 24, 240 px reach). From the second chain: special **Banked Fire** (`save` Finesse D 12, `half`, 1.1 s tell: lantern flares, two floor bands glow): caught = 40, saved = 20. Success at the Tale event `smiths_mark` gives the condition `smiths_insight`: +2 to these saves (`events.md`). Breaking the third chain ends the fight, counts as beating the boss (`bosses_beaten.lantern_keeper`, XP 210, gold tier 50, boss Embers); `tales.md` sets `brenna_brother_found`.

**The Croupier's Champion.** P1: Deal (0.60 s, fans 3 `cuttable` cards, 24 each). Cut (0.80 s, a line flashes across the arena, then a dash slash for 34). P2 adds special **Roulette Floor** (`save` Finesse D 12, `half`, 1.2 s tell): the floor splits into 8 equal segments; the Champion rolls a visible d20 (`ai` stream); red segments = 2 + floor(roll / 5) (2 to 6) and erupt after the tell for 45, saved = 22. At least 2 segments are always safe. P3 "All In": tells × 0.85, never below the Core Rule 2 floors.
Tale variants: *A Debt Called In*: +1 red segment (still at least 2 safe). *The Ember Wedding*: Deal cards ignite on landing (2 s fire patch). Opening lines for other Tales in `data/dialogue/bosses.json`.

**The Croupier** (Final Hand: on a run that starts with `hands_won` = 3, after the Champion; `dialogue-and-story.md`). Three hands, one per HP third: Dice (Dice Imp bursts, 26), Cards (Card Knight guard plus Deal, 30), Wheel (Roulette Floor plus Wheel Sweep, 40). Special **Last Wager** (once per hand, 1.2 s tell: a spectral d20 rises; `save` Charm D 12, final DC 16). The player chooses by position: inside the marked Fold circle at the tell's end, no roll, no damage, and the Croupier heals 3% max HP; outside (Call), the game pauses for a roll panel (`d20-resolution.md` R10, so Luck may be spent): success = the Croupier staggers 3 s and takes +50% damage; failure = 50 damage. House Rule 1 in fiction: the House must give odds.
**Assists** (`dialogue-and-story.md`): `pip_ally`: Pip's chime plays 0.3 s before each Croupier special, on top of its tell. `ysolde_truth`: the duel starts with +1 Luck token (cap 3).

### Data fields (every id, `data/enemies.json`)

The single list of per-enemy fields other docs read. `poise` 0 means every non-fumble hit staggers (`combat.md` F6); `knock_mult` is k_E in `combat.md` F5; `damage_taken_mult` is T in `combat.md` F1 (no enemy differs from 1.0 at launch; the field exists for Tale or relic modifiers); `no_xp` true gives no XP and no gold (`progression.md`, `run-economy.md`).

| id | Tier | Act | HP | poise | knock_mult | damage_taken_mult | base_xp | no_xp | g | cost |
| - | - | - | - | - | - | - | - | - | - | - |
| `cellar_grunt` | normal | 1 | 40 | 0 | 1.0 | 1.0 | 6 | false | 3 | 2 |
| `rat_swarm` (per rat) | normal | 1 | 12 | 0 | 1.0 | 1.0 | 3 | false | 1 | 3 per pack |
| `cellar_archer` | normal | 1 | 25 | 0 | 1.0 | 1.0 | 6 | false | 4 | 2 |
| `mould_caster` | normal | 1 | 30 | 0 | 1.0 | 1.0 | 8 | false | 4 | 3 |
| `cinder_guest` | normal | 1 | 40 | 0 | 1.0 | 1.0 | 6 | false | 3 | 2 |
| `drowned_thrall` | normal | 2 | 88 | 0 | 0.6 | 1.0 | 8 | false | 3 | 3 |
| `eel_lurker` | normal | 2 | 48 | 0 | 1.0 | 1.0 | 6 | false | 4 | 2 |
| `choir_wisp` | normal | 2 | 32 | 0 | 1.0 | 1.0 | 6 | false | 4 | 2 |
| `card_knight` | normal | 3 | 132 | 0 | 0.7 | 1.0 | 8 | false | 4 | 3 |
| `dice_imp` | normal | 3 | 48 | 0 | 1.0 | 1.0 | 6 | false | 3 | 2 |
| `barrel_brute` | elite | 1 | 530 | 60 | 1.0 | 1.0 | 40 | false | 20 | n/a |
| `siren_matron` | elite | 2 | 770 | 80 | 1.0 | 1.0 | 40 | false | 20 | n/a |
| `hollow_cantor` | elite | 2 | 700 | 80 | 1.0 | 1.0 | 40 | false | 20 | n/a |
| `debt_collector` | elite | 3 | 1330 | 110 | 1.0 | 1.0 | 40 | false | 20 | n/a |
| `cellar_warden` | boss | 1 | 1230 | n/a | 0 | 1.0 | 120 | false | 50 | n/a |
| `rat_king` | boss | 1 | 1030 | n/a | 0 | 1.0 | 120 | false | 50 | n/a |
| `drowned_choirmaster` | boss | 2 | 2300 | n/a | 0 | 1.0 | 120 | false | 50 | n/a |
| `lantern_keeper` | boss | 2 | 3 × 750 | n/a | 0 | 1.0 | 120 | false | 50 | n/a |
| `croupiers_champion` | boss | 3 | 3900 | n/a | 0 | 1.0 | 120 | false | 50 | n/a |
| `croupier` | boss | Final | 4700 | n/a | 0 | 1.0 | 0 | true | 0 | n/a |

Summons (Wisps from the Matron, Cantor and Choirmaster; Grunts from the Warden; Rat Swarms from the Rat King) use their normal row with `no_xp` set to true at spawn. Bosses use Daze (F6) instead of poise.

### Save attacks (`save`, `save_stat`, `save_dc`, `on_save`)

`save_dc` is the base D; the final DC is `D + 2 × (act - 1)` (`d20-resolution.md` F5). Damage is at home act; F1 scales it elsewhere.

| Owner | Attack | save_stat | save_dc (D) | on_save | Fail | Success |
| - | - | - | - | - | - | - |
| `mould_caster` | Spore burst | wits | 12 | half | 12 + poison patch | 6 |
| `cinder_guest` | Fire patch | finesse | 12 | half | 4 per 0.5 s | 2 per 0.5 s |
| `siren_matron` | Lure Song | wits | 12 | negate | pulled 120 px, no damage | nothing |
| `hollow_cantor` | Echo | wits | 12 | half | 24 | 12 |
| `debt_collector` | Collect | charm | 12 | negate | 15% of held gold (min 10) | Collector Dazed 1.5 s |
| `cellar_warden` | Lockdown | wits | 12 | half | 30 | 15 |
| `rat_king` | Plague Cough | might | 12 | half | 20 + poison 4/s for 3 s | 10, no poison |
| `drowned_choirmaster` | Final Verse | wits | 12 | half | 40 | 20 |
| `lantern_keeper` | Banked Fire | finesse | 12 | half | 40 | 20 |
| `croupiers_champion` | Roulette Floor | finesse | 12 | half | 45 | 22 |
| `croupier` | Last Wager | charm | 12 (final DC fixed at 16) | special (Call or Fold, above) | 50 | Croupier staggers 3 s, +50% damage taken |

Room hazards use the same four fields (`rooms-and-floors.md` Hazards).

### States and Transitions

| State | Entry | Exit |
| - | - | - |
| SPAWNING | Spawned by a wave | After 0.6 s to MOVE; invulnerable, harmless |
| MOVE | Default | In range, cooldown 0, token free: WINDUP |
| WINDUP (tell) | Attack chosen | Timer: ATTACK; poise break: STAGGER; Frost Nova: FROZEN |
| ATTACK | Tell complete | Active time ends: RECOVER |
| RECOVER | Attack ends; token released | Timer: MOVE |
| STAGGER | Poise break (`combat.md` F5 time; elites 1.0 s) | Timer ends and on floor: MOVE |
| FROZEN | Frost Nova (non-boss) | After 1.2 s: MOVE |
| DAZED (boss) | F6 | After 2.0 s: MOVE |
| PHASE_SHIFT (boss) | HP crosses a threshold | After 1.5 s: MOVE in the new phase |
| DOWNED (Thrall) | First death | 2.0 s: rise at 40% HP, or DEAD if finished |
| DEAD | HP 0 | Drops, XP, flags |

### Interactions with Other Systems

`combat.md` applies hits via `take_hit(damage, knock, stagger_points)` and reads poise, `knock_mult`, `damage_taken_mult`, `cuttable`. `d20-resolution.md` resolves `save` fields; the `ai` stream drives Dice Imp and Roulette numbers. `progression.md` reads `base_xp` and `no_xp`. `run-economy.md` reads gold tiers. `rooms-and-floors.md` spawns by cost, `spawn_weight` and `requires_tag`. `tales.md` swaps bosses and enemies and scales the Collector. `dialogue-and-story.md` records `deaths_by_enemy.<id>` and `bosses_beaten.<id>` using the ids above.

## Formulas

**F1 Act scaling** (enemy with home act h spawned in act a): `stat_a = stat_h × M(a) / M(h)`.

| Multiplier | Formula | Act 1 | Act 2 | Act 3 |
| - | - | - | - | - |
| HP_mult | 1 + 0.6 (a - 1) | 1.00 | 1.60 | 2.20 |
| DMG_mult | 1 + 0.35 (a - 1) | 1.00 | 1.35 | 1.70 |

XP and gold scale by `act_mult` (`progression.md`) and `M_act` (`run-economy.md`), not here. Rationale: HP_mult sits slightly above the expected player damage multiplier P(a) = 1.0, 1.5, 2.1 (stat scale and percentage bonuses from `combat.md` F1, perks and relics), so each act is a touch tougher. Example: Archer in Act 3: HP 25 × 2.2 = 55; damage 10 × 1.7 = 17.

**F2 HP targets**: `HP = DPS_exp(a) × U × T`, `DPS_exp(a) = 57.1 × 1.026 × P(a) = 58.6 × P(a)` (Shortsword light DPS × expected crit and fumble factor, `d20-resolution.md` F3). U = uptime fraction; T = target seconds.

| Tier | U | T (s) | Example |
| - | - | - | - |
| Normal | 1.0 | 0.7 to 1.1 | Card Knight: 132 / (58.6 × 2.1) = 1.07 s |
| Elite | 0.40 to 0.45 | 20 to 24 | Brute: 58.6 × 0.45 × 20 = 527, so 530 |
| Boss | 0.35 | 50 to 100 | Champion: 123.1 × 0.35 × 90 = 3877, so 3900 |

**F3 Kill XP** (`progression.md` F2): `round(base_xp × act_mult)`, act_mult 1.0, 1.75, 2.5. Card Knight: 8 × 2.5 = 20.

**F4 Damage share**: `share = damage / HP_exp(a)`, `HP_exp = 100 + 10 × (L_exp - 1)` with L_exp 4, 7, 9 (`d20-resolution.md` F5): 130, 160, 180; Final Hand 190 (level 10). Bands: normal 6 to 17% (Rat Swarm judged per pack, 15 / 130 = 11.5%); elite 12 to 22%; boss standard 10 to 24%; failed save at most 30%. Examples: Archer 10 / 130 = 7.7%; Debt Collector Slam 37 / 180 = 20.6%; Last Wager 50 / 190 = 26.3%.

**F5 Attack tokens**: `tokens(a) = 3 + floor((a - 1) / 2)`: 3, 3, 4. A boss holds its own token; its summons share the pool.

**F6 Boss Daze**: damage in a rolling 5.0 s window ≥ 15% of max HP causes 2.0 s Daze, then 10 s immunity. Warden: 185 damage in 5 s.

**F7 Save chance** (`d20-resolution.md` F2, F5): `DC = D + 2 × (act - 1)`; `p = clamp((21 - DC + mod) / 20, 0.05, 0.95)`. Roulette Floor: D 12, Act 3, DC 16; Finesse +2: (21 - 16 + 2) / 20 = 35%.

## Edge Cases

- **Dice Imp face 6 (144 px) on a narrow platform**: 0.60 s warning; dropping through or rolling (151 px) clears it. A die landing off-floor bursts on first contact.
- **Eel Lurker in a room without water**: composition forbids it (`requires_tag: water`); if a Tale forces one, a Drowned Thrall replaces it.
- **Thrall downed as the last enemy of a wave**: the wave clears only when it is DEAD or 2.0 s pass without rising.
- **Collect with 0 gold**: the save still rolls; nothing is taken; a save still Dazes him.
- **Player at low HP and a failed save**: full damage applies; the 30% cap protects a healthy player, so no single roll ends a run from full HP.
- **Roulette Floor while airborne**: segments test the player's x at eruption; feet more than 128 px above the floor are safe.
- **Damage during PHASE_SHIFT**: discarded (invulnerable).
- **Summons alive at boss death**: collapse instantly, no XP or gold.
- **Lantern-Keeper's chain at 0 while he is mid-attack**: the attack completes, then the next chain glows after a 1.5 s PHASE_SHIFT.
- **Croupier Last Wager with the player half in the Fold circle**: the player's feet position decides.
- **Degenerate: farming summons**: `no_xp`, no gold.
- **Degenerate: always Fold**: legal; costs 9% boss HP in heals and every stagger window. A cautious line, not a dominant one.
- **Degenerate: cheesing Card Knights from above**: intended counterplay; it turns to face upward attacks after 1.0 s.

## Dependencies

| Doc | Direction | Contract |
| - | - | - |
| `combat.md` | Both | Hits, crits, fumbles, poise rule, knock and damage-taken multipliers; this doc authors the per-enemy values. |
| `d20-resolution.md` | Both | Save resolution and DC formula; `ai` stream; 35% cap. |
| `progression.md` | Provides | `base_xp`, `no_xp`. |
| `run-economy.md` | Provides | Gold tiers per id. |
| `meta-progression.md` | Provides | Elite and boss kill events for Embers. |
| `rooms-and-floors.md` | Provides | Cost, `spawn_weight`, `requires_tag`, spawn kinds. |
| `weapons-and-relics.md` | Both | Elite and boss rewards; relics keep player damage near P(a). |
| `tales.md` | Used by | Rat King, Hollow Cantor, Cinder Guest, Lantern-Keeper, Collector ambush scaling. |
| `events.md` | Uses | `smiths_mark` bonus to Lantern-Keeper saves. |
| `dialogue-and-story.md` | Both | Ids for death and boss flags; Final Hand assists. |
| `game-data.md` | Uses | `data/enemies.json` schema and validation. |

## Tuning Knobs

`data/balance.json` section `enemies` unless noted.

| Knob | Default | Safe range | Category | Affects |
| - | - | - | - | - |
| `hp_mult_step` | 0.6 | 0.4 to 0.8 | Curve | Act 2 and 3 toughness |
| `dmg_mult_step` | 0.35 | 0.25 to 0.5 | Curve | Damage share per act |
| `tell_floor_normal` / `_elite` / `_save` | 0.40 / 0.60 / 1.00 s | 0.35 to 0.6 / 0.5 to 0.8 / 0.8 to 1.5 | Feel | Readability vs pressure |
| `tokens_base` | 3 | 2 to 5 | Feel | Simultaneous attacks |
| `save_damage_cap` | 0.30 | 0.2 to 0.35 | Gate | Pillar 2 guarantee |
| `boss_daze_pct` / `_window` | 0.15 / 5 s | 0.1 to 0.25 / 3 to 8 | Feel | Burst reward |
| Per-enemy hp, damage, speed, tell, poise, base_xp, g | tables above | ±30% (tells never below floor) | Feel | `data/enemies.json` |
| Boss phase thresholds | tables above | ±10 points | Gate | `data/enemies.json` |

## Visual/Audio Requirements

Every enemy needs idle, move, windup, attack, recover, stagger and death animations; windup frames carry the tell pose. Save specials share one ground-marker style (pulsing outline tinted by save stat) so players learn it once. Each tell has a unique sound on its first frame.

## Game Feel

Hit-stop and shake per `combat.md` R12. A poise break or Daze plays a gold flash so the opening reads instantly.

## UI Requirements

Normal enemies show a 16 px HP bar once damaged. Elites and bosses show a named bar at the top with phase notches; the Lantern-Keeper shows three chain icons. Real-time saves use the pop-up in `d20-resolution.md` R10.

## Cross-References

`combat.md`, `d20-resolution.md`, `progression.md`, `run-economy.md`, `meta-progression.md`, `rooms-and-floors.md`, `run-map.md`, `weapons-and-relics.md`, `tales.md`, `events.md`, `dialogue-and-story.md`, `game-data.md`.

## Acceptance Criteria

1. Data validator: every attack's `windup` ≥ its tier floor (0.40, 0.60, 1.00 s); build fails otherwise.
2. Data test: every damage value's F4 share lies in its tier band; every `save` attack's failure damage ≤ 0.30 × HP_exp.
3. Test room: standing inside an enemy for 10 s without it attacking deals 0 damage.
4. Unit test: a non-fumble hit on a Cellar Grunt in WINDUP moves it to STAGGER and no damage comes from that windup; a fumble does not.
5. Unit test: with 6 grunts in range in Act 1, never more than 3 are in WINDUP or ATTACK at once.
6. Unit test: F1 on Cellar Archer for Act 3 returns 55 HP and 17 damage; F3 on Card Knight returns 20 XP.
7. Unit test: Roulette Floor lights 2 to 6 of 8 segments for every roll 1 to 20.
8. Unit test: a Drowned Thrall killed by a heavy stays dead; killed by a light non-crit it rises once at 40% HP.
9. Integration test: under "A Debt Called In", the Act 1 Collector ambush spawns with 665 HP.
10. Integration test: with `ysolde_truth` set, the Croupier duel starts with Luck +1 (capped at 3).
11. Playtest: 5 testers fight each Act 1 enemy; at least 4 of 5 can name the tell of the attack that last hit them.
12. Playtest: median Cellar Warden fight 50 to 80 s for a level 3 to 4 Shortsword player; median Barrel Brute 15 to 30 s.

## Open Questions

- Act 3 holdovers (Archer, Wisp) are a decision of this doc; replace them if Act 3 gets more unique enemies.
- The Collector's Act 1 ambush (665 HP as a final wave) is stronger than the Act 1 elite; confirm the scale with `tales.md` after playtest.
- P(a) = 1.0, 1.5, 2.1 is a contract with `combat.md`, `progression.md` and `weapons-and-relics.md`; a balance pass must confirm it with real builds.
