<!-- PROTOTYPE - NOT FOR PRODUCTION -->
<!-- Question: Is moving and fighting in one room fun for 60 seconds? -->
<!-- Date: 2026-12-05 -->

# Concept Prototype Report: feel-room

> **Date**: 2026-12-05
> **Prototype Path**: Engine (Godot 4.7.2)
> **Concept File**: design/game-brief.md

---

## Hypothesis

If the player moves and fights in one cellar room against a melee grunt and a ranged
archer, with d20 crits and fumbles and a Fortune Roll between waves, they will keep
playing past 60 seconds, shown by them choosing to play on to wave 3 or beyond.

---

## Riskiest Assumption Tested

That side-on melee with platforming feels crisp enough to carry the whole game, and
that d20 randomness adds excitement rather than frustration. Not yet proven: nobody
has played it.

---

## Approach

One room, built entirely in code (no hand-made scenes beyond the root), placeholder
shapes, a wave spawner and a HUD. Built and machine-tested in one session.

**Path chosen:** Engine
**Reason for path:** a platformer and action game, where feel is the hypothesis, so
it is tested in Godot, which the game will ship in.

**Shortcuts taken (intentional):**
- Hardcoded tuning constants at the top of each script
- Placeholder shapes, no sound, no menus
- Enemies and arrows use simple rectangle checks, not physics areas

---

## Result

Machine testing only, in a cloud copy of Godot 4.7.2:
- Script compile: no errors.
- 60 s bot run: reached wave 4 with 17 kills and 75/100 health; a 120 s run reached
  wave 7 with 47 kills. No runtime script errors.
- Idle run: the player died at 0:15 on wave 1 and the death screen and timer froze
  as intended.
- Screenshots show the d20 Fortune Roll, the archer's aim line, enemies climbing onto
  platforms, hit flashes and the "Blessed blade" status.

The bot surviving two minutes suggests the early waves may be too easy for a skilled
player; that is a tuning question for the human play test.

---

## Metrics

| Metric | Value |
|--------|-------|
| Path used | Engine |
| Iterations to playable | 3 (parse fix, enemy platform fix, bot jump fix) |
| Prototype duration | about 1 hour |
| Playtesters | 0 people; 1 scripted bot |
| Feel assessment | Not assessed: needs a person |
| Hypothesis verdict | NOT ASSESSED |

---

## Recommendation: NOT ASSESSED (built but nobody has played it)

The build runs and plays through without errors, but the question is about feel,
which only a person can judge. Next step: Christian plays it for five minutes and
says what felt good, what felt floaty or unfair, and whether the d20 moments landed.
