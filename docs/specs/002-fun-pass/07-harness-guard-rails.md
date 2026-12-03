Status: ready-for-agent
Blocked by: 01, 05

# 07: Harness guard rails for pace and run length

- **Spec:** 002 (M1)
- **Process step:** 2.12a
- **Goals affected:** G2
- **User stories:** 6, 7, 35, 37

## What to build
The balance harness plays whole runs on the new map with autopilot route and reward choices, and fails the suite when the pace or the "every run ends" promise breaks. Tuning itself stays postponed (decision 0036).

## Acceptance criteria
- [ ] The harness plays whole runs including route and reward choices
- [ ] It fails if the average trash fight exceeds 20 seconds of watching
- [ ] It fails if any simulated run exceeds 45 minutes
- [ ] It fails unless most seeds die before operation 3
- [ ] It reports run length, operation reached and win rate

## Comments
