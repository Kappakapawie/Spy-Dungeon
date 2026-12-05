# Decisions

Append-only, newest at the bottom.

## 0001: Specs and tickets live in docs/specs/
Specs and tickets are local markdown under `docs/specs/` rather than a hosted issue tracker, so the repo is self-contained.

## 0002: Decision log replaces ADRs
Decisions are appended here as short entries instead of separate files in `docs/adr/`, to keep the record in one readable place.

## 0003: Five-agent teams, 1 tank / 1 healer / 3 DPS
Vanilla's dungeon shape is what made the trinity click for the creator, and it leaves room for hybrids to pick a role.

## 0004: Agent death is permanent unless revived before the mission ends
A downed agent can be revived by a teammate with a revive skill; it is gone for good if the team wipes or the mission ends with it down. Keeps the "healer saved me" feeling and lets a weak team doom you.

## 0005: Missions play live with a speed control; no offline progress in M1
The joy is seeing the build work, so missions are watched, not returned to.

## 0006: Decisions only at calm moments
Talent and skill picks on level-up; loot, gear and behaviour between missions. Never during combat, which is the payoff you watch.

## 0007: The mole is occasional and high-stakes
Not every team has one; when it appears, how much power the team gave it decides the ending. Fits the wind-down player while keeping betrayal a shock.

## 0008: M1 is single-player with AI teammates, in the browser
Proves the core loop is fun before building multiplayer; a browser game is playable with nothing to install.

## 0009: Counters live in boss design and the mole showdown
Vanilla's class strengths and weaknesses are kept on purpose. Each boss punishes some classes and rewards others, and the mole fight is class against class, so team building matters without balance being flattened.

## 0010: Legacy upgrades lean toward variety, with capped power
Upgrades are mostly unlocks (classes, starting gear options, an extra talent pick, a free skill), plus stat bonuses with a cap. A veteran is stronger, but a newcomer is never dead weight in a team.

## 0011: Three starting classes, six unlocked through legacy upgrades
The player starts with one tank, one healer and one DPS class and unlocks the other six by playing. AI teammates can be any class. Unlocking classes gives every run something new to chase.

## 0012: Codenamed characters that wink at real spies
Agents and bosses get codenames ("The Dancer", "The Gentleman Traitor"), and an in-game codex says who each one is based on. Real history inspires them without literal depictions of real people.

## 0013: Every story ends in death
There is no retirement. Mission chains get harder until the agent dies, and going deeper earns better legacy picks. This keeps runs short and gives "one more agent" its pull.

## 0014: Built in Godot 4 instead of as a browser game
Replaces the "in the browser" part of 0008. The creator wants to edit and upgrade the graphics, and Godot has a visual editor for scenes, sprites, animation and shaders. The game is written in GDScript (no extra runtime), ships first as a Windows build, and can still be exported to the web later.

## 0015: Combat runs as a deterministic simulation separate from the visuals
All combat rules (stats, abilities, threat, healing, AI behaviour) live in plain GDScript with a seeded random generator, and the top-down view only displays what the simulation says. This lets Claude test missions headless and replay them exactly, and lets the art change without touching the rules.

## 0016: The creator controls their agent through behaviour rules
Each agent follows an ordered list of "if this, then that" rules (4 slots, up to 6 with legacy upgrades), modelled on Final Fantasy XII's gambits. It gives indirect control that the creator can read on screen when a rule fires, which serves G1.

## 0017: Six active skill slots; a new skill choice every other level
Agents choose one of two new skills at levels 2, 4, 6, 8 and 10 and can have six slotted at once. Vanilla's joy of fitting new abilities into an existing kit becomes a decision about what to drop.

## 0018: The starting classes are the three pure classes
Enforcer (tank), Confessor (healer) and Infiltrator (DPS) teach the trinity in its simplest form; the six hybrids are the unlocks. Specifies 0011.

## 0019: Runs escalate through operations and Heat
An operation is three missions with four bosses; clearing one raises Heat (+15% enemy power, better loot) and starts the next. Makes "every story ends in death" (0013) concrete and gives going deeper its reward.

## 0020: GUT is the test framework
GUT 9.x is vendored under `addons/gut` because it runs headless from the command line and is written in GDScript, so it needs no extra runtime. It's the only third-party dependency.

