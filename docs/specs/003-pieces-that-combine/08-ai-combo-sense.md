Status: done
Blocked by: 03

# 08: AI and autopilot combo sense

- **Spec:** 003 (M1)
- **Process step:** 2.12b
- **Goals affected:** G3
- **User stories:** 10, 11

## What to build
Teammates and the autopilot rate pieces higher when they set up or exploit an opening someone on the team uses, and default rules include exploit-when-opening rules. A team whose builds fit together does better than one that ignores openings.

## Acceptance criteria
- [x] Teammates' reward and skill picks favour pieces that fit the team's openings
- [x] Default rules exploit openings when they exist
- [x] Harness: combos landed per fight are higher with combo sense than without
- [x] Spec 002 guard rails still pass

## Comments

**2026-12-04 (session 10), done.**

- **Learned skills get used.** Default rules end in "always use X" on a skill with no cooldown (Hammer Fist, Backstab, Incendiary), so before this a learned skill without a rule never fired. Now skills without a rule that have a cooldown go before such a filler, then the filler, then other unruled skills. A player's own rules still fire top to bottom as written.
- **Exploits wait for openings.** An exploit without a rule waits for its opening when someone on the team can leave it, and hits normally when nobody can. Default rules on exploits (the Tracker's Aimed Shot, the Chemist's Incendiary) already pick an enemy with the opening first, so they cash in a teammate's opening when there is one.
- **AI picks favour combos.** Teammates and the autopilot pick, from a skill offer, a skill that sets up an opening someone on the team can cash in, or cashes in one someone can leave; reward picks take such a skill over gear. With no team given, picks stay as they were.
- **Healers' default rules** now use the big heals from ticket 03 (Last Rites, Adrenal Shot below 35%) instead of the Flash Patch and Quick Fix they can no longer learn.
- **Harness:** combos per fight in the run report. Two seeds per build: 3.2 combos a fight with combo sense, 2.1 without.

Reality against the spec: agents using everything they learn made runs much easier (10 of 18 won, 9 of 18 lost an agent before operation 3). Sweeps (18 runs each):
- health 15%, damage 50% / 70% / 80% / 90%: early losses 9 / 10 / 11 / 12, wins 10 / 10 / 5 / 5.
- health 30%, damage 50% / 70%: early losses 10 / 12, but Ace of Spies took 110-130 s.

So enemy damage grows 80% a Heat level (decision 0049), with health still 15%. The Traitor's Poisoned Toast then dragged his fight to 98 s, so his health went from 2.35 to 2.05 (55 s). Now: 6 of 18 won, deaths 4 / 6 / 2 in operations 1 / 2 / 3, 11 of 18 lose an agent before operation 3, 11.6 minutes on average, trash 12.5 s. Unlocks fell to 0.68 a run (inside the 0.5-2.5 rail). The fight-view smoke test now plays 15 seconds of frames, since more big moments hold the frame.

