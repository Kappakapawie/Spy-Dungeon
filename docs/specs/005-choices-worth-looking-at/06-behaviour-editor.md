Status: ready-for-agent
Blocked by: None

# 06: The behaviour editor: sentences, drag and drop, the bin

- **Spec:** 005 (M1)
- **Process step:** 2.12d
- **Goals affected:** G1, G3
- **User stories:** 28–32

## What to build
Each rule in the behaviour editor reads as one sentence built from its condition and tactic ("When an ally drops below 40% → Flash Patch on them"), numbered by priority with the top rule first. Rules are dragged up or down to reorder and dropped on a bin to remove; the up, down and remove buttons go. Empty rule slots show as places to drop a new rule. The existing operations to add, move, remove and set a rule stay underneath.

## Acceptance criteria
- [ ] Dropping a rule at a position moves it there; dropping it on the bin removes it; the agent's rules match the editor (test)
- [ ] Every condition and tactic produces a readable sentence (test over all of them)
- [ ] No up, down or remove buttons remain
- [ ] Captured frames of the editor checked by eye

## Comments
