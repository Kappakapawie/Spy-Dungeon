Status: done
Blocked by: 02

# 05: Twists, the Syndicate's head and winning

- **Spec:** 002 (M1)
- **Process step:** 2.12a
- **Goals affected:** G1, G2, G3
- **User stories:** 31–39

## What to build
A run is three operations. Each operation draws a visible twist (for example no resting, hunter elites that go for the healer, a boss that resists the agent's main damage, more interrupts) shown on its map and briefing, and twists stack. Bosses get more phases. Operation 3 ends with the Syndicate's head, a new final boss; defeating it wins the run. A victory screen shows what made the difference, as the death recap does for a death. A win ends the run too.

## Acceptance criteria
- [x] Each operation has one twist, shown on its map before the player enters
- [x] Twists stack, so operation 3 has three
- [x] A twist changes the fights it applies to (tested for each twist)
- [x] Operation 3's boss is the Syndicate's head, with phases and a mechanic rules can answer
- [x] Defeating the Syndicate's head wins and ends the run
- [x] The victory screen and death recap both show what made the difference

## Comments

**2026-12-04 (session 10), done.**

Research before the choices:
- Slay the Spire shows each act's boss on the map from the start, and players plan their route and deck backward from it ([wiki: Bosses](https://slaythespire.wiki.gg/wiki/Bosses), [StS2 map guide](https://sts2.untapped.gg/guides/how-to-make-the-best-map-choices-in-slay-the-spire-2)). Our twists are shown the same way, on the briefing and the map, so a death feels fair (story 32).
- Hades' Pact of Punishment: difficulty as named rule changes rather than bigger numbers alone (Hard Labor +20% enemy damage a rank, and 14 others) ([rpgsite](https://www.rpgsite.net/feature/10287-hades-pact-of-punishment-heat-modifiers-and-how-to-maximize-your-rewards), [Hades wiki: Heat](https://hades.fandom.com/wiki/Heat)). Our twists are drawn for you rather than picked, so each run asks for a different plan.
- How often runs end where: a small Slay the Spire tracker shows survival per act of 63% (Act 1), 59% (Act 2) and 77% (Act 3) ([ststracker](https://ststracker.app/)); Steam's "beat the game" achievement sits around 67% of players ([global stats](https://steamcommunity.com/stats/646570/achievements)), so most players win sometimes but most single runs lose.

Choices:
- **Twists (five):** Lockdown (no rest between fights), Healer hunters (Elite teams open on the healer), Silencers (trash carry a 12 s interrupt that shoots down casts), Ambush (enemies open on random non-tanks), and They have your dossier (bosses take 35% less from your agent; only drawn against damage dealers, since it would do nothing to a tank or healer). Each answers a plan: taunt rules, potions and Safehouses, interrupt-proof healing, "An enemy is attacking me" with a Smoke Pellet. Drawn from a seeded shuffle, one more per operation; Intel also reveals the next operation's twist.
- **The Syndicate's head:** the Admiral, after Wilhelm Canaris, who ran German military intelligence while working against his own side. Phase 1: a 3 s Kill Order cast (1100 before scaling) on the strongest damage dealer; any interrupt rule stops it. Below 66%: he calls two guards every 20 s. Below 33%: the Double Game, a purgeable +30% damage buff. Enrages at 3 minutes. Health 2.3x, as he meets Heat 2 like Ace of Spies.
- **Bosses per lair:** the Embassy now has the Traitor and the Phantom Network (its health 1.77 became 2.0 for Heat 1); the Mountain Base has Ace of Spies and the Admiral. Every boss is still met. The older bosses keep their phases as they were; only the Admiral is new, with three.
- **Winning:** beating the Admiral ends the run as WON (the team carries out anyone down). The victory screen lists what made the difference: the best rule against the boss, saves, key moments, the twists beaten, teammates lost. The death screen adds what each rule did in the last fight. Both go into the run history.

Measured (headless):
- Pace: trash 13.7 s; bosses Dancer 54 s, Traitor 86 s, Ace 74 s, Phantom 81 s, Admiral 81 s, all inside 45-90 s.
- 18 uncapped autopilot runs (Enforcer tank, Confessor healer, Infiltrator DPS, 6 seeds each): every run ends. 9 won (15-22 minutes), 9 died: 5 in operation 1, 3 in operation 2, 1 in operation 3. Average 13 minutes.
- So runs now end and fit goal G2, but a 50% win rate is far from "hard and rare at first", and deaths come early. Balance stays postponed (0036); ticket 07's guard rails and the backlog track it.
