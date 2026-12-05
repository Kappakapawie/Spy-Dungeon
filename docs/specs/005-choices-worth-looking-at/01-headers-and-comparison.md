Status: ready-for-agent
Blocked by: None

# 01: Screen headers and the item comparison tooltip

- **Spec:** 005 (M1)
- **Process step:** 2.12d
- **Goals affected:** G1, G3
- **User stories:** 1–4, 13–16

## What to build
Every choice screen between fights says what it is and why it came up now, in the comic style: "Level 4: pick a talent", "Mission cleared: pick a reward", "Boss down: loot", "The Fence: spend your credits", "Safehouse: rest and rethink". Every item, wherever it appears (rewards, the Fence, the debrief, the character sheet), shows one tooltip on mouse-over. The tooltip has the item's stats and trick, and the change against what the agent wears in that slot: gains in green, losses in red, "empty slot" when there's nothing. The screens' item lists become cards, with details on mouse-over instead of written out in full.

## Acceptance criteria
- [ ] One item comparison returns the per-stat difference against the equipped item (or an empty slot) and names the trick (test)
- [ ] Every choice screen has a header naming what it is and why now (test per screen)
- [ ] The same tooltip shows on items in rewards, the Fence and the debrief
- [ ] Captured frames of each screen checked by eye by Claude, then by the creator

## Comments
