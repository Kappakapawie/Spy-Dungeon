Status: ready-for-agent
Blocked by: 03

# 06: Talent rework: tricks instead of flat stats

- **Spec:** 003 (M1)
- **Process step:** 2.12b
- **Goals affected:** G1, G3
- **User stories:** 25, 26, 29

## What to build
Each talent tree keeps at most one pure-stat talent. The rest change how skills work: add an opening to a skill, make a skill an exploit, change timing, add a side effect or remove a cost. Each talent states its change in plain words on the talent screen. The autopilot still fills trees sensibly.

## Acceptance criteria
- [ ] Data test: at most one pure-stat talent per tree
- [ ] Every talent's description says what it changes
- [ ] A scenario test per class shows one reworked talent changing a fight
- [ ] Spec 002 guard rails still pass

## Comments
