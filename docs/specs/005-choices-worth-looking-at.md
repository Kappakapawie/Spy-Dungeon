Status: ready-for-agent
Approval: approved by the creator, 2026-12-05
Blocked by: None

# 005: Choices worth looking at

- **Milestone:** M1. It comes before the run recorder, which moves to spec 006, because the M1 playtest needs screens the creator can read.
- **Goals affected:** G1 (say why a run went well or badly from what was on screen), G2 (15–30 minute runs, never over 45), G3 ("one more agent")
- **Background:** the creator's playtest and grill on 2026-12-05 (`docs/BACKLOG.md`, `docs/SESSION_LOG.md`); decisions 0016 (behaviour rules), 0017 (talents and six slotted skills), 0052 (gear tricks), 0054 (talents change skills), 0055 (cinematic beats), 0056 (one fight reading)

## Problem Statement

The creator played a run and found the screens between fights the most boring part of the game:

- Everything is a long plain list.
- They couldn't tell when they were choosing gear, a skill or a talent, or why that screen had come up.
- Gear has no sense of a team gearing up together. A piece that's useless to the player is a dead drop.
- There's no way to see whether a piece is better than what an agent already wears.
- Talents read as a list of options per level, not as a tree you can plan a path through.
- Slotting skills is a list of checkboxes.
- The behaviour editor is hard to read, with up, down and remove buttons on every row.
- During a fight they "don't really know what's going on": they can't see what their own agent is using, or which rule made it do that. Their own follow-ups (cashing in an opening, chaining a combo) pass by unseen.

The creator's own words: "everything is presented in the most boring way possible, long lists of things."

## Solution

Every choice screen announces itself and shows its options as things to look at, not lines to read.

- **Gear is looted the WoW way.** Drops come after fights, and everybody on the team who can use a piece rolls need or greed. The roll decides who gets it. Each drop shows who rolled what and why ("Bulwark: need, +12% armour"). Teammates visibly gear up, and no drop is wasted.
- **Mouse-over comparison.** Mousing over any item shows a tooltip with the stat changes in green and red against what that agent wears.
- **Talents as WoW-style trees.** All three trees are on screen at once as icons. Tiers unlock as points go in, and the capstone sits at the bottom to plan toward.
- **Skills on an action bar.** Slotting means dragging icons onto the bar. A full bar means a new skill replaces one.
- **The behaviour editor reads as sentences.** Each rule is a line like "When an ally drops below 40% → Flash Patch on them". Drag a rule to reorder it, and drop it on a bin to remove it.
- **The fight shows your agent:**
  - The same action bar sits on screen, with icons lighting up and cooling down.
  - Each skill shows the rule that fired it.
  - Your every follow-up gets a quick callout at full speed.
  - Cinematic beats are mostly about your agent.

## User Stories

### Knowing where you are

1. As a player, I want every choice screen to say what it is ("Level 4: pick a talent", "Mission cleared: loot", "The Fence: spend your credits"), so that I always know whether I'm choosing gear, a skill or a talent.
2. As a player, I want each screen to say why it came up now (a level-up, a cleared Mission, a boss, a Safehouse), so that the run's rhythm makes sense.
3. As a player, I want choices shown as icons and cards rather than lines of text, so that the screens are worth looking at.
4. As a player, I want details on mouse-over rather than written out in full, so that the screen stays readable and I can dig in when I want to.

### Loot

5. As a player, I want gear to drop after fights and the whole team to roll on it, so that the team gears up together like a WoW group.
6. As a player, I want each teammate who can use a piece to roll need or greed, and the highest need to win, so that gear goes where it helps.
7. As a player, I want to choose need, greed or pass on each drop myself, so that I take part in the roll.
8. As a player, I want to see every roll and its reason ("Bulwark: need, +12% armour"; "Medic: greed, no upgrade"), so that I understand who got what and why.
9. As a player, I want a piece nobody needs to still go to someone on greed, so that no drop is wasted.
10. As a player, I want a teammate's new gear to show on them (in their frame and their tooltip), so that I can see the team getting stronger.
11. As a player, I want the rolls seeded with the run, so that the same run gives the same rolls (and a replay can show them).
12. As a player, I want gear I buy at the Fence to be mine without a roll, so that credits still buy me what I want.

### Comparing gear

