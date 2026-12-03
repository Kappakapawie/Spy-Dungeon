Status: in-progress
Approval: pending (creator)
Blocked by: None

# 001: M1 playable single-player beta

- **Milestone:** M1
- **Goals affected:** G1 (satisfying to watch), G2 (15–30 minute runs), G3 ("one more agent")
- **Background:** `docs/RESEARCH.md`, `docs/DESIGN.md`, decisions 0003–0015

## Problem Statement

The creator wants to unwind after a long day by building a spy agent and watching that build do good work. No game exists yet. The vision needs to become a playable Windows build: recruit an agent, watch it fight through a mission chain with a team, make build choices at calm moments, die for good, and come back stronger with the next agent.

## Solution

A Godot 4 game with one complete loop:

1. **HQ.** Choose one of the unlocked classes. The agent gets a generated codename.
2. **Briefing.** See the five-agent team: your agent plus four AI agents that fill the remaining tank, healer and DPS slots. See the operation and its **Heat** (difficulty).
3. **Mission.** A top-down, MOBA-style view of a lair. The team fights trash packs and then a boss, resting between fights. You watch, with pause, 1×, 2× and 4× speed. Your agent acts on its class kit, talents, skills, gear and **behaviour rules**.
4. **Level-up** (between fights). Pick a talent point, and at some levels pick one of two new skills.
5. **Debrief** (between missions). An after-action report explains what happened. Take loot, change gear, behaviour rules and which skills are slotted.
6. **Operation.** Three missions with four bosses in total (the third mission ends with two). Clearing an operation raises Heat by one and starts the next operation, so the chain keeps escalating.
7. **Death.** Your agent is downed at 0 health. A teammate with a revive can bring it back before the mission ends. If the team wipes, or the mission ends with your agent down, the agent is dead for good. A death recap shows why.
8. **Legacy.** Pick one of three permanent upgrades, then recruit the next agent.

## User Stories

### Recruiting and the team
1. As the creator, I want to choose my agent's class at HQ, so that every run starts with a decision I care about.
2. As the creator, I want only the Enforcer, Confessor and Infiltrator available at first, so that I learn tank, healer and DPS with the simplest classes.
3. As the creator, I want the other six classes to unlock through legacy upgrades, so that each run can give me something new to try.
4. As the creator, I want my agent to get a codename and a comic-style portrait, so that it feels like a character worth caring about.
5. As the creator, when I pick a hybrid class, I want to choose its role (tank, healer or DPS), so that I can build the way I enjoy.
6. As the creator, I want to change a hybrid's role between missions, so that I can adapt to the team.
7. As the creator, I want the four AI teammates to fill exactly the roles still open (1 tank, 1 healer, 3 DPS), so that every team is valid.
8. As the creator, I want AI teammates to be any of the nine classes, so that I meet classes before I unlock them.
9. As the creator, I want to see each teammate's codename, class, role and level at the briefing, so that I know what the team can and can't counter.
10. As the creator, I want dead AI teammates replaced with fresh recruits at the next mission, so that only my own agent's death ends the run.

### Watching a mission
11. As the creator, I want to see the mission from a top-down view of the whole room, so that I can follow the fight like a MOBA spectator.
12. As the creator, I want to pause and switch between 1×, 2× and 4× speed at any time, so that I can relax or slow down the important moment.
13. As the creator, I want the team to pull packs one at a time and rest between them, so that a mission has the familiar dungeon rhythm.
14. As the creator, I want team frames showing health, resource, active effects and threat, so that I can see who is in trouble and why.
15. As the creator, I want a boss frame with health, phase and its next big ability, so that I can feel what's coming.
16. As the creator, I want my own agent highlighted, so that I can always find it.
17. As the creator, I want a short caption when one of my behaviour rules fires ("Rule 2: Shield the tank"), so that I see my build at work.
18. As the creator, I want big hits, crits, saves and deaths to get comic-book emphasis (captions, a brief held frame), so that the moments that matter stand out.
19. As the creator, I want a scrolling fight log I can open, so that I can check exactly what happened.
20. As the creator, I want danger areas drawn in the accent colour only, so that I can always read them.

