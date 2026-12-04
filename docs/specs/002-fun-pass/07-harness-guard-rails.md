Status: done
Blocked by: 01, 05

# 07: Harness guard rails for pace and run length

- **Spec:** 002 (M1)
- **Process step:** 2.12a
- **Goals affected:** G2
- **User stories:** 6, 7, 35, 37

## What to build
The balance harness plays whole runs on the new map with autopilot route and reward choices, and fails the suite when the pace or the "every run ends" promise breaks. Tuning itself stays postponed (decision 0036).

## Acceptance criteria
- [x] The harness plays whole runs including route and reward choices
- [x] It fails if the average trash fight exceeds 20 seconds of watching
- [x] It fails if any simulated run exceeds 45 minutes
- [x] It fails unless most seeds die before operation 3
- [x] It reports run length, operation reached and win rate

## Comments

**2026-12-04 (session 10), done.**

What the guard rails check: `tests/scenarios/test_guard_rails.gd` plays 18 whole uncapped runs once (Enforcer tank, Confessor healer, Infiltrator DPS; seeds 1-6) through `BalanceHarness.run_report`, with the autopilot choosing route, rewards, shop and rules. It fails if any run doesn't end, if the average trash fight (weighted by fights; Elites and bosses counted apart) passes 20 s of watching, if any run passes 45 minutes, or unless most runs lose an agent for good (the player or a teammate) before operation 3, as spec 002 words it. It prints each run and a GUARD line with run length, operation reached, win rate and deaths by operation.

Reality against the spec: with the numbers from ticket 05 the last rail failed. 9 of 18 runs lost anyone before operation 3 (not most) and 9 won (story 37 wants wins rare). So I made the smallest change that holds the rail, not the postponed tuning (0036): Heat now adds 30% enemy damage a level instead of 15%, and health stays at 15% so fight lengths keep. Research: Hades' Hard Labor adds 20% enemy damage a rank, up to five ranks ([rpgsite](https://www.rpgsite.net/feature/10287-hades-pact-of-punishment-heat-modifiers-and-how-to-maximize-your-rewards)), so damage is the usual first lever for difficulty that doesn't slow fights.

Sweep (18 runs each): damage step 0.15 gave 9 wins, 9 with an early loss, 13.0 min on average; 0.30 gave 7 wins, 11 with an early loss, 12.2 min; 0.45 gave 6 wins, 12 with an early loss, 11.6 min. 0.30 is the smallest step that passes.

Measured now: 12.2 min on average, longest 21.1, operation 2.2 reached on average, 7 won (39%), deaths 5 in operation 1, 5 in operation 2 and 1 in operation 3, trash 13.5 s. Bosses: Traitor 89.5 s (close to the 90 s limit), Admiral 75 s and 0 of 4 won in isolation. Unlocks: 0.97 a run.

Still for balance: 5 of 11 deaths in operation 1 at 3-5 minutes is too early for G2 (15-30 minutes), and 39% wins is not yet rare. In the backlog.

