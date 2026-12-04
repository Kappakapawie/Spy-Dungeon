Status: ready-for-agent
Blocked by: 03, 05

# 07: Gear tricks and boss-loot tricks

- **Spec:** 003 (M1)
- **Process step:** 2.12b
- **Goals affected:** G1, G3
- **User stories:** 23, 27, 28

## What to build
World gear keeps its rolled stats. Classified and Top Secret items roll one trick from a pool keyed to slot and class: a trigger, a timing change (timed skills come round faster, an opener fires twice), an extra opening or a skill change. Boss loot bonuses become fixed tricks. Item cards, the Fence and rewards show the trick and why it suits the build.

## Acceptance criteria
- [ ] Classified and Top Secret items always carry a trick; Standard and Field don't
- [ ] Every boss loot item has a trick, not a small percentage
- [ ] At least one timing trick and one opening trick exist
- [ ] Item cards and reward reasons show the trick
- [ ] Tricks survive a save and load

## Comments
