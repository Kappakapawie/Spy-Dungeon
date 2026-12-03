Status: ready-for-agent
Blocked by: 05, 06, 07

# 08: Mission chain and death

- **Spec:** 001 (M1)
- **Process step:** 2.9
- **Goals affected:** G1, G2
- **User stories:** 1, 7–10, 13, 28, 29, 49–54, 59

## What to build
The run state machine end to end: HQ, recruit, briefing with AI teammates filling open roles, missions with pulls and rests, the operation, Heat escalation, revives in and out of combat, permadeath, after-action report, death recap and saving.

## Acceptance criteria
- [ ] A whole run plays from recruit to death
- [ ] AI teammates fill exactly the open roles
- [ ] Resting between fights restores only part of health and mana (decision 0027)
- [ ] A downed agent revived before the mission ends survives; one still down at the end dies
- [ ] A team wipe ends the run
- [ ] Clearing an operation raises Heat
- [ ] The after-action report lists up to three key moments; the death recap shows the last ten seconds
- [ ] Quitting and restarting continues the run

## Comments
- 2026-12-03 (creator): the team should not heal fully between fights. Implemented in `Rest` (decision 0027); the mission runner must use it.