### Combat rules
21. As the creator, I want tanks to hold enemies with threat and taunts, so that the trinity works the way it did in vanilla.
22. As the creator, I want a DPS that out-threats the tank to pull aggro and get hurt, so that threat matters.
23. As the creator, I want healers limited by mana that has to last a long fight, so that healing is tense.
24. As the creator, I want each class to use its own resource (adrenaline, focus and setups, mana, mana paid with health), so that classes feel different.
25. As the creator, I want interrupts, dispels, crowd control, taunts and enrage removal to exist and matter, so that counters are real.
26. As the creator, I want hybrids to be slightly weaker in each role than pure classes, so that choosing who heals means something.
27. As the creator, I want agents to move, keep range and step out of danger areas based on their role and rules, so that positioning is visible.
28. As the creator, I want a downed agent to stay on the floor until revived, so that a death is visible and a revive is a moment.
29. As the creator, I want the Chameleon to revive during combat, the Blackmailer to pre-revive with Insurance Policy, the Quartermaster to revive itself, and healers to revive allies while resting, so that the revive rule in decision 0004 plays out.

### Build choices
30. As the creator, I want one talent point per level from level 2, spent in one of my class's three trees, so that I shape a specialist or a flexible build.
31. As the creator, I want talent tiers that unlock as I put points into a tree, with a capstone at the deepest tier, so that going deep has a reward.
32. As the creator, I want to choose one of two new skills at levels 2, 4, 6, 8 and 10, so that every level-up is a decision.
33. As the creator, I want at most six skills slotted at once, so that new skills compete with old ones and I fit them into my kit.
34. As the creator, I want my agent to follow an ordered list of behaviour rules (condition → action) that I can edit between missions, so that I control how it fights without steering it.
35. As the creator, I want good default rules for every class and role, so that I can play without touching them.
36. As the creator, I want to see each talent's, skill's and item's effect in plain words before I pick it, so that choices are informed.
37. As the creator, I want level-ups only offered between fights, never during combat, so that combat stays the thing I watch (decision 0006).

### Gear and loot
38. As the creator, I want world drops from trash packs and a unique loot table for each boss, so that loot is always possible and bosses are worth chasing.
39. As the creator, I want items in eight slots (weapon, off-hand, head, chest, hands, legs, feet, gadget) in four rarities, so that gear has the familiar shape.
40. As the creator, I want to see loot at the debrief, compare it with what I wear and equip it, so that gear is a calm decision.
41. As the creator, I want boss items with unique effects tied to that boss, so that a specific drop can change a build.
42. As the creator, I want loot to get better as Heat rises, so that going deeper pays off.

### Bosses
43. As the creator, I want four bosses, each with its own skills, one main mechanic and its own loot table, so that every boss is a test.
44. As the creator, I want each boss to reward some counters and punish their absence, so that team composition matters (decision 0009).
45. As the creator, I want The Dancer to charm a DPS for 8 seconds, and dispels or crowd control to end it.
46. As the creator, I want The Gentleman Traitor's four Old Boys to buff each other, so that crowd control and area damage matter.
47. As the creator, I want Ace of Spies to change disguise each phase and leave incendiary ground, so that range and mobility matter.
48. As the creator, I want The Phantom Network to summon decoys and to enrage after a timer, so that target switching and damage matter.

### Understanding what happened (G1)
49. As the creator, I want an after-action report after every mission with damage, healing, threat lost, deaths and saves per agent, so that I can say why it went well or badly.
50. As the creator, I want the report to call out up to three key moments in plain words ("Your Shield Wall absorbed the Ace's Firestorm"), so that I don't have to dig.
51. As the creator, I want a death recap showing the last ten seconds of damage and what could have prevented it, so that every death teaches something.

### Death, legacy and progression
52. As the creator, I want my agent to die permanently when the team wipes or when a mission ends with it down, so that death is real (decision 0004).
53. As the creator, I want no retirement, so that every story ends in death (decision 0013).
54. As the creator, I want Heat to rise with each cleared operation, with tougher enemies and better loot, so that the chain escalates.
55. As the creator, I want to pick one of three legacy upgrades after each run, with better offers the deeper the run went, so that going far is rewarded.
56. As the creator, I want legacy upgrades to be mostly variety (class unlocks, starting kits, an extra talent point, a free skill, an extra behaviour rule slot) plus capped stat bonuses, so that I grow without trivialising the game (decision 0010).
57. As the creator, I want a run history at HQ (agent, class, Heat reached, how they died), so that past agents are remembered.
58. As the creator, I want a codex with every class, boss and the real spy behind it, so that the history inspires without literal depictions (decision 0012).
59. As the creator, I want progress saved automatically, so that I can quit at any time and continue.
60. As the creator, I want a run to last 15–30 minutes in real time, so that it fits an evening (G2).

