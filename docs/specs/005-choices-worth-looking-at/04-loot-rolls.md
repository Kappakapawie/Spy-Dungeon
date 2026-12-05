Status: done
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
- [x] The loot module: need beats greed, nobody needs a non-upgrade, a piece nobody needs goes to greed, pass is respected, the same seed gives the same rolls (test)
- [x] Teammates wear what they win in their next fight (test)
- [x] Reward offers no longer contain gear; drops after Missions, Elites and bosses do (test)
- [x] The harness reports the player's share of gear; guard rails pass with unchanged thresholds, and any early-loss shift is answered with counters, never nerfs
- [x] Captured frames of the loot screen checked by eye

## Comments

**Built (2026-12-05).**
- `Loot` (`src/run/loot.gd`) is pure:
  - `choice_for` makes an AI agent need an upgrade whose main stat its class wants, and greed anything else.
  - `roll` gives each roll 1-100, seeded by the run and the item; need beats greed, the highest roll wins, and a pass rolls 0.
  - Every roll gives a reason, like "need: +33 Stamina, empty slot".
- `RunState` piles a node's fight drops into `drops`. A cleared Mission adds 4, an Elite 5, and the boss's table goes on the pile too.
- `roll_drop` gives the winner the item. The player puts on an upgrade at once; a teammate wears it from its next fight. `roll_log` keeps every roll.
- Reward offers have no gear: a skill, a behaviour and a supply, and Elites add the other supply.
- `LootPanel` shows each drop as an item card with Need, Greed and Pass buttons, plus what each teammate will roll and why. After rolling it shows every roll, the winner on top.
- The run screen shows the loot screen before the reward choice, and before the boss debrief.
- The harness rolls like the autopilot, adds 15 s of screen time per loot screen, and reports the player's share.
- Fixed in passing: learning both skills of a level-up offer some other way left an empty offer that crashed the skill pick.

**Guard rails** (same 18 runs):

| | Before | After |
|-|--------|-------|
| Average run | 12.2 min | 12.5 min |
| Longest run | 21.6 min | 24.8 min |
| Trash watching | 13.4 s | 13.1 s |
| Lose an agent early | 11 of 18 | 13 of 18 |
| Won | 7 | 5 |

The rails pass with unchanged thresholds. Random drops alone gave 2 wins and 14 early losses, so the counter in decision 0065 (each drop cut for someone on the team) brought it back. The player wins 19% of the gear rolled, about 30 pieces a run.

10 new tests (`tests/unit/test_loot.gd`), rewards and behaviour tests updated; 410 pass. Claude checked the loot screen's frames before and after rolling by eye.
