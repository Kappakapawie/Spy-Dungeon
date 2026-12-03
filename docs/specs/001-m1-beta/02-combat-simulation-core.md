Status: ready-for-agent
Blocked by: 01

# 02: Combat simulation core

- **Spec:** 001 (M1)
- **Process step:** 2.2
- **Goals affected:** G1
- **User stories:** 21–29, 34

## What to build
The encounter simulation as a deep module: fixed 0.1 s tick, seeded random generator, stats, abilities with cooldowns and the global cooldown, the three resource types, threat and taunt, physical mitigation, simple grid movement, behaviour rules, and an ordered event log. Placeholder abilities only.

## Acceptance criteria
- [ ] The same setup and seed always give the same event log
- [ ] Enemies attack the highest-threat agent and switch only past 110% (melee) or 130% (ranged)
- [ ] Healing creates threat split across engaged enemies
- [ ] Mana regenerates fully only after 5 s without spending
- [ ] The first matching behaviour rule fires and emits an event
- [ ] Scenario tests cover each rule above at the encounter seam

## Comments
