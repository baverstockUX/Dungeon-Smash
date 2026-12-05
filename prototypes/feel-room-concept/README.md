<!-- PROTOTYPE - NOT FOR PRODUCTION -->
<!-- Question: Is moving and fighting in one room fun for 60 seconds? -->
<!-- Date: 2026-12-05 -->

# Last Orders: feel prototype (feel-room)

**Status:** in progress. Built and machine-tested; not yet played by a person.

## Hypothesis

If the player moves and fights in one cellar room against two enemy types, with a
d20 rolled on every swing and a Fortune Roll between waves, they will want to keep
playing past 60 seconds, shown by them choosing to play on to wave 3 or beyond.

## How to run it

**In a browser:** https://baverstockux.github.io/Dungeon-Smash/ (rebuilt automatically by
`.github/workflows/web-prototype.yml` whenever this folder changes on `main`). Click the
game once so it receives the keyboard.

**In the Godot editor:**


1. Install **Godot 4.7.2** (standard edition, not .NET) from
   https://godotengine.org/download/archive/4.7.2-stable/
2. Get this repository (clone it, or "Download ZIP" on GitHub and unzip).
3. Open Godot, choose **Import**, and select
   `prototypes/feel-room-concept/project.godot`.
4. Press **F5** (or the play button, top right) to play.

## Controls

| Action | Keyboard | Gamepad |
|---|---|---|
| Move | A / D or arrow keys | Left stick or d-pad |
| Jump (tap again in the air to double jump) | Space or Z | A |
| Drop through a wooden platform | S (or Down) + Jump | Down + A |
| Light attack (press up to 3 times for a combo) | J or X | X |
| Heavy attack | K or C | Y |
| Roll on the ground, dash in the air | L or Shift | B or RB |
| Restart | R | Start |
| Show hitboxes | F1 | |

**On a phone or tablet:** hold it sideways. On-screen buttons appear automatically:
arrows and a down button on the left, JUMP, ATK (attack), HVY (heavy) and DASH on the
right, and R (restart) top right. You can move and attack at the same time, and slide
your thumb between the arrows. Test them on a desktop with `-- --touch`.

## What is in it

- Movement: run, variable-height jump, coyote time, jump buffering, one double jump,
  one air dash per jump, a ground roll that makes you briefly invulnerable, and
  drop-through platforms.
- Combat: a three-hit light combo (the third hit launches), a slow heavy attack,
  hit-stop, knockback and screen shake. Swings cut arrows out of the air.
- **d20 rolls:** every swing rolls a d20. A natural 20 is a critical hit (double
  damage, bigger knockback, "NAT 20! CRIT"); a natural 1 is a fumble (half damage,
  no knockback).
- **Fortune Roll:** after each wave a d20 tumbles on screen. 1: two extra foes next
  wave. 2 to 7: one extra foe. 8 to 13: +20 health. 14 to 19: blessed blade (+50%
  damage next wave). 20: full heal and blessed blade.
- Enemies: a **grunt** that raises its club (red pip) before lunging, and an
  **archer** that shows its aim line before firing. Any hit staggers them, so you can
  interrupt a wind-up. Both hop onto platforms and over the stone block.
- Endless waves that grow each time; the run ends when health reaches zero.

Every tuning value is a constant at the top of `player.gd` and `enemy.gd`.

## Shortcuts taken on purpose

Placeholder shapes instead of art, no sound, no menus, no progression or loot. The
art quality bar (Opus critics, 8/10) applies to real art, which starts after the art
bible, not to these placeholders.

## Machine testing

`godot --path . -- --autoplay` runs a crude bot for 60 seconds, logs state every
second and saves screenshots to the Godot user folder (`--seconds=N` to change the
length, `--idle` to stand still and test the death screen). In the cloud session
the bot reached wave 4 to 7 without script errors, and the idle run reached the
death screen. Screenshots are in `production/qa/evidence/feel-room/`.

## Findings

Not yet played by a person. Fill this in after the first play test.
