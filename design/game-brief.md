# Game Brief: Last Orders

<!-- One-page brief for Last Orders (repository: Dungeon-Smash). Written 2026-12-05
from Christian's pitch and the plan doc https://claude.ai/artifact/NNL9hLTGZk6F7nhqJgEehj.
Marks: unmarked = Christian said it; *(provisional)* = recommended default not yet
confirmed; *(guessed)* = filled in by Claude Code Game Studios. -->

## In your words

It's a high definition pixel art rogue-like, side on scroller, part platformer part ARPG style. You start lvl 1 as an adventurer in a tavern and keep going through levels gaining in experience, gear, magic and more.

Last Orders it is.

Can you add creative elements that are D&D esque in nature, obviously without ingriging copyright. But D20 situations.would be good to weave into it.

**Pitch:** Walk out of the tavern a level 1 nobody and fight, jump and loot your way down through ever-changing levels until you are a walking arsenal, or until last orders are called on your run. *(guessed)*

**Genre:** Side-scrolling action roguelite: platformer meets action RPG.

**Controls:** Gamepad first, keyboard fully supported: move, jump (double jump), dash, light attack, heavy attack, dodge roll, cast spell, interact. *(provisional)*

**Question:** Is moving and fighting in a single room fun for 60 seconds with placeholder art? *(provisional)*

**Hooks:** Every run starts at the tavern bar at level 1; experience, gear and magic grow within the run so each descent tells a rags to riches story. *(inferred (strong))* Tabletop dice drive the drama: every swing rolls a d20 (20 crits, 1 fumbles), and a Fortune Roll between rooms can bless or curse the next fight. Generic tabletop ideas only (d20, skill checks, saving throws, crits and fumbles, classic fantasy archetypes); no names, monsters, settings, spells or rules text from any published game.

**Intent:** payoff builds *(from the pitch: "keep going through levels gaining in experience, gear, magic and more")*

## Look and references
- Look: high definition pixel art, side on; 640 x 360 native, integer scaled; characters about 48 to 64 px tall; warm candlelit tavern against darker, colder dungeon levels; 2D lighting for torches and spells. Palette and tone still to be chosen. *(provisional)*
- References: none given yet.
- View: 2D · Camera: side-on, smooth follow with a little look-ahead in the direction of travel. *(provisional)*

## First minute
The adventurer stands at the tavern bar. A few steps teach walking and jumping; the door leads straight into the first room, where a lone weak enemy teaches attack and dodge by doing. Killing it drops gold and the first XP; a second, slightly tougher pair arrives, and the first level-up offers a choice of three perks. *(guessed)*

## Challenge
Real trouble starts within the first two or three rooms: mixed enemy types that punish standing still. Dying ends the run and sends you back to the tavern at level 1, keeping only permanent unlocks. Deeper levels bring elites, a boss at the end of each biome and harsher enemy mixes. *(provisional)*

## Core loop
- Fight and platform through a room, dodging and spending mana on spells.
- Earn XP, gold and gear drops; level up and pick a perk; equip what fits the build.
- Reach the exit and go deeper, where the risk and the rewards are greater.
- Die (or win), return to the tavern, spend on unlocks, and start a new run. *(provisional)*

## Goal & fail state
- Goal: get as deep as possible and beat each biome's boss; a full run ends at the final boss. *(provisional)*
- Fail: health reaches zero; the run ends and you restart at level 1 in the tavern. *(provisional)*

## Features
- [ ] Responsive movement: run, jump with coyote time, double jump, dash, drop-through platforms
- [ ] Melee combat: three-hit combo, heavy attack, dodge roll, hit-stop and knockback
- [ ] Magic: mana bar and four spells
- [ ] XP and level-ups with a choice of three perks
- [ ] Gear: weapon, armour and trinket slots with random bonuses
- [ ] Generated levels from hand-made room chunks, ending in a boss
- [ ] Tavern hub: start point, shop and permanent unlocks
- [ ] d20 moments: crits and fumbles on every swing, a Fortune Roll between rooms (built in the feel prototype)

## Your systems
- experience · thin stand-in
- gear · thin stand-in
- magic · thin stand-in
- levels · thin stand-in
- tavern · thin stand-in
- d20 rolls · in the slice

## Keep
-

## Avoid
-

## Out of scope
- Co-op and online play (single player only for now) *(provisional)*
- Console and mobile versions (PC first) *(provisional)*
- Story and dialogue beyond flavour text *(guessed)*
- Save and quit mid-run *(guessed)*

## Build order
1. One room: movement, melee combo, dodge and two enemy types; the way to lose is health reaching zero. Prove fighting is fun for 60 seconds.
2. XP, level-ups and perk choices.
3. Gear drops and the equipment screen.
4. Magic: mana and four spells.
5. Three generated floors and a boss.
6. Tavern hub, death loop and permanent unlocks.
7. First biome at final art quality (vertical slice).

---
**Kill condition:** if movement and combat still feel floaty or unresponsive after two tuning rounds in the feel prototype. *(guessed)*

**Who it's for / what they feel:** players who enjoy action roguelites and loot; the feeling of growing from nobody to powerhouse in one run. *(guessed)*

**Games you love / don't:** not given yet.
