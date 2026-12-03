Status: ready-for-agent
Blocked by: None

# 02: The operation map and its nodes

- **Spec:** 002 (M1)
- **Process step:** 2.12a
- **Goals affected:** G2, G3
- **User stories:** 8–12, 14–18, 47

## What to build
Each operation becomes a seeded branching map of about four rows with two or three nodes per row, ending at the operation's boss. The player picks a node, plays it, and moves on. Node types: Mission (2–3 trash fights), Elite (one hunter-team fight), Safehouse (full heal, revives, rule editing), Fence (sell and buy gear for credits earned from fights) and Intel (reveal the boss and hidden nodes ahead). Lairs set each node's scene and enemies. The map screen shows node types, the route so far and the current position. Saving includes the map and the route.

## Acceptance criteria
- [ ] Every path through a generated map reaches the boss
- [ ] Each map has at least one Safehouse and one Elite, and no row offers two nodes of the same type
- [ ] The same seed gives the same map
- [ ] Choosing a node plays its fights; finishing it unlocks the connected nodes of the next row
- [ ] A Safehouse fully heals and revives the team and opens the rule editor
- [ ] A Fence sells and buys gear for credits; fights earn credits
- [ ] An Intel node reveals the boss and any hidden nodes
- [ ] An Elite is a single, harder fight
- [ ] Saving and loading mid-map continues on the same map and route
- [ ] The map screen shows node types, the route so far and where the team is

## Comments