## 0021: Tests run on the creator's PC through screen control
The creator prefers testing on their own computer. Claude writes code in its workspace, delivers each change to the PC as a git bundle, then (after the creator accepts a warning) uses screen control to update the local repo, run the headless tests with the console Godot binary and read the results file. The same session pushes to GitHub with the PC's credentials.

## 0022: Test sessions run through two scripts opened from File Explorer
Screen control can't type into terminals, and Godot isn't an installed app it can watch. So `tools/claude-session.cmd` (update from the bundle, run tests, push if green) and `tools/claude-view.cmd` (run the game in Movie Maker mode and save frames as PNGs) are copied to the project root and opened from File Explorer; Claude reads their logs and frames directly. Refines 0021.

## 0023: Class kits are JSON files in data/classes/
Spec 001 said Godot Resources; JSON was chosen instead because it can be read and edited in any text editor, diffs cleanly, and a whole kit fits in one file. The JSON files must be added to the export filter when exporting a build.

## 0024: Rules own the skills they name; the team focuses the first enemy
A skill named in a behaviour rule is used only when that rule fires; unruled skills are used whenever ready. Healers act only through their rules so they don't spend mana on scratches. The team's focus target is the first enemy in the pack that isn't crowd-controlled, so packs are ordered "kill first" first. Keeps every action traceable to a rule or a simple default (G1).

## 0025: Starting class numbers
Enforcer, Confessor and Infiltrator follow vanilla's Warrior, Priest and Rogue: adrenaline from hitting and being hit, mana that regenerates after 5 seconds of not spending, focus plus setups. Talents are one point each, two per tier, five tiers; tier N needs 2 x (N-1) points in its tree, and the tier-5 capstone grants a skill. Stats grow 8% per level. All numbers are starting points for tuning (ticket 12).

## 0026: Tune fights with the balance probe, aiming for close calls
The demo fight's enemy damage is set from a probe that plays 20 seeded fights per strength, aiming for someone going down in about a quarter of fights while the team still wins. The probe showed a cliff (no downs up to 2.7x, downs in most fights from 2.8x): outcomes swing on whether the healer keeps up, so small build differences will matter. Ticket 12 revisits this with full runs.

## 0027: Resting between fights only partly recovers the team
The creator wants damage to carry between fights. Resting restores 40% of max health and 50% of max mana; focus refills and adrenaline empties; revived agents come back at 30% health. A mission becomes a slow squeeze on the team, which makes healer mana, revives and defensive builds matter across a whole mission, not just one fight. Numbers are tuned in ticket 12.

## 0028: Gear stats and what they do
Six stats, each with one plain effect: Might (+1 power for adrenaline and focus users), Intellect (+1 power and +5 mana for mana users), Precision (+0.1% crit), Stamina (+10 health), Armor (+5 armor), Wits (+0.2 mana per second). Items get a stat budget from item level x slot x rarity (Standard 1.0, Field 1.3, Classified 1.7, Top Secret 2.2), split over 2 stats (3 from Classified), and each class weighs stats to say whether a drop is an upgrade. Kept simple so a player can judge loot at a glance, as in vanilla's primary-stat thinking.

## 0029: Rule slots start at four; rules are edited between fights
Agents start with their class's four default rules and can change the condition, threshold, skill and order, or remove and add rules, up to the slot limit (4, rising to 6 with legacy upgrades). Each rule gets a plain-language label that becomes its on-screen caption.

