Status: ready-for-agent
Blocked by: 02

# 05: Twists, the Syndicate's head and winning

- **Spec:** 002 (M1)
- **Process step:** 2.12a
- **Goals affected:** G1, G2, G3
- **User stories:** 31–39

## What to build
A run is three operations. Each operation draws a visible twist (for example no resting, hunter elites that go for the healer, a boss that resists the agent's main damage, more interrupts) shown on its map and briefing, and twists stack. Bosses get more phases. Operation 3 ends with the Syndicate's head, a new final boss; defeating it wins the run. A victory screen shows what made the difference, as the death recap does for a death. A win ends the run too.

## Acceptance criteria
- [ ] Each operation has one twist, shown on its map before the player enters
- [ ] Twists stack, so operation 3 has three
- [ ] A twist changes the fights it applies to (tested for each twist)
- [ ] Operation 3's boss is the Syndicate's head, with phases and a mechanic rules can answer
- [ ] Defeating the Syndicate's head wins and ends the run
- [ ] The victory screen and death recap both show what made the difference

## Comments
