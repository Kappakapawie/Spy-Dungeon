Status: done
Blocked by: 08

# 09: Legacy and codex

- **Spec:** 001 (M1)
- **Process step:** 2.10
- **Goals affected:** G3
- **User stories:** 2, 3, 55–58

## What to build
Legacy upgrade pool and pick screen, class unlocks, run history and the codex.

## Acceptance criteria
- [x] After every death three offers appear, weighted by Heat reached
- [x] Picked upgrades persist across runs; stat bonuses cap at +15%
- [x] Unlocked classes become recruitable
- [x] Run history and codex entries are shown at HQ

## Comments
- 2026-12-03 (session 10): all criteria pass on the creator's PC (124 tests). Covered by `tests/scenarios/test_legacy.gd` and `tests/unit/test_run_screen.gd` (offers on the death screen, unlocked classes on the recruit screen, the history page).
