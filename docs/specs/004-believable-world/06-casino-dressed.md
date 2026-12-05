Status: in-progress
Blocked by: 01, 02, 04, 05

# 06: The casino fully dressed: the vertical slice

- **Spec:** 004 (M1)
- **Process step:** 2.12c
- **Goals affected:** G1, G2, G3
- **User stories:** 1–9, 20–25

## What to build
The Monte Carlo Casino as the finished example of a believable lair: the room dressed with props that carry the bible's stories (the Lucky Lady, the rigged roulette wheel, the bent cashier's cage, the Dancer's stage with its runaway spotlight), the Dancer's money-laundering satellite plan visible in the room, henchmen at their jobs when a fight starts, voice lines from the bible in captions where a character talks (barks at the start of a fight, on a kill, on the boss's death), and the Lucky Lady's reactive gag when a Heavy is knocked into it. The creator's art is used wherever it has arrived; placeholders or generated filler fill the rest, judged by the creator.

## Acceptance criteria
- [x] The reactive prop fires on its trigger and leaves the encounter's outcome and events identical to a run without it (test)
- [x] Voice lines show for the casino's characters and never two in the same breath
- [x] Every casino fight and the Dancer fight play in the dressed room
- [x] Guard rails pass
- [ ] The creator plays a casino operation and signs off on the look and feel

## Comments

**Built, 2026-12-05 (waiting on the creator's sign-off):**
- `LairDressing` (`src/view/lair_dressing.gd`) stands every casino prop from the bible where its story happens: the Dancer's stage with footlights, the parted curtain on the Sequin (a rocket wearing a disco ball, the plan in plain sight), the runaway spotlight (Lenny's asleep, so it drifts from one person to the next, never the Dancer), the feather boa on its hook, the bent-bar cashier's cage, the UP tube, the SEQUIN FUND chalkboard, the roulette table with its wire, the reserved high-roller table, rows of slots, and the Lucky Lady by Mr. Pfennig's stool. All ink-outlined placeholder shapes; a PNG in `art/cutouts/props/<id>/` replaces a prop's shapes.
- The burst-in (`CinematicDirector.BURST_IN_SECONDS`, 1.6 s): "Meanwhile, at the Monte Carlo Casino..." over the henchmen at their bible jobs (new rig loops: read, phone, deal, rehearse, holding a paper, a receiver or cards), then a startled jump with a "!" and a start line. The fight clock waits; the harness counts it as screen time (decision 0061).
- `Barks` (`src/view/barks.gd`): speech balloons from the bible. A start line, a gloat when an enemy downs an agent, last words for the last henchman and for a boss; one at a time, `BREATH` (4 fight seconds) apart unless it's the boss.
- `LairGag` (`src/view/lair_gag.gd`): once a fight, a Casino Heavy knocked out within 6 of the Lucky Lady is flung into her: JACKPOT, flashing light, spinning reels, 36 coins left on the floor, and the STILL OUT OF ORDER sign drops off. She stands at the front edge of the floor where Heavies fall (about one fight in four over 76 measured casino fights); the camera takes her in while it plays.
- Tests: `test_barks.gd` (7), `test_lair_gag.gd` (3, including identical events and outcome with the gag playing in the room), `test_lair_dressing.gd` (6), two rig tests and two fight view tests. 381 tests pass, guard rails included (runs 12.3 minutes on average, trash pace 14.6 s).

