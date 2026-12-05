Status: done
Blocked by: 03

# 04: Cutout rig and the animation set, with placeholders

- **Spec:** 004 (M1)
- **Process step:** 2.12c
- **Goals affected:** G1, G2
- **User stories:** 16–17, 19, 24

## What to build
Characters in the room become cutout puppets: a rig is named parts (head, torso, arms, legs, props), each with an image, a pivot and a parent, built from data. One shared animation set plays over the top for humour and readability: idle, walk, wind-up, hit, hurt, knocked down (slapstick), revive and a hammy boss death, with tuned squash and stretch, wind-up length and knockback. Animations follow sim events and never hold the fight up. Placeholder rigs use plain shapes with the same parts, so the creator's layers swap in with no code change. Every character in the three lairs and all nine agent classes get a placeholder rig.

## Acceptance criteria
- [x] Headless tests: a rig built from part data plays every animation and hits its key poses at the right times
- [x] Swapping placeholder parts for image parts keeps every animation working
- [x] Watching time stays inside the G2 rails in the harness
- [x] Captured frames of a fight checked by eye: wind-ups, hits and knockouts read and are funny

## Comments

- **Creator (2026-12-05):** likes the little stand-in men as they are and asked for them to shoot, get knocked back and so on, and for an in-game animation template to see what they're drawing for.
- **Built (Claude, 2026-12-05):** `CutoutRig` (src/view) builds a puppet from part layers, pinned where each part overlaps its parent at the shoulder, hip or neck (`CutoutCheck.pivot_of`), and plays one shared set: idle, walk, wind_up (while casting), dizzy (while stunned), down, punch, shoot (with a muzzle flash), support, hurt, knockback, knockout, get_up and a 2.2 s hammy boss_death, with hurt and knocked-out faces. The little men are built from the same layers the creator hands over, so `art/cutouts/characters/<name>/` swaps in with no code change. `LairRoom` gives every unit a puppet on its cut-out and acts out each event: a punch up close or a shot from range, a flinch, a knockback on a big hit (the puppet slides back and shuffles home; the sim position never moves), a slapstick knockout, getting back up. Puppets speed up with the fight up to 2.5x, play in slow motion during beats and freeze on pause and held frames. The animation template (HQ, "Animation template") plays every animation side by side, with joints and layers shown on request, and previews any character folder or lists what's wrong with it. Checked by eye in captured frames. The harness doesn't use the view, so watching time is unchanged. 355 tests pass.
