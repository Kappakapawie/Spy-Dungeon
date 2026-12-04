Status: done
Blocked by: 03

# 06: Talent rework: tricks instead of flat stats

- **Spec:** 003 (M1)
- **Process step:** 2.12b
- **Goals affected:** G1, G3
- **User stories:** 25, 26, 29

## What to build
Each talent tree keeps at most one pure-stat talent. The rest change how skills work: add an opening to a skill, make a skill an exploit, change timing, add a side effect or remove a cost. Each talent states its change in plain words on the talent screen. The autopilot still fills trees sensibly.

## Acceptance criteria
- [x] Data test: at most one pure-stat talent per tree
- [x] Every talent's description says what it changes
- [x] A scenario test per class shows one reworked talent changing a fight
- [x] Spec 002 guard rails still pass

## Comments

- **Research (Claude, 2026-12-04):** Dragonflight's talent rework (Blizzard's developer preview and Wowhead's coverage of it) cut "cruft" talents that only raised a number and kept talents that change how a skill plays: a new effect, a cooldown change, a proc. Vanilla-style trees (spec 001) were mostly +1-5% steps, and the audit for spec 003 found 130 of 270 talents were flat stats. So each tree keeps one stat talent (a dial for players who want it) and the rest change a skill the class already has.
- **What changed:** 103 stat talents replaced across 27 trees by eight kinds: leave an opening (Marking/Soaking/Staggering/Blinding X), become an exploit at 1.5x (Opportunist's X, only skills with a cooldown of 4 s or more, so fillers can't eat teammates' openings), keep the opening (Patient X), off the global cooldown (Quick X), no cost (Free X), a bleed or afterglow of about 10% a second for 6 s (Lingering X), opening lasts twice as long (Lasting X), timed skill 3 s sooner (Hurried X). Kinds, skills and openings are spread by usage; every class has at least one talent that gives a damage skill an opening. Talents and gear tricks now share one modifier path in `AgentBuilder`. About 113 percentage talents on single abilities stay (they already touch a skill).
- **Guard rails:** with Heat at 20% health / 90% damage the team got weaker without flat power, crit and health: 14 of 18 runs lost an agent early and the Syndicate Head fell to 41.5 s (pace floor 45). Sweep: 0.2/0.8 gave 13 early losses and 6 wins; 0.2/0.7 gave 10 and 7; 0.15/0.8 11 and 6; 0.15/0.7 9 and 7 (fails). Picked 0.2/0.8: 13 of 18 early losses, 6 won, 11.0 minutes average; Syndicate Head 45.1 s, Ace of Spies 87.4 s; 0.72 unlocks a run. 287 tests pass, headless (decision 0054).
