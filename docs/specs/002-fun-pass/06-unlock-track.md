Status: ready-for-agent
Blocked by: 05

# 06: The unlock track, challenge tiers and hall of fame

- **Spec:** 002 (M1)
- **Process step:** 2.12a
- **Goals affected:** G3
- **User stories:** 40–44

## What to build
The legacy becomes an unlock track: an ordered list of unlocks (classes, behaviours for the starting pool, rule slots, consumable slots, starting kits, node types) with legacy-point costs. Runs earn points for depth and Elites beaten, and a win earns a large bonus. HQ shows the next unlock and how far away it is. A win opens the next challenge tier (more starting Heat and twists), grants a win-only reward and records a hall-of-fame entry. Stat bonuses stay capped at +15% (decisions 0010, 0040).

## Acceptance criteria
- [ ] A run earns legacy points for operations reached and Elites beaten, and a win earns a large bonus
- [ ] Unlocks are bought in track order and persist across runs
- [ ] HQ shows the next unlock and the points still needed
- [ ] On average a run earns about one unlock (harness report)
- [ ] A win opens the next challenge tier, which starts with more Heat and an extra twist
- [ ] A win grants a win-only reward not yet owned and adds a hall-of-fame entry
- [ ] Stat bonuses never exceed +15% in total

## Comments
