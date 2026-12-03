Status: ready-for-agent
Approval: pending (the creator approves before tickets are written)
Blocked by: None

# 002: The fun pass

- **Milestone:** M1 (changes what "done" means for M1; see Further Notes)
- **Goals affected:** G1 (satisfying to watch), G2 (15–30 minute runs, never over 45), G3 ("one more agent")
- **Background:** the session 10 grill (`docs/SESSION_LOG.md`), decisions 0006, 0010, 0013, 0035, 0036; the player-eye review from session 6

## Problem Statement

The game works but isn't fun yet. A run is a fixed chain: every operation is the same three lairs in the same order, with four trash fights before each boss. Trash fights take as long as they need, and between every fight there's a report to click through. The only choices are talents, skills, gear and rules, and none of them is a gamble. Nothing ever ends a run: a team that survives the first mission survives forever, because Heat grows more slowly than the team. When an agent does die, the legacy pick is a small bonus that barely changes the next run.

The creator only watches the fights, by choice (decision 0006). So all of the fun has to come from three things: preparing a plan (above all the agent's behaviours), watching that plan pay off or fail quickly, and choices between fights that are interesting. Every run has to end and force a fresh start, but a hard-won victory has to be possible, and worth far more than losing. Between runs, the player must always see the next thing they want to unlock.

## Solution

A run becomes three short **operations**, each a branching **operation map** like a roguelite path, ending at the **Syndicate's head**. Surviving that is the **win**.

1. **Recruit** as now, and see the **unlock track**: the next carrot and what it takes to earn it.
2. **Operation map.** Each operation is a map of about four rows, with two or three **nodes** to choose from per row and the operation's boss at the end. Node types:
   - **Mission:** two or three quick trash fights.
   - **Elite:** one dangerous fight against a hunter team, with a better reward.
   - **Safehouse:** heal up, revive the fallen and rework your rules.
   - **Fence:** trade gear and buy consumables.
   - **Intel:** reveal what's ahead: the boss, the next operation's twist, or hidden node types.
3. **Quick fights.** Trash dies in about 10–15 seconds of watching. Bosses take 45–90 seconds and have more phases. Between fights there's a one-second card, and the full after-action report only appears when something notable happened.
4. **Rewards are choices.** After a node you pick one of a few rewards: gear, a new **behaviour** (a rule condition or tactic), a **consumable**, or a skill. Your agent's behaviours grow into a build, like a deck.
5. **Behaviours are the plan.** Rules can use consumables ("drink a potion below 30% health"). After each fight you see which rules fired and what they did.
6. **Twists.** Each operation adds one visible **twist** on top of higher Heat, such as no resting, an elite that hunts the healer, or a boss that counters your build. You see it on the map before you enter, so you can prepare.
7. **The end.** Most runs die in operation 2 or 3. The rare run that defeats the Syndicate's head wins. Either way the run is over and you start fresh.
8. **Legacy.** Every run moves the unlock track forward and gives one meaningful unlock: a class, behaviours, a rule slot, a starting kit or a node type. Raw power stays capped (decision 0010). Winning opens the next challenge tier, gives an exclusive reward and writes a hall-of-fame entry.

## User Stories

### Pace (G1, G2)
1. As the creator, I want trash fights to be over in about 10–15 seconds of watching, so that watching never turns into waiting.
2. As the creator, I want boss fights to last longer, 45–90 seconds, with more phases and twists, so that the climax of an operation feels like one.
3. As the creator, I want a one-second card between ordinary fights instead of a full report, so that a mission flows.
4. As the creator, I want the full after-action report only when something notable happened (a down, a save, a level-up, a rare drop), so that reports mean something when they appear.
5. As the creator, I want to find out within a minute or two whether a change to my rules worked, so that plan-then-watch has a quick payoff.
6. As the creator, I want a typical run to take 15–30 minutes and never more than 45, so that it fits an evening.
7. As the creator, I want dying early to cost me little time, so that losing makes me want to try again rather than quit.

### The operation map (G3)
8. As the creator, I want each operation shown as a branching map, so that I can see my options and plan a route.
9. As the creator, I want two or three nodes to choose from on almost every row, so that I nearly always have a decision to make.
10. As the creator, I want each node to show its type and the kind of reward it offers, so that I can weigh risk against reward.
11. As the creator, I want Elite nodes that are dangerous but give better rewards, so that I can gamble on a fight I might not survive.
12. As the creator, I want Safehouse nodes that heal, revive the fallen and let me rework my rules, so that a safe route is a real alternative.
13. As the creator, I want Fence nodes where I can trade gear and buy consumables, so that I can shape my build on purpose.
14. As the creator, I want Intel nodes that reveal what's ahead, so that knowing more is itself a choice.
15. As the creator, I want the map to be different every run, so that no two runs go the same way.
16. As the creator, I want each operation's boss at the end of its map, so that every route leads to a climax.
17. As the creator, I want the lairs (Casino, Embassy Ball, Mountain Base) to set the scene of each node and its enemies, so that the spy world stays varied.
18. As the creator, I want to see my route so far and where I am, so that I can follow the story of my run.

### Rewards and building (G3)
19. As the creator, I want to choose between a few rewards after a node, so that I steer my build.
20. As the creator, I want rewards to include gear, behaviours, consumables and skills, so that what my agent needs decides what I pick.
21. As the creator, I want to see why a reward suits my agent (it fits a rule I already have, or a slot), so that choosing is quick.
22. As the creator, I want my behaviours to grow over a run like a deck of cards, so that by the end my agent plays in a way I built.
23. As the creator, I want each class to have rewards that make sense for it, so that a tank that always grabs aggro gets offered Taunt.
24. As the creator, I want the rewards on offer to differ from run to run, so that each run pushes me toward a different build.

### Behaviours as the plan (G1)
25. As the creator, I want to program my agent's behaviour with rules, so that I play through preparation even though I can't steer them in a fight.
26. As the creator, I want consumables such as potions that my rules can use ("drink a potion below 30% health"), so that I can save my agent from dying by planning ahead.
27. As the creator, I want new rule conditions and tactics to drop as rewards, so that my rules get richer during a run.
28. As the creator, I want a short note after each fight saying which of my rules fired and what they did ("Rule 2 saved Wren twice", "Rule 4 never fired"), so that I learn what to change.
29. As the creator, I want to rework my rules at a Safehouse and between missions, so that I can act on what I learned.
30. As the creator, I want my agent's rules to show as captions when they fire (as now), so that I can see my plan working on screen.

### Twists and bosses (G1)
31. As the creator, I want each operation to add a visible twist on top of higher Heat, so that a run gets harder in ways I can plan for, not only in bigger numbers.
32. As the creator, I want to see the operation's twist on its map before I enter, so that a death feels fair.
33. As the creator, I want boss fights with more phases and at least one mechanic my rules can answer, so that a boss tests my plan.
34. As the creator, I want the Syndicate's head as the final boss of operation 3, so that a run has a clear goal to beat.

### The end of a run (G3)
35. As the creator, I want most runs to end in death in operation 2 or 3, so that runs stay short and I'm pushed to try something new.
36. As the creator, I want to be able to win a run by defeating the Syndicate's head, so that there's something to work toward.
37. As the creator, I want winning to be hard and rare at first, so that it feels like an accomplishment.
38. As the creator, I want a win to end the run too, so that I always start fresh afterwards.
39. As the creator, I want a death recap and a victory screen that show what made the difference, so that I know what to change next time.

### Progress between runs (G3)
40. As the creator, I want every run to give one meaningful unlock, so that no run feels wasted.
41. As the creator, I want an unlock track that always shows my next carrot and what it takes, so that I want to start another run.
42. As the creator, I want unlocks to be new options (classes, behaviours, rule slots, starting kits, node types) rather than raw power, so that my next agent can do things the last one couldn't, and veterans and newcomers can still group together later (decision 0010).
43. As the creator, I want a win to give me more than a loss (the next challenge tier, an exclusive class, behaviour or item, a hall-of-fame entry), so that it's worth trying harder.
44. As the creator, I want challenge tiers that make the game harder after a win, so that there's always one more thing to beat.

### The team (later multiplayer)
45. As the creator, I want to make choices only for my own agent, so that decisions stay quick and focused.
46. As the creator, I want my AI teammates to pick their own rewards and behaviours sensibly, as decent players would, so that single-player feels like the group the multiplayer version will have.
47. As the creator, I want teammates to stay in the team across an operation and be replaced when they fall, as now, so that the team is stable while I plan.

## Implementation Decisions

### Pace
- Trash archetypes lose health and gain damage so a pack dies in about 10–15 seconds of watching at the default speed; the probe measures it. Boss health and phases are set for 45–90 seconds.
- Between fights the run shows a short result card; the full after-action report opens only for notable events (an agent downed or revived, a level-up, a rare drop, a boss kill). Level-up choices still pause the flow (decision 0006).
- Notable events come from the existing key-moment classification, so the report and the comic captions agree on what mattered.

### Run module: operation map
- A run is three operations. Each operation has a seeded map: four rows of two or three nodes, edges to one or two nodes in the next row, and a boss node at the end. Every path reaches the boss.
- Node types: Mission (2–3 trash fights), Elite (one hunter-team fight), Safehouse (no fight; full heal, revives, rules editing), Fence (no fight; buy and sell with credits earned from fights), Intel (no fight; reveal the boss, the next twist or hidden nodes).
- Each map has at least one Safehouse and at least one Elite, and no row offers two nodes of the same type.
- Run commands become: choose a node, play its fights, pick a reward, and continue to the next row; the boss node ends the operation. Operation 3's boss is the Syndicate's head; defeating it wins the run.
- Wounds and mana carry between the fights of a node (decision 0027); a node's end gives the usual partial rest, and a Safehouse gives a full one.
- Saving still happens after every step, now including the map and the route taken.

### Rewards
- After a fight node, the player picks one of three rewards. A reward is gear, a behaviour, a consumable, a skill or credits. Offers are seeded and weighted toward what suits the agent's class, role and current rules.
- Elites offer better rewards: rarer gear, rarer behaviours, or a choice of four.
- AI teammates take their own rewards with the autopilot's logic.

### Behaviours and consumables
- **Behaviours** extend the rule vocabulary: new conditions (for example "an ally is targeted by a caster", "boss below 30%", "I am the boss's target") and tactics (for example "use a consumable", "swap target to the healer", "step back"). Each run starts with the class's default rules plus whatever is unlocked; new ones arrive as rewards.
- **Consumables** (for example a health potion, a mana tonic, a smoke pellet that drops threat) are carried in a few slots, used through rules, and spent when used. The simulation treats a consumable as an ability with charges and no global cooldown.
- After each fight, a rule summary is built from the fight's rule events and the healing, damage or saves each rule caused.

### Twists
- Each operation draws one twist from a pool. Examples: no resting between fights; hunter elites that go for the healer; a boss that resists your agent's main damage type; enemies that interrupt more. Twists are data, applied when fights are set up, and shown on the operation map.
- Twists stack across operations, so operation 3 has three.

### Legacy and the unlock track
- The legacy pool changes from small bonuses to unlocks: classes, behaviours added to the starting pool, rule slots, consumable slots, starting kits and new node types. Stat bonuses stay capped at +15% total (decision 0010).
- The **unlock track** is an ordered list of unlocks with a cost in legacy points. Every run earns points for depth reached and Elites beaten, and a win earns a large bonus. HQ shows the next unlock and how far away it is. A run earns at least one unlock on average.
- A win also opens the next **challenge tier** (more Heat at the start, more twists), gives a win-only reward (an exclusive class, behaviour or item, chosen at random from those not yet owned) and records a hall-of-fame entry.

### Screens
- New: Operation map (route, node types, rewards, twist, current position), Reward pick, Safehouse, Fence, Intel reveal, Victory, Unlock track on HQ, Hall of fame.
- Changed: the between-fight card replaces the always-on after-action report; the Briefing shows the operation's twist; the debrief's rules section shows the rule summary.
- Every new screen uses the comic theme and art resources from ticket 11.

### What stays
- The simulation's core rules, the nine classes, talents, levels, gear, the three lairs and four bosses, permadeath and revives (decision 0004), and the comic art (decision 0035).

## Testing Decisions

- **What makes a good test:** it checks behaviour through the seams below, never internals. Expected values come from hand-worked examples or this spec.
- **Seam 1: Encounter simulation (existing).** Setup + seed → outcome + events. Covers consumables used by rules, new conditions and tactics, twists applied to a fight, and boss phases. Example: "an agent with a potion rule drinks it below 30% and survives a hit that would down it".
- **Seam 2: Run state machine (existing).** Commands → state. Covers map generation rules (every path reaches the boss, at least one Safehouse and one Elite, no duplicate types in a row), node effects (Safehouse heals and revives, Fence trades, Intel reveals), reward offers and picks, twists stacking, winning against the Syndicate's head, the unlock track and challenge tiers, and save/load round trips.
- **Balance harness (report, with guard rails).** Plays seeded runs with autopilot choices, including route and reward choices. It reports real seconds per trash fight and per boss fight, run length, operation reached and win rate. Guard rails that fail: average trash fight under 20 seconds of watching; no simulated run over 45 minutes; and at least one death before operation 3 in most seeds. These protect the pace and the "every run ends" promise, not the tuning, which stays postponed (decision 0036).
- **View:** not unit tested; Claude checks new screens in captured frames.
- **Prior art:** `tests/scenarios/test_run.gd`-style run tests, `test_all_classes.gd` for simulation scenarios, `test_first_playable.gd` for the probe, `test_art.gd` for view-adjacent checks.

## Out of Scope

- Balance and tuning beyond the guard rails (ticket 12, postponed by decision 0036).
- Making choices for AI teammates (backlog: maybe later, once single-player is fun).
- Decisions during fights; the player watches (decision 0006).
- The mole (M2) and multiplayer (M3). The design keeps room for both: every agent's choices are its own, as they will be for real players.
- New bosses beyond the Syndicate's head (M4 adds more).
- Bundled sprites, portraits and fonts (decision 0035).

## Further Notes

- **Decision changes on approval:** 0013 is revised (runs usually end in death, but a hard-won win is possible, and a win ends the run too); 0031's fixed mission chain is replaced by the operation map; 0010 stands (progress is in options, power stays capped); a new decision records "you shape only your own agent in single-player". `docs/DESIGN.md`, `docs/GOALS.md` (G2 gains "never over 45 minutes") and M1's "done when" in `docs/MILESTONES.md` change in the same commit.
- **Suggested tickets, in order:** (1) pace: quick trash, longer bosses, the between-fight card; (2) the operation map and node types; (3) rewards as choices; (4) behaviours and consumables, plus the rule summary; (5) twists and the Syndicate's head, with winning; (6) the unlock track, challenge tiers and hall of fame; (7) harness guard rails. Tickets 1 and 2 can be played on their own.
- This is several sessions of work. Each ticket ends with something playable.

## Comments
