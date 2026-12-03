Status: done
Blocked by: 04

# 10: Hybrid classes

- **Spec:** 001 (M1)
- **Process step:** 2.11
- **Goals affected:** G1, G3
- **User stories:** 5, 6, 8, 26, 29

## What to build
The six hybrid and remaining pure classes (Diplomat, Tracker, Quartermaster, Chemist, Blackmailer, Chameleon) with role choice for hybrids, the hybrid tax, and in-combat and pre-applied revives.

## Acceptance criteria
- [x] All nine classes are playable and appear as AI teammates
- [x] Hybrids choose a role at recruit and can change it between missions
- [x] A hybrid in a role does about 10% less than the pure class
- [x] The Chameleon revives in combat, the Blackmailer pre-revives, the Quartermaster revives itself

## Comments
- 2026-12-03 (session 10): all criteria pass on the creator's PC (124 tests), covered by `tests/scenarios/test_all_classes.gd` and `test_class_kits.gd`. The Quartermaster's Backup Plan self-revive got its own test this session. Balance across classes is left to ticket 12 (see the backlog).
