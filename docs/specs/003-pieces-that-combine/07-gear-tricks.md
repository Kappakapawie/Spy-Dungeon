Status: done
Blocked by: 03, 05

# 07: Gear tricks and boss-loot tricks

- **Spec:** 003 (M1)
- **Process step:** 2.12b
- **Goals affected:** G1, G3
- **User stories:** 23, 27, 28

## What to build
World gear keeps its rolled stats. Classified and Top Secret items roll one trick from a pool keyed to slot and class: a trigger, a timing change (timed skills come round faster, an opener fires twice), an extra opening or a skill change. Boss loot bonuses become fixed tricks. Item cards, the Fence and rewards show the trick and why it suits the build.

## Acceptance criteria
- [x] Classified and Top Secret items always carry a trick; Standard and Field don't
- [x] Every boss loot item has a trick, not a small percentage
- [x] At least one timing trick and one opening trick exist
- [x] Item cards and reward reasons show the trick
- [x] Tricks survive a save and load

## Comments

### Research and maths (Claude, 2026-12-04)
- **Hades' Daedalus Hammer** changes how a weapon works (a combo's last hit strikes twice, specials bounce to more foes), and players rate a Hammer that reworks a move above a flat damage boost ([Maxroll: Daedalus Hammer upgrades](https://maxroll.gg/hades-2/guides/hades-2-daedalus-hammer-upgrades)). Our tricks are of that kind: double tap, first-hit openings, longer openings.
- **Diablo III / IV legendary powers:** Diablo III gave over 50 legendaries custom effects so each had an identity and rarity matched power ([Diablo III blog](https://us.diablo3.com/en/blog/16646432)); Diablo IV then said a legendary power should be one part of an item's power, not dwarf its affixes ([Diablo IV quarterly update](https://news.blizzard.com/en-us/article/23230076/iv)). So a trick counts as 30% of the item's stat score when the AI and reward screen rate it, and its stats stay as rolled.
- **Pool (11):** timing (quick timer: timed skills every x0.7; double tap: first skill of a fight fires twice), opening (first hit on each enemy leaves Off balance / Marked / Doused / Blinded, by slot), skill change (openings last x1.5; exploits hit x1.25 on their opening), trigger (exploits refund their cost; cashing in heals 8% of health; a 25% health shield the first time you drop below 30%, once a fight). Each slot has at least one trick for every class; Quick timer only rolls for classes with a timed skill. Asleep is left out of first-hit tricks because sleeping every enemy at the start of a fight would rule them all.
- **Boss loot:** all 30 items swap their +2-14% bonuses for fixed tricks, ten of them skill changes no world item can roll (Kick leaves Off balance or Marked, Taunt leaves Blinded or Off balance, Take Down leaves Marked).
- **Heat:** tricks made runs easier (10 of 18 won, 8 early losses). Sweep: damage 1.0 with health 0.15 gave 9 early losses; health 0.2 with damage 1.0 gave 12 but cut the Syndicate Head to 41 s (pace floor 45 s); health 0.2 with damage 0.9 gives exactly 10 early losses, 8 wins, the Syndicate Head 46 s, 0.90 unlocks a run. Set that (decision 0052). The rail now has no margin; see the backlog.
- 275 tests pass, headless.
