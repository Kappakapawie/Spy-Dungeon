Status: ready-for-agent
Blocked by: None

# 02: The skill bar, between fights and in the fight

- **Spec:** 005 (M1)
- **Process step:** 2.12d
- **Goals affected:** G1, G3
- **User stories:** 23–27, 33–35

## What to build
The player's slotted skills become an action bar of icons (placeholder symbol and colour per skill until the creator draws them; signature skills framed differently). Between fights, known skills sit beside the bar: drag one onto the bar to slot it, drag it off to unslot it, and a new skill on a full bar replaces the one it's dropped on. A skill's tooltip shows what it does, its cooldown and the openings it sets or cashes in. In the fight the same bar sits at the bottom of the screen: an icon flashes when the agent uses it, its cooldown sweeps back, and the rule that fired it shows briefly over the bar. The bar replaces the "Rule N" captions over the agent.

## Acceptance criteria
- [ ] Dragging onto a full bar replaces the target skill; dragging off unslots; the agent's slotted skills match the bar (test)
- [ ] In a real fight, a used skill shows as used with its cooldown, and the rule that fired it is the one in the event (test)
- [ ] The bar gives way during a cinematic beat, like the team frames
- [ ] Captured frames of the bar between fights and mid-fight checked by eye

## Comments
