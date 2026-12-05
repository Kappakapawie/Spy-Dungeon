Status: done
Blocked by: None

# 01: Screen headers and the item comparison tooltip

- **Spec:** 005 (M1)
- **Process step:** 2.12d
- **Goals affected:** G1, G3
- **User stories:** 1–4, 13–16

## What to build
Every choice screen between fights says what it is and why it came up now, in the comic style: "Level 4: pick a talent", "Mission cleared: pick a reward", "Boss down: loot", "The Fence: spend your credits", "Safehouse: rest and rethink". Every item, wherever it appears (rewards, the Fence, the debrief, the character sheet), shows one tooltip on mouse-over. The tooltip has the item's stats and trick, and the change against what the agent wears in that slot: gains in green, losses in red, "empty slot" when there's nothing. The screens' item lists become cards, with details on mouse-over instead of written out in full.

## Acceptance criteria
- [x] One item comparison returns the per-stat difference against the equipped item (or an empty slot) and names the trick (test)
- [x] Every choice screen has a header naming what it is and why now (test per screen)
- [x] The same tooltip shows on items in rewards, the Fence and the debrief
- [x] Captured frames of each screen checked by eye by Claude, then by the creator

## Comments

**Built (2026-12-05), awaiting the creator's sign-off on the frames.** `Items.compare(item, worn)` gives each stat's change (weapon damage counts as a stat, and stats only the worn item had count as losses), the trick, and the trick that would be lost. `ItemTooltip` draws it: gains in green, losses in red, "Against an empty slot" when nothing is worn. `ItemCard` is an item as a card, with a rarity strip, slot, and a green or red upgrade marker, and that tooltip on mouse-over. It is used for gear rewards, Fence stock and the bag, and debrief loot. `ScreenHeader` is the comic caption box plus a "why now" strip, on the level-up, reward (Mission / Elite), debrief (boss loot, Safehouse, rules, test fight) and Fence screens. Each panel's `header()` returns the title and the reason. 10 new tests (`test_item_compare.gd`, `test_screen_headers.gd`); 402 pass. Claude checked the frames of all six screens by eye.

**Signed off by the creator, 2026-12-05.**
