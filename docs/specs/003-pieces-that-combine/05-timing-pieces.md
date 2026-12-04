Status: ready-for-agent
Blocked by: 02

# 05: Timed skills and timing behaviours

- **Spec:** 003 (M1)
- **Process step:** 2.12b
- **Goals affected:** G3
- **User stories:** 21–24

## What to build
A new kind of skill fires on its own every N seconds without the global cooldown ("Inner Rage"). New rule conditions: "at the start of a fight", "an opening just landed" and "I just exploited an opening". An "Opening move" behaviour, earned as a reward and added to the unlock track, fires every timed skill at the start of a fight. Some classes get timed skills in their pools.

## Acceptance criteria
- [ ] A timed skill fires every N seconds on its own (scenario test)
- [ ] Opening move fires all timed skills at time zero
- [ ] The three new conditions work in rules and the editor
- [ ] Opening move is offered as a reward and is on the unlock track
- [ ] At least three classes have a timed skill

## Comments
