Status: ready-for-agent
Blocked by: None

# 03: 2.5D room and camera behind the fight view's seam

- **Spec:** 004 (M1)
- **Process step:** 2.12c
- **Goals affected:** G1, G2
- **User stories:** 11–15, 19

## What to build
A real fight plays in a 3D room: floor, walls and lighting with the comic ink outline, seen from an angled camera that zooms between a whole-lair view and a close one. Units are plain-shape billboards (always facing the camera, feet on the floor) placed from the sim's positions, nearer ones drawn in front, with agents, enemies and the boss told apart at a glance. The fight view keeps its seam: events still stream through the fight reading and the cinematic director, the HUD (team frames, speed control, captions, log) stays, and the simulation is untouched. Start with the casino's floor plan; any lair without a room falls back to a plain room.

## Acceptance criteria
- [ ] Headless tests: sim positions map onto the floor, draw order follows depth, zoom stays within its limits
- [ ] A real fight streamed through the new view produces the same beats and best moments as before
- [ ] Encounter suite and guard rails pass unchanged
- [ ] A captured frame checked by eye: who's who is readable at both zoom levels

## Comments