### Look
61. As the creator, I want a comic-book look with ink outlines, halftone shading and caption text, so that it has Spider-Verse energy without its humour.
62. As the creator, I want each map to follow 60/30/10 for colour and value, so that it is easy to read and looks designed.
63. As the creator, I want lairs in the spirit of Evil Genius (casino, embassy ball, mountain base), so that the spy world feels stylised.
64. As the creator, I want to edit sprites, palettes and effects in the Godot editor without touching game rules, so that I can upgrade the graphics myself (decision 0014).

## Implementation Decisions

### Platform
- Godot 4.7.x stable, typed GDScript only. Windows is the target platform. The project runs from the Godot editor on the creator's PC; a Windows `.exe` export follows once export templates are installed there.
- No third-party plugins except GUT (tests), vendored into the repo.

### Architecture: three layers
1. **Simulation (rules).** Plain GDScript classes with no scene nodes, a fixed tick of 0.1 seconds and a seeded random generator. Given the same setup and seed, it always produces the same result (decision 0015).
2. **Run (progression).** A state machine holding everything about the current run and the persistent legacy. It's driven by commands such as recruit, start mission, choose talent and take loot. It calls the simulation to resolve fights.
3. **View (Godot scenes).** Draws the simulation's state and events, interpolating between ticks, and sends the player's choices to the run. It contains no game rules.

### Simulation module (the deep module)
- **Interface:** create an encounter from a setup (agents with stats, kit, rules and position; enemies; map geometry; seed), advance it a tick at a time or run it to the end, and read its state, its ordered event log (damage, heal, threat change, ability used, rule fired, effect applied or removed, downed, revived, phase change) and its outcome (victory or wipe, plus who is downed).
- **Mission runner:** chains encounters (pull → fight → rest → … → boss) and applies rest and out-of-combat revives.
- **Combat rules:**
  - A 1.5-second global cooldown, plus individual cooldowns.
  - Hit, crit, and armour mitigation for physical damage. Dodge, parry and block only for tanks.
  - **Threat:** damage = 1 threat per point; healing = 0.5 threat, split across engaged enemies; tanks' abilities multiply threat; taunt sets the taunter to the top of the threat table. Enemies target the highest threat, and a new target needs 110% of the current target's threat (130% at range).
  - **Resources:** adrenaline builds from damage dealt and taken and decays out of combat. Focus regenerates 10 per second, and setups (combo points, max 5) stay on the target. Mana regenerates fully only after 5 seconds without spending; Wits raises regeneration.
  - Simple movement on a navigation grid: melee closes in, ranged keeps 20 metres, everyone leaves danger areas when a rule or role default says so.
- **Behaviour rules:** each agent has an ordered list of rules (default 4 slots, up to 6 with legacy upgrades). Each tick the first rule whose condition holds and whose action is ready fires; otherwise the class's default rotation runs. Conditions use a fixed vocabulary: health or resource thresholds for self, ally, tank or target; an effect present or missing; enemy casting; enemy count; boss phase; an ally downed. Every rule that fires emits an event.

