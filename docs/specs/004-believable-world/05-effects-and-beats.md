Status: done
Blocked by: 03

# 05: Effects, beats and the letterbox in 2.5D

- **Spec:** 004 (M1)
- **Process step:** 2.12c
- **Goals affected:** G1, G2
- **User stories:** 18–19

## What to build
Everything spec 003 made visible works in the room: ability effects, opening markers, zones on the floor, health bars and captions over billboards, and the cinematic beats (slow motion, letterbox, a camera push-in on the target in 3D, the accent flash, the comic panel). The beats' timing and rationing don't change (0055).

## Acceptance criteria
- [x] A fight in the room shows effects, markers, zones and beats; tests check beats still fire at the same moments
- [x] The push-in frames the beat's target from the angled camera
- [x] Watching time in beats is still reported and inside the rails
- [x] Captured frames of a combo kill and a clutch save checked by eye

## Comments

- **Built (Claude, 2026-12-05):** `FightEffects` (src/view) turns events into comic hit effects drawn at the room's screen points: an ink-and-paper tracer for a shot from range, a paper impact star (1.8x on a big hit or crit), rising green pluses for a heal, a paper ring popping for a shield; at most 40, aged with animation time. Damage and heal events from damage or healing over time and burning ground now carry `periodic`, so ticks get no tracer or star (an event field for the view; no rule changed, the guard rails hold). Burning ground is a danger-coloured disc with an ink rim. Opening markers, shields, cast bars and health bars sit over the heads (ticket 03). Beats: the camera now centres the push-in on the beat's target as a close-up (11 units away), and the team frames step aside with the captions while the letterbox is up. Checked by eye: a save beat at the Gentleman Traitor, a combo-kill beat's close-up and a shot's tracer and star on the embassy parquet. Beats fire at the same moments as before (test from ticket 03); the harness's watching time is unchanged. 361 tests pass.
