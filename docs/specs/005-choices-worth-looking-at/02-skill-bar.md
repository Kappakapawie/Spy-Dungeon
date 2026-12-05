Status: done
Blocked by: None

# 02: The skill bar, between fights and in the fight

- **Spec:** 005 (M1)
- **Process step:** 2.12d
- **Goals affected:** G1, G3
- **User stories:** 23–27, 33–35

## What to build
The player's slotted skills become an action bar of icons (placeholder symbol and colour per skill until the creator draws them; signature skills framed differently). Between fights, known skills sit beside the bar: drag one onto the bar to slot it, drag it off to unslot it, and a new skill on a full bar replaces the one it's dropped on. A skill's tooltip shows what it does, its cooldown and the openings it sets or cashes in. In the fight the same bar sits at the bottom of the screen: an icon flashes when the agent uses it, its cooldown sweeps back, and the rule that fired it shows briefly over the bar. The bar replaces the "Rule N" captions over the agent.

## Acceptance criteria
- [x] Dragging onto a full bar replaces the target skill; dragging off unslots; the agent's slotted skills match the bar (test)
- [x] In a real fight, a used skill shows as used with its cooldown, and the rule that fired it is the one in the event (test)
- [x] The bar gives way during a cinematic beat, like the team frames
- [x] Captured frames of the bar between fights and mid-fight checked by eye

## Comments

**Built (2026-12-05).** `SkillBar` (`src/view/skill_bar.gd`) is one control in two places. Editable, it replaces the checkboxes on the level-up panel and also sits on the debrief above the behaviour rules, so slotting is there between every fight. Placeholder icons are two letters with a colour by kind (damage, control, healing, poison, buff, debuff, trick), and signatures get a gold frame. A skill dragged off the bar and let go anywhere unslots. `AgentProgress.slot_at` puts a skill where it was dropped. In the fight the bar sits at the bottom centre and shows the rule over the skill it used; the "Rule N" captions over the agent are gone. 8 new tests (`tests/unit/test_skill_bar.gd`); 392 pass.
