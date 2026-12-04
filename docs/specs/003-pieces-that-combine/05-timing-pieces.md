Status: done
Blocked by: 02

# 05: Timed skills and timing behaviours

- **Spec:** 003 (M1)
- **Process step:** 2.12b
- **Goals affected:** G3
- **User stories:** 21–24

## What to build
A new kind of skill fires on its own every N seconds without the global cooldown ("Inner Rage"). New rule conditions: "at the start of a fight", "an opening just landed" and "I just exploited an opening". An "Opening move" behaviour, earned as a reward and added to the unlock track, fires every timed skill at the start of a fight. Some classes get timed skills in their pools.

## Acceptance criteria
- [x] A timed skill fires every N seconds on its own (scenario test)
- [x] Opening move fires all timed skills at time zero
- [x] The three new conditions work in rules and the editor
- [x] Opening move is offered as a reward and is on the unlock track
- [x] At least three classes have a timed skill

## Comments

### Research and maths (Claude, 2026-12-04)
- **Timed skills:** Vampire Survivors' weapons all fire on their own timers, and cooldown reduction makes them come round faster (Garlic ticks faster with it), which is the gear hook for ticket 07 ([Steam discussion](https://steamcommunity.com/app/1794680/discussions/0/3194745319522730122)).
- **Opening move:** Slay the Spire's start-of-combat relics, such as Bag of Marbles (1 Vulnerable on every enemy at the start of each combat, a Common relic) ([Slay the Spire wiki: Relics](https://slay-the-spire.fandom.com/wiki/Relics)). Ours fires every timed skill at time zero, so a 12 s trash fight gets its timed skills in before it ends.
- **Numbers:** a timed skill takes one of six slots, so it is worth about what a cooldown skill adds over the filler. Enforcer: Revenge adds (80 - 45) / 5 s = 7 a second; Inner Rage is 90 every 10 s = 9 a second plus Off balance for Execute. Chemist: Leaky Canister is 80 every 12 s plus Doused. Confessor: Litany heals 200 every 12 s (Mend 260), and waits until someone is hurt. Off the global cooldown they add, not replace.
- **Swaps:** each class still has 10 learnable skills; Shield Block, Evaporate and Desperate Prayer left the lists (no talent or rule uses them) and stay in the kits. Inner Rage lowered the Enforcer's median hit from 105 to 90, so Wrecking Ball went from 370 to 340 to stay at 3.8x.
- **Conditions:** "at the start of a fight" holds once in the first 5 s; "an opening just landed" and "I just cashed in an opening" hold for 2 s (longer than the 1.5 s global cooldown) and react once to each opening or combo.
- **Guard rails:** unchanged (12 of 18 lose an agent early, 7 win), since the harness builds rarely take a timed skill. 261 tests pass.