13. As a player, I want mousing over any item to show its stats against what the agent wears in that slot, so that I know at a glance whether it's better.
14. As a player, I want gains in green and losses in red, with the item's trick spelled out, so that the comparison reads in a second.
15. As a player, I want to compare an item against each teammate during a roll, so that I can see why they need or greed it.
16. As a player, I want the same tooltip everywhere items appear (loot, the Fence, the character sheet), so that I learn it once.

### Talents

17. As a player, I want my class's three talent trees on screen at once as icons, so that I see every path at a glance.
18. As a player, I want locked tiers greyed out with how many more points unlock them, so that I can plan several levels ahead.
19. As a player, I want the capstone at the bottom of each tree, so that I have something to aim for.
20. As a player, I want mousing over a talent to show what it changes about a skill, so that I can judge it without reading a list.
21. As a player, I want to spend a point by clicking the talent, so that taking a talent feels like filling in a tree.
22. As a player, I want points I've spent to stay lit, so that my build reads at a glance.

### Skills

23. As a player, I want my slotted skills shown as an action bar of icons, so that my loadout reads at a glance.
24. As a player, I want to drag a skill from my known skills onto the bar, and off it again, so that slotting is direct.
25. As a player, I want a new skill on a full bar to replace one I choose, so that picking a skill is a real decision.
26. As a player, I want a skill's tooltip to show what it does, its cooldown and the openings it sets or cashes in, so that I can see how it combines with my team.
27. As a player, I want signature skills to look different on the bar, so that I notice them.

### Behaviours

28. As a player, I want each rule to read as a sentence ("When an ally drops below 40% → Flash Patch on them"), so that I can read my plan at a glance.
29. As a player, I want to drag rules up and down to reorder them, so that changing priority is direct.
30. As a player, I want to drop a rule on a bin to remove it, so that there are no up, down and remove buttons cluttering every row.
31. As a player, I want the order to read as priority (the top rule wins), so that I know which rule comes first.
32. As a player, I want empty rule slots shown as places to drop a rule, so that I see how many I have left.

### Seeing your agent in the fight

33. As a player, I want my agent's action bar on screen during fights, so that I can see what my agent has and uses.
34. As a player, I want a skill's icon to flash when it's used and show its cooldown sweeping back, so that I can follow my agent's rhythm.
35. As a player, I want the rule that fired a skill shown with it, so that I can see my plan at work.
36. As a player, I want every follow-up of mine (cashing in an opening, chaining a combo) called out on screen every time, so that I notice when my plan pays off.
37. As a player, I want those callouts to play at full speed, so that runs don't get longer (G2).
38. As a player, I want cinematic beats to be mostly about my agent, so that the big moments are mine.
39. As a player, I want teammates' big moments still shown when they're special (a combo kill using my setup, a clutch save on me), so that the team's best moments still land.

### Pace and balance

40. As the creator, I want runs to stay 15–30 minutes, so that the new screens and callouts don't eat run time (G2).
41. As the creator, I want the harness to play the loot rolls the way a run does, so that the guard rails measure the real game.
42. As the creator, I want any balance change from rolls answered with counters, never nerfs, so that strong builds stay strong.

## Implementation Decisions

- **The fight doesn't change.** Loot happens between fights. The fight view only shows more of what the fight reading already knows: which ability was used, which rule fired, and the combo and opening moments.
- **A loot module.** Given a drop, the team and the player's choice (need, greed or pass), it returns every roll and the winner. AI teammates roll need when the piece is an upgrade for them and suits their class's stats, and greed otherwise. The highest need wins; failing that, the highest greed. Rolls are 1–100 and seeded from the run. It's pure, with no UI, and the harness and the loot screen use the same module.
- **Where gear comes from.** Gear moves out of the pick-one-of-three reward offer into drops after Missions, Elites and bosses, which the team rolls on. The reward offer keeps skills, behaviours, consumables and credits. Fence purchases stay the player's. The number of drops is tuned so the team gets about as much gear as today. The harness reports the player's share, and the guard rails decide whether that holds.
- **Teammates own their gear.** A teammate keeps what it wins and wears it from the next fight on. Today's teammate rewards already carry gear, so this extends that path.
- **One item comparison.** A single function compares an item against what an agent wears in that slot, returning per-stat differences and the trick. One tooltip control draws it everywhere items appear.
- **The talent tree view.** It reads the existing class talent trees (tiers, points per tier, capstones) and the existing rule for whether a talent can be taken. No talent data or rules change.
- **The skill bar.** One control shows slotted skills as icons, used both between fights (drag to slot) and in the fight (flash, cooldown sweep, the firing rule). Skill icons are placeholders, a symbol and colour per skill, until the creator draws them.
- **The behaviour editor.** Rules render as sentences built from their condition and tactic. Drag and drop reorders; a bin removes. The existing operations to add, move, remove and set a rule stay as they are underneath.
- **Callouts and beats.** A callout reads the fight reading's combo and opening-cashed moments where the player's agent is the source, and shows a short full-speed flash and word over the agent. The cinematic director favours the player: ordinary beats only for the player's moments, special beats for anyone's. Watching time stays inside the G2 rails.
- **Screen headers.** Every choice screen gets a header saying what it is and why it came up, in the comic style.

