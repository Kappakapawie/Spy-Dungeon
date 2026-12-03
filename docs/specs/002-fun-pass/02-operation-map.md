Status: done
Blocked by: None

# 02: The operation map and its nodes

- **Spec:** 002 (M1)
- **Process step:** 2.12a
- **Goals affected:** G2, G3
- **User stories:** 8–12, 14–18, 47

## What to build
Each operation becomes a seeded branching map of about four rows with two or three nodes per row, ending at the operation's boss. The player picks a node, plays it, and moves on. Node types: Mission (2–3 trash fights), Elite (one hunter-team fight), Safehouse (full heal, revives, rule editing), Fence (sell and buy gear for credits earned from fights) and Intel (reveal the boss and hidden nodes ahead). Lairs set each node's scene and enemies. The map screen shows node types, the route so far and the current position. Saving includes the map and the route.

## Acceptance criteria
- [x] Every path through a generated map reaches the boss
- [x] Each map has at least one Safehouse and one Elite, and no row offers two nodes of the same type
- [x] The same seed gives the same map
- [x] Choosing a node plays its fights; finishing it unlocks the connected nodes of the next row
- [x] A Safehouse fully heals and revives the team and opens the rule editor
- [x] A Fence sells and buys gear for credits; fights earn credits
- [x] An Intel node reveals the boss and any hidden nodes
- [x] An Elite is a single, harder fight
- [x] Saving and loading mid-map continues on the same map and route
- [x] The map screen shows node types, the route so far and where the team is

## Comments

**2026-12-03 (session 10), done.**

Research before the rules:
- Slay the Spire's map: no Elites or rest sites in the first floors, a rest before the boss, Elites, shops and rests never joined in a row, paths that never cross, at least two choices on the first floor ([map generation guide](https://kosgames.com/slay-the-spire-map-generation-guide-26769/), [wiki](https://slaythespire.wiki.gg/wiki/Mechanics)).
- Slay the Spire's economy: ordinary fights 10-20 gold, elites about 30-40, shop cards about 45-80 common to 150 rare ([gold guide](https://allthings.how/slay-the-spire-2-gold-economy-every-way-to-stack-your-wallet/), [wiki: Gold](https://slaythespire.wiki.gg/wiki/Gold), [shop guide](https://bossdown.com/guides/slay-the-spire-2-shop-guide/)).

Theorycraft:
- Map: four rows is short, so every join takes the most edges that don't cross (a+b-1, single steps only), and every row has a fork. Fewer branches made two parallel lanes with no choice after the first pick (seen in a captured frame).
- Elite: four enemies at 1.2x health and 1.15x damage, about 1.6x a pack's health and 1.5x its damage in one fight, against 2-3 fights with partial rests for a Mission. 1.5x experience, 35 credits and a guaranteed field-or-better drop pay for the risk.
- Credits: 15 a trash fight, 35 an elite, 100 a boss; a typical route earns about 110 before its boss, so a first Fence buys one standard or field item. Fence prices 40/70/130 (about 3, 5 and 9 fights), selling at a quarter.
- Downed agents carry over the whole operation and are lost when the boss falls; a Safehouse revives them. Otherwise a Safehouse would do nothing the rest after each fight doesn't.
- Heat rises every operation now (it used to rise every three lairs), so boss health was divided by the Heat each boss meets (Traitor 2.7 to 2.35, Ace 3.5 to 2.7, Phantom 2.3 to 1.77). Bosses: Dancer 54 s, Traitor 52 s, Ace 70 s, Phantom 73 s (1 of 4 won). Trash averages 14.6 s, near the top of 10-15, because later operations add Heat; ticket 07's guard rails should watch it.
- Probe (40-fight cap): about 7 fights an operation, 5.8 operations in 40 fights, 37 minutes. Three operations come to about 19 minutes, inside G2, once ticket 05 ends the run after operation 3. Until then Heat keeps climbing and 2-4 of 6 runs die within 40 fights.

Notes:
- Intel is thin until ticket 05 adds twists to reveal. The Fence buys only from the bag, not worn gear.
- Saves from before the map (version 1) restart at the current operation's briefing.
