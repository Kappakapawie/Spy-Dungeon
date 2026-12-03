Status: done
Blocked by: 03

# 04: Starting classes

- **Spec:** 001 (M1)
- **Process step:** 2.5
- **Goals affected:** G1, G3
- **User stories:** 21, 25, 29, 35

## What to build
Full kits for the Enforcer, Confessor and Infiltrator: core skills, learnable skill pools, three talent trees each, default behaviour rules per role, interrupts, dispels, crowd control and revive out of combat.

## Acceptance criteria
- [x] Each starting class has 3 core skills, 10 learnable skills and 3 trees of 10 talents
- [x] Default rules let each class do its role with no player edits
- [x] Scenario tests show an interrupt stopping a cast, a dispel removing an effect, and a Confessor reviving a downed ally while resting

## Comments
- 2026-12-03: Done. 43 tests pass on the creator's PC. Demo fight now has a Fixer to interrupt and purge; enemy damage tuned to 2.75x from the balance probe.
