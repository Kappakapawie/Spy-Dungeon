Status: ready-for-agent
Blocked by: 03

# 04: Cutout rig and the animation set, with placeholders

- **Spec:** 004 (M1)
- **Process step:** 2.12c
- **Goals affected:** G1, G2
- **User stories:** 16–17, 19, 24

## What to build
Characters in the room become cutout puppets: a rig is named parts (head, torso, arms, legs, props), each with an image, a pivot and a parent, built from data. One shared animation set plays over the top for humour and readability: idle, walk, wind-up, hit, hurt, knocked down (slapstick), revive and a hammy boss death, with tuned squash and stretch, wind-up length and knockback. Animations follow sim events and never hold the fight up. Placeholder rigs use plain shapes with the same parts, so the creator's layers swap in with no code change. Every character in the three lairs and all nine agent classes get a placeholder rig.

## Acceptance criteria
- [ ] Headless tests: a rig built from part data plays every animation and hits its key poses at the right times
- [ ] Swapping placeholder parts for image parts keeps every animation working
- [ ] Watching time stays inside the G2 rails in the harness
- [ ] Captured frames of a fight checked by eye: wind-ups, hits and knockouts read and are funny

## Comments
