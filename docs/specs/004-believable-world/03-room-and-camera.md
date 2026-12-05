Status: done
Blocked by: None

# 03: 2.5D room and camera behind the fight view's seam

- **Spec:** 004 (M1)
- **Process step:** 2.12c
- **Goals affected:** G1, G2
- **User stories:** 11–15, 19

## What to build
A real fight plays in a 3D room: floor, walls and lighting with the comic ink outline, seen from an angled camera that zooms between a whole-lair view and a close one. Units are plain-shape billboards (always facing the camera, feet on the floor) placed from the sim's positions, nearer ones drawn in front, with agents, enemies and the boss told apart at a glance. The fight view keeps its seam: events still stream through the fight reading and the cinematic director, the HUD (team frames, speed control, captions, log) stays, and the simulation is untouched. Start with the casino's floor plan; any lair without a room falls back to a plain room.

## Acceptance criteria
- [x] Headless tests: sim positions map onto the floor, draw order follows depth, zoom stays within its limits
- [x] A real fight streamed through the new view produces the same beats and best moments as before
- [x] Encounter suite and guard rails pass unchanged
- [x] A captured frame checked by eye: who's who is readable at both zoom levels

## Comments

- **Built (Claude, 2026-12-05):** `LairRoom` (src/view) is a 3D room behind the fight view: the lair's floor pattern, back and side walls (the front stays open like a doll's house), its props as ink-outlined boxes, a sun with shadows, and a camera looking down at 55° that frames the fight (with head room for the tallest boss, and room above the team frames), pushes in on a beat's target, and zooms out to the whole lair with the mouse wheel or +/-. Units are plain-shape cut-outs that always face the camera, feet on the floor, in the team colour with the look's shape as a chest badge, a ring on the floor by team, a paper halo for the player's agent, lying down when out; bosses stand taller. Burning ground is a disc on the floor. The fight view keeps its seam: events still stream through the fight reading and the director, and the overlay draws names under the feet and bars, cast bars and markers over the heads at the room's screen points. Checked by eye in captured frames of the Dancer fight, close and whole-lair. 338 tests pass, guard rails included; the simulation is untouched.