## 0030: Boss mechanics and their counters
The Dancer's Charm is instant and lasts 8 seconds; Purge (now a 1.5-second cast) ends it, so the charmed agent gets a moment to hurt the team and the healer pays in healing time. Poisoned Toast stacks to 75% less healing and can't be purged. Each Old Boy alive gives nearby enemies +15% damage. Ace of Spies changes disguise and skills at 66% and 33% health and leaves burning ground that agents step out of. The Phantom Network summons two decoys and one real agent every 15 seconds (summons come before their summoner in the team's kill order) and enrages to triple damage at two minutes. Each boss has a six-item loot table with talent-like bonuses; two drop per kill.

## 0031: How a run is structured
An operation is the Casino (The Dancer), the Embassy Ball (The Gentleman Traitor) and the Mountain Base (Ace of Spies, then The Phantom Network as final boss); each mission is four trash packs, each lair with its own bruiser, gunman and specialist. Within a mission, wounds and mana carry over with partial rests (0027); between missions the team starts fresh and fallen teammates are replaced. Trash gives 100 experience a kill, bosses 500 more. Between fights the player sees an after-action report and makes level-up choices; loot, gear and rules are handled in the debrief at the end of each mission (0006). AI teammates fill the open roles (Enforcer tank, Confessor healer, damage from Infiltrator and the two placeholders until ticket 10). The run is saved after every step. Trash damage starts at 2.2x for tuning in ticket 12.

## 0032: Missions tuned with whole-run probes
A balance harness plays whole runs headless with autopilot choices. Trash at 2.2x never cleared the first mission; 1.5x cleared it in 4 of 6 runs (17 minutes on average), 1.2x in 6 of 6 (24+ minutes). Trash damage is set to 1.35x to aim at goal G2 (15-30 minute runs) with most first missions cleared. Real minutes are estimated as game time at 2x speed plus about 12 seconds of screens per fight and 40 per mission.

## 0033: The legacy pool
After each death the player picks one of three upgrades for every future agent: a Field-grade starting item (up to 3), one extra talent point (up to 3, offered from Heat 1), one extra skill choice (up to 2), one more rule slot (up to 2, so 6), or +3% health, power or armor (all stat bonuses together capped at +15%), plus unlocking each locked class once its kit exists. Reaching higher Heat makes unlocks and talent points likelier. The legacy and the run history live in their own save file, apart from the current run.

## 0034: The other six classes, the hybrid tax and pets
Diplomat (Paladin), Quartermaster (Shaman) and Chameleon (Druid) are hybrids: they pick a role when recruited and can change it at any mission briefing, which swaps their core skills and default rules (the Chameleon also changes resource: adrenaline as a tank, focus and setups as damage, mana as a healer). Hybrids pay a 10% tax on healing, damage, over-time effects and tank armor, so a pure class is always a little better at its one job, as in vanilla. Tracker (Hunter), Chemist (Mage) and Blackmailer (Warlock) are pure damage dealers. Pets (the Tracker's dog, the Blackmailer's informant) are summoned once per fight, count their damage for their owner, don't carry over between fights and don't keep a fight going on their own. Revives come in three kinds: while resting (Confessor and the hybrids), in a fight (Chameleon's Rebirth, once per fight) and in advance (Insurance Policy and Backup Plan, which put an agent straight back up at 30% health). AI teammates now come from all nine classes, level with the player and pick skills and talents the way the autopilot does.

## 0035: The comic look is drawn in code and set from editable resources
No image or font assets are bundled yet, so the art pass draws everything in code: each lair has a MapArt resource (`art/maps/`) with dominant, secondary and accent colours, a floor pattern and props; each class, boss and enemy type has a UnitLook resource (`art/looks/`) with a silhouette, glyph and optional sprite or portrait texture; a screen shader inks edges, adds halftone dots and splits colours on big hits; one Godot theme styles every screen. On the map the accent is only for agents, danger and loot; enemies use the secondary colour and role colours stay in the team frames. Big hits, crits, saves and deaths get a comic caption and a held frame of 0.08-0.35 seconds (at most one small hold every 1.2 seconds, so crits don't stutter the fight). The creator can swap in real sprites, portraits and fonts in the editor without touching the game rules.

## 0036: Fun before balance
The creator wants the game to be fun before it is balanced: balance is for a finished game. Ticket 12 (balance and tuning against G2) is postponed until the fun pass is done; the probes and the "runs never end" finding stay in the backlog for then. Numbers only change now when they get in the way of fun.

## 0037: A run can be won (revises 0013)
The creator wants every run to end and force a fresh start, but surviving to the end must be possible, hard-won and worth more than losing. A run is three operations ending at the Syndicate's head: most runs die in operation 2 or 3, and defeating the head wins the run, which also ends it. A win opens the next challenge tier, gives a win-only reward and a hall-of-fame entry. 0013's "you always let go and start over" still holds; its "no win" no longer does.

## 0038: A branching operation map replaces the fixed mission chain (revises 0031)
Interesting choices drive the game, and the creator wants a choice of route almost every step, with gambles on dangerous fights for better loot. Each operation is a seeded map of about four rows of Mission, Elite, Safehouse, Fence and Intel nodes ending at its boss; rewards after fights are a choice of gear, behaviours, consumables, skills or credits. Each operation adds a visible twist, so deaths feel fair and runs end in 15-30 minutes (never over 45).

## 0039: In single-player you shape only your own agent
The other agents will be real players in multiplayer (M3), and controlling five agents would make choices slow and stressful. The player chooses for their own agent; AI teammates pick rewards and behaviours sensibly, like decent players. This may change later (backlog).

## 0040: Progress between runs is big, in options (0010 stands)
Each run must give a meaningful, visible carrot: an unlock track shows the next unlock and how far away it is, and every run earns about one unlock. Unlocks are options (classes, behaviours, rule and consumable slots, starting kits, node types); raw power stays capped at +15% so veterans and newcomers can group together later.

## 0041: How the operation map works (revises 0004 and 0019)
Ticket 002/02 set the map's rules after Slay the Spire's: four rows of two or three nodes with edges that never cross and fork as often as possible, no Elite or Safehouse in the first row, a Safehouse in the last row, no two Elites, Safehouses, Fences or Intels joined in a row, and one hidden node plus a hidden boss that Intel reveals. Wounds, mana and downed agents now carry across the whole operation, so a Safehouse (full heal and revive) is a real alternative to a fight; anyone still down when the boss falls is gone for good (0004 said "mission end"). Heat rises after every operation, not every three lairs (0019); boss health was divided by the Heat they now meet so their fight lengths stay at 50-75 s. Fights pay 15 credits, elites 35, bosses 100; the Fence sells one standard, field and classified item for 40, 70 and 130 and buys at a quarter, so a cheap buy costs about three fights, as in Slay the Spire.

## 0042: Rewards are a choice of three, and drops are rarer
After a Mission the player takes one of a gear piece (the best of three rolls for the class), a skill (weighted 3x toward the role, 2x toward skills the agent's rules already use) or 40 credits; Elites offer four, never standard gear, with rare gear far likelier (as Slay the Spire's rare card chance goes from 3% to 10% after elites). Every offer says why it suits the agent. Enemy drops fall from 40% to 15% a kill so gear comes mostly from choices, which steer the build (G3). AI teammates take their own reward with the autopilot's pick (0039).

## 0043: Consumables are spent through rules, and behaviours are earned
Following Final Fantasy XII's gambits and Dragon Age's tactics, consumables (Health Potion 35% health, Mana Tonic 40% mana, Smoke Pellet -90% threat) fill three slots as in Slay the Spire, are used only through rules, are spent when used, cost 40-60 credits at the Fence and can be a reward (the supply offer is a consumable 40% of the time). New conditions and tactics are earned as rewards for the rest of the run; the basic conditions stay known. A consumable or tactic comes with a ready rule that takes a free slot or the lowest plain "always" rule. Every fight reports what each rule did, so the player learns what to change (G1).

## 0044: Twists, the Admiral and the win
Each operation adds one seeded twist from five (Lockdown, Healer hunters, Silencers, Ambush, They have your dossier), shown on the briefing and map and revealed one operation early by Intel, and twists stack, like Hades' Pact conditions but drawn for you. Operation 3 ends at the Syndicate's head, the Admiral (after Wilhelm Canaris), whose Kill Order cast, guards and purgeable buff each have a rule answer; beating him wins and ends the run, and the Phantom Network moves to the Embassy so every boss is still met. The victory and death screens both say what made the difference.

## 0045: How the unlock track and challenge tiers work
Following Slay the Spire's score unlocks and Hades' Heat, legacy points pay 5 a node cleared, 10 an Elite and 50 a boss, both times the operation, plus 100 for a win, and 10% more per challenge tier; they buy a fixed track of 24 unlocks in order (classes, standing-order behaviours, rule and consumable slots, starting kits, a talent, a skill, five +3% stat steps totalling exactly the +15% cap), with the rest carrying over and no limit per run. Costs rise from 250 by 40 to 600, set so today's runs earn about one unlock (1.2 over the first ten) and the track takes about 25 runs; they track today's too-easy balance and will be revisited with it (0036). A win opens the next challenge tier, which the player picks at recruit (one more Heat and twist per tier), grants one of four win-only rewards not yet owned and adds a hall-of-fame entry.

## 0046: Guard rails in the suite, and Heat hits harder than it toughens
Spec 002's guard rails now run in the test suite: 18 whole uncapped autopilot runs (one build per role, six seeds) must all end, average under 20 seconds a trash fight, stay under 45 minutes, and lose an agent for good before operation 3 in most seeds. At +15% damage a Heat level only 9 of 18 did and half the runs won, which broke the rail and story 37 (winning is rare), so enemy damage now grows 30% a Heat level while health stays at 15%, like Hades' Hard Labor (+20% damage a rank), keeping fight lengths. This is the smallest change that holds the rail, not the balance pass, which stays postponed (0036).

## 0047: Pieces that combine; balance means no one strategy rules them all (revises 0035)
The creator: you don't control your agent, so understanding how skills, gear and behaviours combine is the only way to shape a run, and the further you understand them (alone, then as a team) the further you get. Balance exists so no single strategy rules them all and no player is stronger just by picking the one right skill, but it must never flatten the game or stop insane builds: strong builds are checked by counters, never nerfs, and fun is a rollercoaster with BIG moments. So spec 003 adds openings that any agent's exploit cashes in, per-caster effects, signature skills, timing pieces, tricks instead of flat stats, and short cinematic beats with a cooldown (replacing 0035's captions for the big moments); win rates may differ by role, but every role is needed. Heavy tuning still waits (0036).

## 0048: Heat damage rises to 50% a level as combos make teams stronger
Ticket 003/03 gave every class setups and exploits, as spec 003 wants, and teams got stronger: at 30% Heat damage only 9 of 18 harness runs lost an agent before operation 3, breaking spec 002's guard rail. Following 0047 (counters, not nerfs), the combos stay as strong and Heat answers instead: enemy damage now grows 50% a Heat level (health still 15%), so 12 of 18 runs lose an agent early, 7 win and deaths move into operation 2. 0.45 passed by a single run and 0.6 played the same as 0.5.

## 0049: Learned skills always get used, exploits wait for openings, and Heat damage is 80%
Default rules end in "always use X" on a skill with no cooldown, so a learned skill without a rule never fired and spec 003's combos only happened in tests. Now skills without a rule that have a cooldown go before such a filler, and an exploit without a rule waits for its opening when someone on the team can leave it; AI skill and reward picks favour pieces that combine with the team (3.2 combos a fight against 2.1 without). Agents using everything they learn made runs much easier, so following 0047 Heat answers again: enemy damage grows 80% a Heat level (health stays 15%, as 30% made Ace of Spies a 110-130 s fight); the Traitor's health went from 2.35 to 2.05 to keep his fight under 90 s.

## 0050: Signature skills arrive at level 6, and Heat damage is 90%
Like League of Legends' ultimates (a signature ability unlocked at level 6, limited by a long cooldown), every class now has one or two signature skills, about 3.5 times its median hit, heal or shield, on a 60-90 s cooldown, often with a cast or an opening: the creator's "1000 among 250s". From level 6 every level-up offer carries one not yet learned, and a skill reward is a signature 8% of the time (20% after an Elite, like Slay the Spire's rare card at 3% and 10%). Teams got stronger again, so following 0047 Heat answers: enemy damage grows 90% a Heat level (1.0 cut the Syndicate Head to 42 s and unlocks to 0.37 a run).

## 0051: Timed skills, the Opening move habit and combo conditions
Like Vampire Survivors' weapons, which fire on their own timers, timed skills fire on their own every 10-12 s, off the global cooldown and outside the rules, even mid-cast; the Enforcer (Inner Rage), Chemist (Leaky Canister) and Confessor (Litany) each get one, worth about a cooldown skill's gain over the filler, and two of them leave an opening. Opening move, a habit like Slay the Spire's start-of-combat relics (Bag of Marbles), fires them all at the start of a fight; it is a reward only for agents with a timed skill and is on the unlock track. New rule conditions: at the start of a fight (once, first 5 s), an opening just landed, and I just cashed in an opening (2 s, once per opening or combo).

## 0052: Rare gear and boss loot carry tricks, and Heat health is 20%
Like Hades' Daedalus Hammer (changing how a move works beats a flat bonus) and Diablo III's legendary powers, Classified and Top Secret items always roll one of eleven tricks that fits the slot and the class: timing (timed skills 30% faster, the first skill of a fight fires twice), an opening (your first hit on each enemy leaves one), a skill change (openings last 50% longer, exploits hit 25% harder) or a trigger (exploits refund their cost or heal you 8%, a shield the first time you drop below 30%). All 30 boss items swap their small percentages for fixed tricks, some changing one skill (Kick also leaves its target Off balance). Following Diablo IV, a trick counts as 30% of the item's stat score when rated, so it adds to the stats without dwarfing them. Teams got stronger again, and Heat damage above 90% kills too fast at the Syndicate Head, so Heat health goes from 15% to 20% a level instead; the early-loss rail passes at exactly 10 of 18, so Heat has little room left.

## 0053: Elite hunters read the file on your top damage dealer
After tickets 003/03-07, Heat could no longer hold spec 002's early-loss rail: +100% damage a level killed the team in 41 s at the Syndicate Head. A probe of 18 harness runs showed where the power sat: the Infiltrator build won 5 of 6 and never lost an agent, with its own weapon hits 17% of all team damage, while early losses came at Elites (5) and the Phantom Network (3). Following 0047 (counters, not nerfs) and Shadow of War's captains, which adapt to the tactic you lean on, Elite hunter teams now take 35% less damage (the dossier twist's figure) from the agent who has dealt the most damage this run, and the map says who. A single carry has to become a team, the creator's "a team building together beats 5 solos". 12 of 18 runs now lose an agent before operation 3 and 6 win; runs end sooner, so unlock costs fall to 120 plus 12 an unlock (about 0.8 a run, 25-30 runs for the track).

## 0054: Talents change skills instead of adding stats, and Heat damage is 80%
Like Dragonflight's talent rework, which cut talents that only added numbers, each of the 27 talent trees keeps one pure-stat talent; the other 103 stat talents became skill changes drawn from the class's own skills, spread over eight kinds: a skill leaves an opening, a skill cashes one in for 1.5x, an exploit keeps the opening it cashes in, a skill leaves the global cooldown, a skill costs nothing, a hit leaves a bleed or a heal an afterglow (about 10% a second for 6 s), a setup's opening lasts twice as long, or a timed skill fires 3 s sooner. Fillers (no cooldown and no cast) never leave or cash in openings, so they can't spend teammates' openings every global cooldown; each class gets at least one talent that adds an opening to a damage skill. The flat power, crit and health they replaced made teams stronger than the tricks do (14 of 18 runs lost an agent early and the Syndicate Head fell to 41 s), so Heat damage goes back from 90% to 80% a level: 13 early losses, 6 wins.

## 0055: Cinematic beats: rare, short, counted in watching time
Kill cams get trimmed and rationed by players (Fallout and Sniper Elite options and mods shorten them and add cooldowns or odds), so a beat plays the fight at a fifth of its speed for 1.2 s, or 1.8 s for special beats (a combo kill using two agents' pieces, a signature kill, a boss kill); ordinary beats (a one-agent combo kill, a signature hit, a heal or shield on someone below 10%) come at most every 8 s of fight time, special ones break through but never within 3 s of the last beat, and a bigger moment in the same half second upgrades the beat. While a beat plays, no captions or held frames show. The harness counts beats in watching time (1.7 a fight, 12.6% of watching); that pushed Ace of Spies to 93.5 s against the 90 s pace rail, so his health multiplier goes from 2.7 to 2.3 (85.7 s, 1 of 4 won). The after-action report credits each agent's best moment (a combo or its setup, a save, an interrupt, crowd control, a signature hit), so support players get their moment too.

## 0056: One fight reading for every screen and report
The architecture review at the end of spec 003 found six readers of fight events with different ideas of a save (below 25%, 30% or 10%) and a big hit, and pets missing from the piece report and the hunters' file. The creator wants one word to mean one thing so the fight teaches the player (G1), and a pet to count as its agent's piece. So `FightReading` (src/sim) reads the events once into moments: a save is below 25% and a clutch save below 10% (only clutch saves get a beat), a big hit is 20% of the target's health, and a pet's work is its owner's. Key moments, cinematic beats, the fight report, the harness and the hunters' file all ask it; sim abilities now carry their signature tag, so nobody scans the class kits after a fight.

## 0057: Villain lairs in a campy spy parody, and every object has a story
The creator finds that a world which isn't believable doesn't affect you, and wants the look to shape later design decisions; with Claude building, graphics can come early (spec 004). Like Evil Genius, each lair is a villain's lair: henchmen at their jobs when the agents burst in, traps, and the villain's absurd plan in plain sight. The tone is a campy 1960s–70s spy parody with South Park-style humour aimed at villains, henchmen and spy clichés, with no real-world politics or messaging that would break immersion. A story bible gives every lair a plan and a history and every talking character a distinct voice; art briefs are written as stories, not item lists, so a room is stories colliding.

## 0058: 2.5D lairs with billboarded cutout characters
The creator wants Evil Genius' mix of top-down and side view. Each lair is a 3D room (floor, walls, lighting, the comic ink outline) under an angled camera that zooms; characters and props are side-view drawings standing in it as flat sprites that always face the camera and sort by depth, as in Don't Starve and Cult of the Lamb. Characters are cutout puppets (named parts with pivots, one shared animation set), animated over the top for humour and readability, within the sim's timing. The simulation and the fight view's seam (the fight reading and the cinematic director) don't change.

## 0059: The creator draws, Claude builds, placeholders first, local tools
The creator is an artist by trade and wants real artwork where it matters: characters with faces and hero props, handed over as layered transparent PNGs. Claude builds rooms, rigs, animation, effects and integration, with plain-shape placeholders everywhere so work never waits on the creator. Generated art is allowed where it fits and looks good, judged by the creator. Tools are local (Blender scripted by Claude, and Godot); a Blender connector or a local image-to-3D model is downloaded only with the creator's yes.

## 0060: One reactive running-joke prop per lair
Each lair has one prop that reacts to the fight with a gag (the Lucky Lady slot spits coins when a Heavy is knocked into it), so every lair has a joke to look forward to. It triggers off fight events and never changes sim state or who wins; everything else in a room is scenery with a story.

## 0061: The burst-in, voice lines and where the Lucky Lady stands
A dressed lair opens with a 1.6 s burst-in, like Evil Genius' henchmen caught at work: "Meanwhile, at..." over the henchmen at their story bible jobs (the Heavy at his crossword, the Card Sharp dealing, the Dancer rehearsing), then a startled jump and a start line; the fight clock hasn't started, so the harness counts it as screen time between fights (runs grew from 12.0 to 12.3 minutes on average) and the trash pace of 10-15 s stays fight time. Voice lines are speech balloons, one at a time and four fight seconds apart, except a boss's, which always play. Casino Heavies fall mid-floor, so a Lucky Lady at the back fired in under 12% of 76 measured casino fights even with a reach of 10; she stands alone at the front edge of the floor instead (the 55-degree camera means she hides under two units of floor) with a reach of 6, firing in about one fight in four, and the Heavy is flung into her before the jackpot. It all reads the fight and changes nothing: the same seed gives identical events with or without the gag.

## 0062: The lair has walls
In the creator's playtest, characters walked out of the room. Fights drift: agents take their spots on one side of their target and enemies follow, so over a long fight the crowd crosses the floor, and in 8 of 86 harness fights someone left the room (once 200 units out). The fight now keeps every unit inside an arena one unit inside the room's walls, and knocked-back puppets stop at the wall too. It only changes fights that reached a wall.

## 0063: The team rolls need or greed on gear
In the creator's playtest a piece useless to the player was a dead drop and the team never visibly geared up. Like WoW's group loot, gear now drops after Missions, Elites and bosses, everybody who can use it rolls need or greed (need beats greed, 1-100, seeded from the run), and the roll decides, with every roll shown with its reason; the player picks need, greed or pass. The reward offer keeps skills, behaviours, consumables and credits, and Fence purchases stay the player's. The harness plays the rolls and reports the player's share; if the early-loss rail moves, counters answer it, never nerfs.

## 0064: The fight shows the player's own agent at work
The creator "didn't really know what was going on" in fights. The player's slotted skills show as an action bar that lights up, cools down and names the rule that fired each skill; every follow-up the player chains (cashing in an opening, a combo) gets a quick full-speed callout every time; ordinary cinematic beats go only to the player's moments, while special beats (a combo kill on the player's setup, a clutch save) still go to anyone. Callouts play at full speed so watching time stays inside G2's rails.

## 0065: Drops are cut for someone on the team
Rolls took gear out of the reward offer, where it was the best of three rolls for the agent taking it. Random drops in its place cost the team: over the 18 guard-rail runs, wins fell from 7 to 2 and early losses rose from 11 to 14. As a counter, not a nerf, each node drop is now the best of three rolls for a team member's class, taking turns through the team. Missions drop 4 pieces and Elites 5, matching the roughly 4.5 gear rewards a node the team used to take. That brought it back to 5 wins and 13 early losses, within the noise of 18 runs, and the player wins about 19% of the gear (a fair fifth).
