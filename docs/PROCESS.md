# Process map

This file lists every step from idea to finished game, so you can see at a glance where we are.
Claude updates it at the end of every session.

**Who does what.** You own the *why*. Claude decides the *what* and *how*, researches it, builds it and tests it.
You're only needed at the 🗣 steps.

**Status:** ✅ done · 🔨 in progress · ⬜ not started · ⏸ postponed · 🗣 needs you

---

## Phase 0: Foundation ✅
| # | Step | Status |
|---|------|--------|
| 0.1 | Set up the repo: workflow file, agent skills, doc stubs | ✅ |
| 0.2 | Write your vision into `README.md` | ✅ |
| 0.3 | 🗣 Grill round 1: goals, milestones, team size, death, idle, choices, mole | ✅ |
| 0.4 | 🗣 Grill round 2: counters, legacy upgrades, starting classes, real spies, every story ends in death | ✅ |
| 0.5 | Switch the engine to Godot 4 (your call, decision 0014) | ✅ |
| 0.6 | Write this process map | ✅ |

## Phase 1: Research and M1 spec ✅
| # | Step | Status |
|---|------|--------|
| 1.1 | Research the vanilla-era design for all nine classes: roles, core abilities, talent trees, strengths, weaknesses and counters | ✅ |
| 1.2 | Research how a player sees and feels a classic five-person dungeon: pulls, threat, healing pressure, boss phases, wipes, loot | ✅ |
| 1.3 | Research how idle and auto-battler games make watching satisfying, since this is goal G1 | ✅ |
| 1.4 | Turn the nine classes into original spy classes with codenames, plus the historical spies the bosses are based on | ✅ |
| 1.5 | Write the M1 spec `docs/specs/001-m1-beta.md`: scope, rules, numbers, screens, test seams (research in `docs/RESEARCH.md`) | ✅ |
| 1.6 | 🗣 **You approve the spec.** This is the one planned check-in before building. | ✅ |
| 1.7 | Split the spec into 12 tickets in `docs/specs/001-m1-beta/` | ✅ |

## Phase 2: Build M1, the playable beta 🔨
Each slice ends with something that runs and has tests. Slices are built in this order; each has a ticket in `docs/specs/001-m1-beta/`.

**Testing happens on your PC.** Before every test session Claude sends you a warning and waits for your OK, then opens a script from File Explorer on your screen. The script updates your local copy, runs the tests, pushes to GitHub if they pass, and saves frames of the game as images for Claude to check (decision 0021).

| # | Slice | What you'll be able to see | Status |
|---|-------|-----------------------------|--------|
| 2.0 | 🗣 **One-time setup:** you put Godot 4.7.2 for Windows in `C:\Claude\Godot` | — | ✅ |
| 2.1 | Godot project skeleton, headless test runner, Windows export | An empty game window opens | ✅ |
| 2.2 | Combat simulation core: stats, abilities, cooldowns, threat, healing, AI targeting, seeded replays | Tests only | ✅ |
| 2.3 | **First playable:** one room, five placeholder agents (tank, healer, 3 DPS) against one pack, top-down view, speed control | Watch a fight play out | ✅ |
| 2.4 | 🗣 **You play it once:** does watching feel right? (Goal G1) | Postponed at your request; Claude's player-eye review is in the session log | ⏸ |
| 2.5 | Three starting classes with full kits, talents and skills | Different builds play differently | ✅ |
| 2.6 | Level-up choice screen for talents and skills | Make choices between fights | ✅ |
| 2.7 | Gear: world drops, per-boss loot tables, equip screen, behaviour settings | Loot after missions | ✅ |
| 2.8 | Bosses with unique skills, tactics and class counters | Bosses that punish bad team builds | ✅ |
| 2.9 | A full mission chain: escalation, revive, permadeath, run end | A whole run from recruit to death | ✅ |
| 2.10 | Legacy upgrades, class unlocks and the codex | Choose a permanent upgrade after each run | ✅ |
| 2.11 | The other six classes | All nine in | ✅ |
| 2.12 | Art pass: comic-book style, 60/30/10 maps, effects and UI | It looks like DEAD DROP | ✅ |
| 2.12a | **Fun pass, spec 002** (approved): 7 tickets in `docs/specs/002-fun-pass/`: quick fights ✅, operation map ✅, reward choices ✅, behaviours and consumables ✅, twists and winning ✅, unlock track ✅, harness guard rails ✅ | Runs that are fun, end, and can be won | ✅ |
| 2.12b | **Pieces that combine, spec 003** (approved): 10 tickets in `docs/specs/003-pieces-that-combine/`: per-caster effects ✅, openings and exploits ✅, kit rework ✅, signature skills ✅, timing pieces ✅, talent rework ✅, gear tricks ✅, AI combo sense ✅, cinematic director ✅, harness piece reports ✅ | Every piece is felt, and pieces combine across the team | ✅ |
| 2.12c | **A believable world, spec 004** (approved): 7 tickets in `docs/specs/004-believable-world/`: story bible ✅, art handoff and casino briefs ✅, 2.5D room and camera ✅, cutout rig ✅, effects and beats ✅, the casino dressed (built, awaiting sign-off), the other two lairs | The lairs look and feel like villains' lairs, with the creator's art | ⏳ |
| 2.12d | **Choices worth looking at, spec 005** (approved): 6 tickets in `docs/specs/005-choices-worth-looking-at/`: headers and comparison tooltips (built, awaiting sign-off), skill bar (done), callouts and player beats, loot rolls, talent trees, behaviour editor | The screens between fights read at a glance, and you can see your agent at work | ⏳ |
| 2.13 | Balance and tuning against goals: runs of 15–30 minutes (G2) | Postponed: fun first, balance once the game is finished (decision 0036) | ⏸ |

## Phase 3: Playtest M1 ⬜
| # | Step | Status |
|---|------|--------|
| 3.1 | Claude plays hundreds of simulated runs to find broken builds, dead classes and runs of the wrong length | ⬜ |
| 3.2 | 🗣 **You play a sitting:** we check G1 (4 of 5 runs readable), G2 (15–30 minutes) and G3 (3 or more runs voluntarily) | ⬜ |
| 3.3 | Fix what the playtest found; log feel issues in `docs/BACKLOG.md` | ⬜ |
| 3.4 | Optional architecture review, with results added to the backlog | ⬜ |

## Phase 4: Later milestones ⬜
Each one runs through the same loop: 🗣 short why-grill → spec → 🗣 approval → build in slices → 🗣 playtest.

| # | Milestone | Status |
|---|-----------|--------|
| 4.1 | M2: The mole | ⬜ |
| 4.2 | M3: Multiplayer (invites and a looking-for-group chat; needs a small server) | ⬜ |
| 4.3 | M4: More content (mission chains, bosses, loot tables) | ⬜ |

---

## When you're needed
1. **Spec approval** (1.6)
2. **First feel check** (2.4)
3. **Playtest sitting** (3.2)
4. **Why-questions**, only when a choice changes the game's purpose or feel

Claude settles every what and how question itself and logs it in `docs/DECISIONS.md`.

## How to play a build
You open the project in Godot 4.7 on your PC and press Play (F5). Once Godot's export templates are installed on your PC, builds also come as a Windows `.exe`. The same Godot editor is where you can change the graphics yourself.
