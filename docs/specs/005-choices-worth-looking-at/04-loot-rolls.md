Status: ready-for-agent
Blocked by: 01

# 04: Loot rolls: the team rolls need or greed

- **Spec:** 005 (M1)
- **Process step:** 2.12d
- **Goals affected:** G1, G2, G3
- **User stories:** 5–12, 15, 41–42
- **Decision:** 0063

## What to build
Gear drops after Missions, Elites and bosses, and the whole team rolls on it like a WoW group. The loot screen shows each drop as a card with the comparison tooltip (ticket 01) for every agent. The player picks need, greed or pass. AI teammates roll need when the piece is an upgrade for them and suits their class's stats, and greed otherwise. Rolls are 1–100, seeded from the run; the highest need wins, failing that the highest greed. Every roll shows with its reason ("Bulwark: need, +12% armour"). A teammate wears what it wins from the next fight on, and it shows in its frame and tooltip. Gear leaves the pick-one-of-three reward offer (which keeps skills, behaviours, consumables and credits); Fence purchases stay the player's. The harness plays the same rolls, with the player choosing like the autopilot, and reports the player's share of the gear.

## Acceptance criteria
- [ ] The loot module: need beats greed, nobody needs a non-upgrade, a piece nobody needs goes to greed, pass is respected, the same seed gives the same rolls (test)
- [ ] Teammates wear what they win in their next fight (test)
- [ ] Reward offers no longer contain gear; drops after Missions, Elites and bosses do (test)
- [ ] The harness reports the player's share of gear; guard rails pass with unchanged thresholds, and any early-loss shift is answered with counters, never nerfs
- [ ] Captured frames of the loot screen checked by eye

## Comments
