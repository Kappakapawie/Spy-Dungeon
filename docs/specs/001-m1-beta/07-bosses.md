Status: ready-for-agent
Blocked by: 04, 06

# 07: Bosses

- **Spec:** 001 (M1)
- **Process step:** 2.8
- **Goals affected:** G1
- **User stories:** 41, 43–48

## What to build
The four bosses with their abilities, main mechanics, phases and loot tables, and enemy archetypes for the three lairs.

## Acceptance criteria
- [ ] The Dancer's charm lasts 8 s unless dispelled or crowd-controlled
- [ ] The Old Boys buff each other until dealt with
- [ ] The Gentleman Traitor's Poisoned Toast stacks a healing-received reduction (25% per stack, max 75%, not purgeable) on his target; shields and defensive cooldowns are the answer
- [ ] Ace of Spies changes disguise per phase and leaves incendiary ground
- [ ] The Phantom Network summons decoys and enrages on a timer
- [ ] Each boss drops 2 items from its 6-item table
- [ ] Scenario tests show each boss's counter working and its absence hurting

## Comments
- 2026-12-03 (creator): bosses should vary across the many fights of a run, for example one whose healing debuff makes life harder for the tank and healer. Added as Poisoned Toast; needs a `healing_taken` effect kind in the simulation.
