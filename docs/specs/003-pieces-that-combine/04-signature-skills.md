Status: done
Blocked by: 03

# 04: Signature skills

- **Spec:** 003 (M1)
- **Process step:** 2.12b
- **Goals affected:** G1
- **User stories:** 17, 18

## What to build
Each class gets one or two signature skills, marked in the kit, hitting three to four times the class's median damage skill (or the healing or shield equivalent), paid for with a cooldown of 45–90 seconds, a cast or an opening. They come through skill offers from mid levels or as rare rewards. Research first, cited in the comments.

## Acceptance criteria
- [x] Data test: every class has one or two signature skills
- [x] Each signature lands for three to four times the class median in a scenario test
- [x] Each signature has a long cooldown, a cast or an opening requirement
- [x] Signatures appear in offers from mid levels and as rare rewards

## Comments

### Research and maths (Claude, 2026-12-04)
- **League of Legends** calls its ultimate a "signature ability": high-potency, game-changing effects held back by a long cooldown, unlocked at level 6 of 18 ([LoL wiki: Ultimate](https://wiki.leagueoflegends.com/en-us/Ultimate)). Ours unlock at level 6 of 10, a little later in the run because a run is short and the first five levels teach the kit.
- **The creator:** "1000 among 250s", about four times the usual hit. Signatures sit at about 3.5x the class's median damage, heal or shield skill (enforcer 105 to Wrecking Ball 370; chemist 210 to Thermobaric Charge 735; confessor heal 240 to Miracle 840; diplomat heal 270 to Safe Conduct's 945 shield; chameleon healer 450 to Tranquil Grove 1575, damage 50 to Wild Pounce 200).
- **Paid for:** 60-90 s cooldowns (about one use a boss fight, two in a long one), and casts of 2-3 s on the biggest (Thermobaric Charge, Exposé, Miracle, Field Hospital, Tranquil Grove) so interrupts and openings matter. Kill Shot exploits Marked (2x), Wrecking Ball leaves Off balance and Wild Pounce leaves Blinded, so signatures also combine.
- **Offers:** from level 6 every level-up offer carries one unlearned signature next to an ordinary skill. As rewards: 8% of skill rewards, 20% after an Elite, after Slay the Spire's rare card (3% after a fight, 10% after an elite); higher because a run sees far fewer skill rewards than Slay the Spire sees card rewards. Measured: 7% of skill rewards over 300 seeds.
- **Heat:** teams got stronger again (10 of 18 harness runs won, 7 early losses, breaking the rail). Swept Heat damage: 0.9 gives 11 early losses, 7 wins, the Syndicate Head 45.8 s and 0.64 unlocks a run; 1.0 cut the Syndicate Head to 42 s (under the 45 s pace) and unlocks to 0.37. Set 0.9 (decision 0050). The Syndicate Head is now near the pace floor; watch it.