### Content data
- Classes, talents, skills, items, enemies, bosses, maps, legacy upgrades and gambit vocabulary are data files (Godot Resources), editable in the editor's inspector, separate from code.
- **Classes:** nine, as in `docs/RESEARCH.md` section 4. Each has a class kit (3 core skills), a pool of 10 learnable skills, and three talent trees of 10 talents in 5 tiers. Tier N needs 2×(N−1) points in that tree; tier 5 is the capstone.
- **Hybrid tax:** a hybrid in a role does about 10% less healing, damage or mitigation than the pure class for that role.
- **Levels:** 1–10. Experience comes from kills, tuned so level 10 arrives late in the first operation.
- **Stats:** Might, Precision, Intellect, Stamina, Armor, Wits.
- **Gear:** 8 slots; rarities Standard, Field, Classified, Top Secret. Item level scales with Heat.
- **Enemies:** the Syndicate's goons in three archetypes per lair (bruiser, gunman, specialist with a dispellable or interruptable ability).
- **Operation:** three lairs (Casino, Embassy Ball, Mountain Base), each a mission of 4 trash pulls and a boss; the Mountain Base adds the final boss. Each Heat step adds +15% enemy health and damage and +1 item level band.
- **Bosses:** as in `docs/RESEARCH.md` section 5, each with 2–3 abilities, one main mechanic, phases where relevant, and a 6-item loot table (2 drops per kill).

### Run module
- **States:** HQ → Recruit → Briefing → Mission (fights; level-up offered between fights) → Debrief → next Mission or next Operation → Death → Legacy pick → HQ.
- **Team:** generated to fill the open roles, at the player's level, with gear scaled to Heat and the class's default rules.
- **Death:** per decision 0004 and user stories 28, 29 and 52.
- **Legacy:** 3 random offers from the pool after each run, weighted toward better upgrades the higher the Heat reached. Stat bonuses cap at +15% total.
- **Save:** JSON under the user folder. Saved on every state change; saved runs can be continued.

### Screens
HQ, Recruit, Briefing, Mission view (with HUD), Level-up panel, Debrief (report, loot, gear, behaviour rules, skill slots), Death recap, Legacy pick, Codex, Run history. Plus a settings panel for speed defaults and volume.

### Look
- A palette resource per map with dominant, secondary and accent slots; the accent is reserved for agents, danger and loot (60/30/10).
- A shared canvas shader for ink outline, halftone and hit misregistration.
- Caption-style floating text and a short held frame on key events.
- Art comes in two passes: clear placeholder shapes first (slices 2.1–2.11), then the full art pass (2.12).

## Testing Decisions

- **What makes a good test:** it checks behaviour through the agreed seams below, never internals. Expected values come from hand-worked examples or this spec, never recomputed the way the code does.
- **Seam 1: Encounter simulation.** Setup + seed → outcome + event log. Catches combat rule bugs (threat, mana, revives, boss mechanics, counters). Doesn't catch visual or feel problems. Scenario tests in `tests/scenarios/` describe a setup and the events or outcome expected, such as "a Confessor dispels the charm within 3 seconds" or "with no interrupt, the specialist's heal completes".
- **Seam 2: Run state machine.** Commands → state. Catches progression bugs: levelling, talent rules, skill slots, loot, death and revive rules, Heat escalation, legacy offers, and saving and loading round trips.
- **Balance harness (a report, not pass/fail).** Plays hundreds of seeded runs with automatic choices and reports run length, how deep runs reach, and win rates by class and boss. It has guard rails that do fail: a starter team clears the first mission at Heat 0 in at least 90% of seeds, and no class falls below 70% of the median survival.
- **View:** not unit tested. Claude checks it visually through screenshots and by watching a build; the creator checks feel at steps 2.4 and 3.2 in `docs/PROCESS.md`.
- **Tooling:** GUT 9.x, run headless with a Linux Godot binary in Claude's workspace.
- **Prior art:** none yet; this spec sets the pattern.

## Out of Scope

- The mole (M2), multiplayer, invites and chat (M3), more operations and bosses (M4).
- Offline or idle progress while the game is closed (decision 0005).
- Controlling AI teammates' choices (the player only chooses for their own agent).
- Mac, Linux and web builds; controller support; localisation.
- Final audio. Placeholder sound effects only.

## Further Notes

- **Needed from the creator before building** (one-time setup):
  1. Install Godot 4.7 for Windows, to play builds and edit graphics.
  2. Put the Godot 4.7 Linux download in the project folder so Claude can run tests headless (the workspace can't download it).
- After approval, design choices from this spec go into `docs/DESIGN.md` and `docs/DECISIONS.md`, and the spec is split into tickets under `docs/specs/001-m1-beta/`.
- Numbers in this spec (Heat scaling, the hybrid tax, threat thresholds) are starting points; slice 2.13 tunes them against G2.

## Comments
