Status: done
Blocked by: 01

# 02: Art handoff sheet and the casino's briefs

- **Spec:** 004 (M1)
- **Process step:** 2.12c
- **Goals affected:** G1
- **User stories:** 7, 16, 22–27

## What to build
A one-page handoff sheet telling the creator exactly how to hand over art so it drops straight into the game: canvas sizes, the layers a character needs (head, torso, upper and lower arms, legs, held props) as transparent PNGs, where each pivot goes and how to mark it, side-view orientation, file names and the folder to drop them in. Then the casino's art briefs, written as stories from the bible, not item lists: the Dancer, the Casino Heavy, the Pit Boss, the Card Sharp, and the hero props (the Lucky Lady slot, the rigged roulette wheel, the cashier's cage, the Dancer's stage). Each brief says what the thing has lived through and what the player should read from it at a glance. A test loads a dropped-in folder and reports what is missing or the wrong size.

## Acceptance criteria
- [x] The handoff sheet covers sizes, layers, pivots, file names and the drop folder
- [x] Briefs for the four casino characters and four hero props, each as a story
- [x] A check that lists missing layers or wrong sizes for any character folder
- [x] Sent to the creator as a file they can open

## Comments

- **Built (Claude, 2026-12-05):** `docs/art/HANDOFF.md` (canvas 1024 × 1024, 1024 × 1280 for bosses; six required layers and optional faces, joints and a held prop; pivots found from where a part overlaps its parent, so the creator never marks them; the casino's 60/30/10 colours) and `docs/art/CASINO_BRIEFS.md` (the Heavy, the Pit Boss, the Card Sharp, the Dancer, the Lucky Lady, the roulette wheel, the cashier's cage and the stage, each as a story with what to read at a glance and its layers). `CutoutCheck` (src/view) lists missing, misnamed, wrong-size, non-overlapping or floating layers and returns each part's pivot for ticket 04. Drop folders wait in `art/cutouts/`. Both files sent to the creator.