## Testing Decisions

A good test checks what a player would notice, through the module's interface: who wins a roll, what the comparison says, which talents can be clicked, what the bar shows after a skill is used. It doesn't check how a screen is laid out.

- **Loot module (unit):**
  - Need beats greed.
  - Nobody needs an item that isn't an upgrade for them.
  - A piece nobody needs goes to greed.
  - Pass is respected.
  - The same seed gives the same rolls.
  - Prior art: `tests/scenarios/test_rewards.gd`.
- **Item comparison (unit):**
  - The per-stat differences against an equipped item and an empty slot.
  - A trick is named.
- **Talent tree view (unit, through its interface):** locked tiers can't be clicked, clicking spends a point, and the capstone unlocks at the right depth. Prior art: `ClassKits.can_take_talent` tests.
- **Skill bar (unit):** dragging a skill onto a full bar replaces the chosen one, and a used skill shows its cooldown and the rule that fired it.
- **Behaviour editor (unit):** a drag moves a rule to the dropped position, and the bin removes it. The rule sentence for each condition and tactic reads correctly.
- **Callouts (scenario):** in a real fight, every combo moment with the player as source makes a callout, and none comes from a teammate's ordinary moment. Prior art: `tests/unit/test_fight_view.gd`.
- **Guard rails (scenario, unchanged thresholds):**
  - Run length.
  - Trash watching time (10–15 s).
  - The early-loss rail.
  - The harness also plays loot rolls.
- **The look:** captured frames checked by eye by Claude, then by the creator. The look isn't unit-tested.

## Out of Scope

- Darkest Dungeon-style lanes (in the backlog).
- Human teammates and real multiplayer rolls. Rolls are built the way the final game works, but teammates stay AI in M1.
- New talents, skills, gear stats or behaviours. This spec only changes how they're shown and chosen, plus where gear drops.
- The run recorder and replays (spec 006).
- Sound.
- Final icon art. Icons are placeholders until the creator draws them, as in decision 0059.

## Further Notes

- **Research:**
  - WoW's group loot (need, greed, pass; need beats greed) and its item comparison tooltips are the model for loot.
  - WoW's classic talent trees (tiers by points spent in the tree, a capstone at the bottom) are the model for talents.
  - The action bar with cooldown sweeps is WoW's too.
  - Darkest Dungeon's warning about party composition (needed classes over wanted) applies to loot as well: rolls must not starve the player. The harness watches the player's share.
- **Risks:**
  - Rolls give the player less gear than today. The harness measures it, and counters, never nerfs, answer it if the early-loss rail moves.
  - Callouts and beats could eat watching time. Callouts play at full speed, and teammates' ordinary beats give way.
  - It's a lot of UI. The tickets below split it so that each one lands something the creator can see.
- **Decision changes on approval:** new decisions record loot rolls and where gear comes from, and the player-centred fight readout (callouts, the director favouring the player). `docs/DESIGN.md` and `docs/MILESTONES.md` change in the same commit, and the run recorder becomes spec 006.
- **Suggested tickets, in order:**
  1. Screen headers and the item comparison tooltip.
  2. The skill bar, between fights and in the fight, with the firing rule shown.
  3. Callouts for the player's follow-ups, and beats favouring the player.
  4. Loot rolls: the loot module, drops after fights, the loot screen and the harness.
  5. Talent trees.
  6. The behaviour editor: sentences, drag and drop, the bin.

  Ticket 1 blocks 4, because loot needs the tooltip. Ticket 2 blocks 3, because callouts sit on the bar. Tickets 5 and 6 stand alone.
- **Test seams to agree with the creator:**
  - The loot module.
  - The item comparison.
  - The talent tree's "can I click this" rule (the existing one).
  - The skill bar's state.
  - The behaviour editor's move and remove.
  - The fight view's callouts read from the fight reading.
  - The harness for pace and balance.
