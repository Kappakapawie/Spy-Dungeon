Status: ready-for-agent
Blocked by: None

# 01: Quick fights and the between-fight card

- **Spec:** 002 (M1)
- **Process step:** 2.12a
- **Goals affected:** G1, G2
- **User stories:** 1–7

## What to build
Trash packs die in about 10–15 seconds of watching at the default speed; boss fights last 45–90 seconds with more phases. Between ordinary fights a one-second result card replaces the after-action report, which opens only when something notable happened (an agent downed or revived, a level-up, a rare drop, a boss kill). The balance harness reports real seconds per trash fight and per boss fight.

## Acceptance criteria
- [ ] The harness reports average real seconds per trash fight and per boss fight
- [ ] Average trash fight is 10–15 seconds of watching at the default speed
- [ ] Average boss fight is 45–90 seconds of watching
- [ ] An ordinary fight shows a short card and moves on without a click
- [ ] The full after-action report appears after a down, revive, level-up, rare drop or boss kill
- [ ] Level-up choices still pause the flow (decision 0006)

## Comments
