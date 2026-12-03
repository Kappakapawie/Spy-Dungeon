Status: done
Blocked by: 01

# 02: Combat simulation core

- **Spec:** 001 (M1)
- **Process step:** 2.2
- **Goals affected:** G1
- **User stories:** 21–29, 34

## What to build
The encounter simulation as a deep module: fixed 0.1 s tick, seeded random generator, stats, abilities with cooldowns and the global cooldown, the three resource types, threat and taunt, physical mitigation, simple grid movement, behaviour rules, and an ordered event log. Placeholder abilities only.

## Acceptance criteria
- [x] The same setup and seed always give the same event log
- [x] Enemies attack the highest-threat agent and switch only past 110% (melee) or 130% (ranged)
- [x] Healing creates threat split across engaged enemies
- [x] Mana regenerates fully only after 5 s without spending
- [x] The first matching behaviour rule fires and emits an event
- [x] Scenario tests cover each rule above at the encounter seam

## Comments
- 2026-12-03: Done. 20 scenario tests pass on the creator's PC (Godot 4.7.2, GUT 9.6.1).
- Movement is straight-line for now; grid pathing comes with real maps (ticket 03 or 07). Setups (combo points) and melee swing timers move to ticket 04 with the class kits.
