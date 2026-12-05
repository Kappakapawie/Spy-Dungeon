Status: ready-for-agent
Blocked by: None

# 05: Talent trees

- **Spec:** 005 (M1)
- **Process step:** 2.12d
- **Goals affected:** G1, G3
- **User stories:** 17–22

## What to build
Level-up talents become WoW-style trees: the class's three trees side by side as icons, tier by tier, with the capstone at the bottom. Locked tiers are greyed out with how many more points in that tree unlock them; taken talents stay lit; a mouse-over shows what the talent changes about a skill. Clicking an available talent spends a point. It reads the existing talent data and the existing rule for which talents can be taken; no talent changes.

## Acceptance criteria
- [ ] Only talents the existing rule allows can be clicked; clicking spends a point and lights the talent (test)
- [ ] Each locked tier shows the points still needed in its tree (test)
- [ ] All nine classes' trees lay out without overlap at 1920×1080 and 1440×810
- [ ] Captured frames of two classes' trees checked by eye

## Comments
