Status: done
Blocked by: 05

# 06: The unlock track, challenge tiers and hall of fame

- **Spec:** 002 (M1)
- **Process step:** 2.12a
- **Goals affected:** G3
- **User stories:** 40–44

## What to build
The legacy becomes an unlock track: an ordered list of unlocks (classes, behaviours for the starting pool, rule slots, consumable slots, starting kits, node types) with legacy-point costs. Runs earn points for depth and Elites beaten, and a win earns a large bonus. HQ shows the next unlock and how far away it is. A win opens the next challenge tier (more starting Heat and twists), grants a win-only reward and records a hall-of-fame entry. Stat bonuses stay capped at +15% (decisions 0010, 0040).

## Acceptance criteria
- [x] A run earns legacy points for operations reached and Elites beaten, and a win earns a large bonus
- [x] Unlocks are bought in track order and persist across runs
- [x] HQ shows the next unlock and the points still needed
- [x] On average a run earns about one unlock (harness report)
- [x] A win opens the next challenge tier, which starts with more Heat and an extra twist
- [x] A win grants a win-only reward not yet owned and adds a hall-of-fame entry
- [x] Stat bonuses never exceed +15% in total

## Comments

**2026-12-04 (session 10), done.**

Research before the numbers:
- Slay the Spire unlocks by score: 5 a floor climbed, Elites 10/20/30 by act, bosses 50/100/150 by act, and unlock thresholds that rise (300, 750, 1000, 1500, 2000 and on), with the remainder carried over but at most one unlock a run ([wiki: Score](https://slaythespire.wiki.gg/wiki/Score), [how to unlock](https://slaythespire.info/en/how-to-unlock-characters-cards-and-relics-spoiler-warning/)). Our points copy that shape: 5 a node, 10 an Elite and 50 a boss, both times the operation, plus 100 for a win, so depth and risk both pay. We drop the one-a-run limit, since a good run should feel like a good run.
- Hades' Heat: each Heat level pays its bounty once, and harder settings are chosen by the player ([rpgsite: Pact of Punishment](https://www.rpgsite.net/feature/10287-hades-pact-of-punishment-heat-modifiers-and-how-to-maximize-your-rewards), [thegamer: Heat trivia](https://www.thegamer.com/hades-heat-pact-punishment-trivia/)). Our challenge tiers open one at a time with a win, the player picks one at recruit, each tier adds one Heat and one twist and pays 10% more points, and win-only rewards are granted once each.

Choices:
- **The track (24 entries):** a Field-grade starting kit, the five locked classes spread through it, the four earned conditions and tactics as standing orders every agent starts with, two rule slots, a consumable slot, the Medic's pouch (two Health Potions), an extra talent point, an extra skill, and five +3% stat steps (health twice, power twice, armor) that make exactly the +15% cap; `apply_to` clamps old saves too.
- **Costs:** 250, then 40 more each, up to 600; the whole track is about 12,700 points.
- **Win rewards (four):** the Admiral's Signet (an item from his loot), the Spymaster's satchel (+1 consumable slot), a war chest (80 starting credits), the black book (every earned condition known). The hall of fame keeps the codename, class, tier, time and what made the difference.
- **Node types** as unlocks are not in: there are no new node types to unlock yet. Logged in the backlog.

Measured (headless harness, Enforcer tank, Confessor healer and Infiltrator DPS, 2 seeds each): 533 points a run, which buys 1.24 unlocks a run at the first ten's average cost (429), so about 25 runs for the whole track. With 90-300 costs, sized for the spec's intended run mix (about 180 a run), today's runs bought 3.6 a run, because runs are too easy (ticket 05: 50% wins). The costs follow today's balance and should be revisited with it (0036).

