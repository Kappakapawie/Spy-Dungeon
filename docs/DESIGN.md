# Design

The vision is in `README.md`. This file holds the settled design; the reasons are in `docs/DECISIONS.md`.

## Core loop
Recruit an agent → join a five-agent team (1 tank, 1 healer, 3 DPS; teammates are AI in M1) → pick a route across each operation map and play its fights live, watched from a top-down view with a speed control → pick talents and skills on level-up, and gear and behaviour at Safehouses, the Fence and after each boss → operations get harder until the agent dies or wins → legacy points buy the next unlocks on the track → recruit the next agent.

## Rules settled so far
- **Resting:** between fights the team only partly recovers (40% health, 50% mana), so wounds carry through a whole operation until a Safehouse or the boss (0027, 0041).
- **Death:** a downed agent can be revived by a teammate with a revive skill. It dies for good if the team wipes or the operation ends (its boss falls) with it down (0004, revised by 0041). Most runs end in death; a hard-won win against the Syndicate's head is possible and also ends the run (0013, revised by 0037).
- **Choices:** only at calm moments, never during combat (0006).
- **Classes:** nine, modelled on vanilla-era roles, talent trees and counters, with original spy names. Three are available at the start (one tank, one healer, one DPS); the other six are unlocked (0011).
- **Counters:** bosses punish some classes and reward others; the mole fight is class against class (0009).
- **Legacy upgrades:** an unlock track of 24 entries, bought in order with legacy points (5 a node, 10 an Elite and 50 a boss, times the operation, 100 for a win); HQ always shows the next unlock and the points to go. Unlocks are options (classes, behaviours, slots, starting kits, talents, skills) plus stat bonuses capped at +15% (0010, 0040, 0045).
- **Winning:** a win opens the next challenge tier (one more Heat and twist each, chosen at recruit), grants one of four win-only rewards not yet owned and adds a hall-of-fame entry (0037, 0045).
- **Run shape:** three operations, each a branching map of Mission, Elite, Safehouse, Fence and Intel nodes ending at a boss, each adding a visible twist; rewards are choices; behaviours and consumables are the build; quick trash fights, longer boss fights (0038, spec 002).
- **The player's agent:** in single-player you choose only for your own agent; AI teammates choose for themselves (0039).
- **Pieces that combine:** every skill, gear piece and behaviour either does something you can see or changes a decision. Openings (Doused, Blinded, Off balance, Marked, Asleep) set by one agent are cashed in by any agent's exploit; each agent's own effects stack with teammates'; each class has one or two signature skills that hit three to four times its usual hit on a 60-90 s cooldown, offered on every level-up offer from level 6 and as rare rewards (0050); timed skills that fire on their own every 10-12 s off the global cooldown (Inner Rage, Leaky Canister, Litany), an Opening move habit that fires them at the start of a fight, and rule conditions for the start of a fight, a fresh opening and your own exploit, each reacting once (0051); talents carry tricks rather than flat stats; Classified and Top Secret gear always rolls one trick that fits its slot and the class (a timing change, a first-hit opening, a skill change or a trigger), and every boss item carries a fixed trick instead of a small percentage (0052); short cinematic beats with a cooldown mark combo kills, signature hits, clutch saves and boss kills, crediting the setup agent too. Strong builds are checked by counters, never nerfs (0009, 0047; spec 003).
- **Rules and unruled skills:** rules are checked top to bottom; skills without a rule are used whenever ready, and those with a cooldown go before an "always" rule on a skill with no cooldown (a filler), so everything an agent learns gets used. An exploit without a rule waits for its opening when a teammate can leave it (0049).
- **Fun before balance:** numbers change only when they get in the way of fun until the game is finished (0036).
- **Characters:** codenames that wink at real spies, with a "based on" codex entry (0012).
- **The mole:** occasional and high-stakes (0007); built in M2.

## Technology
- Godot 4, GDScript, Windows build first; web export possible later (0014).
- Combat is a deterministic, seeded simulation kept apart from the visuals, so it can be tested headless and replayed exactly (0015).

## M1 content (from spec 001)
- **Classes:** Enforcer, Confessor and Infiltrator at the start; Diplomat, Tracker, Quartermaster, Chemist, Blackmailer and Chameleon unlockable (`docs/RESEARCH.md` section 4).
- **Build:** one talent point per level from 2 into three trees of ten talents with a capstone; a new skill choice at even levels, six skills slotted (0017); behaviour rules (0016); eight gear slots in four rarities.
- **Operation:** Casino, Embassy Ball and Mountain Base, one lair per operation, each a seeded map of four rows ending at its boss (0041); Missions are 2-3 trash fights, Elites one hunter-team fight with better loot, fights pay credits for the Fence; after each Mission or Elite the player picks one of three rewards (gear; a skill or behaviour; a consumable or credits; four after an Elite), each with a reason, and teammates take their own (0042); five bosses (The Dancer; The Gentleman Traitor and The Phantom Network at the Embassy; Ace of Spies and the Admiral, head of the Syndicate, at the Mountain Base), each testing the team differently, including a healing debuff (Poisoned Toast) that pressures tank and healer; Heat rises after each operation, adding 15% enemy health and 80% enemy damage a level (0019, 0041, 0046, 0048, 0049).
- **Behaviours and consumables:** rules can use consumables (Health Potion, Mana Tonic, Smoke Pellet) carried in three slots and spent when used; new conditions (boss below a share, an enemy attacking me, an enemy casting at an ally) and tactics (switch to their healer, guard our healer) are earned as rewards; the rule editor opens at a Safehouse, after taking a behaviour or consumable, and from the map (0043).
- **Twists and the win:** each operation adds one visible twist (Lockdown, Healer hunters, Silencers, Ambush, They have your dossier) and they stack; operation 3 ends at the Admiral, head of the Syndicate; beating him wins and ends the run, with a victory screen of what made the difference (0044).
- **Understanding fights:** rule captions, fight log, after-action report with key moments and what each rule did, death recap.
- **Look:** comic ink and halftone over a 60/30/10 palette per lair, with the accent only for agents, danger and loot; comic captions and held frames on big hits, crits, saves and deaths, with short cinematic beats replacing them for combo kills, signature hits, clutch saves and boss kills (0047); a comic-panel portrait of the agent. All of it lives in `art/` as resources that can be edited in Godot (0035).
