Status: done
Blocked by: 02

# 03: Kit rework: setups, exploits and big, short effects

- **Spec:** 003 (M1)
- **Process step:** 2.12b
- **Goals affected:** G1, G3
- **User stories:** 5, 6, 8, 19, 20

## What to build
Every class kit gets setups and exploits so each opening has setups in at least two classes covering at least two roles and exploits in at least two classes, and every class has at least one of each. The 13 skills with a 15% or smaller buff or debuff become bigger and shorter, or become setups or exploits. Each healer gets at least one big single heal. Skill and reward offers say which openings a piece sets up or exploits. Research first: comparable games' crowd control and combo numbers, cited in the comments.

## Acceptance criteria
- [x] Data test: every opening has setups in two classes and two roles, and exploits in two classes
- [x] Data test: every class has a setup and an exploit
- [x] Data test: no buff or debuff of 15% or less remains
- [x] Every healer has a big single heal
- [x] Offers name the openings a skill sets up or exploits
- [x] Spec 002 guard rails still pass

## Comments

**2026-12-04 (session 10), done.**

Research before the numbers:
- WoW's Shatter combo: Ice Lance, a cheap instant spell, does three times its damage to a frozen target, so a mage freezes first and cashes in after ([Icy Veins: TBC Classic Frost Mage](https://www.icy-veins.com/tbc-classic/frost-mage-dps-pve-spell-summary)). Later expansions went to 3x and 4x ([Wowpedia: Ice Lance](https://breezewiki.discard.no/wowpedia/wiki/Ice_Lance)). So our exploit pay-off is 3x on cheap or quick skills (Mind Spike, Steady Shot), 2x on normal hits, 2.5x on long casts (Incendiary, Lightning Coil, Ruin) and 1.5x on the Infiltrator's Take Down, whose setups already multiply it.
- Divinity: Original Sin 2's oil and fire ([gamepressure](https://www.gamepressure.com/originalsinii/environmental-effects-and-combinations/zea274)) is the model for Doused, set by petrol and cashed in by fire or sparks.

The openings by class (setup / exploit):
- **Doused:** Chemist's Napalm and the Quartermaster's new Fuel Spray / Chemist's Incendiary 2.5x, Quartermaster's Lightning Coil 2.5x.
- **Blinded:** Chemist's Flash Bang and the Enforcer's new Pocket Sand (the tank can blind, as the creator asked) / Infiltrator's Backstab 2x, Chameleon's Shred 2x.
- **Off balance:** Enforcer's Thunderclap, Diplomat's Hammer of Justice, Infiltrator's Kidney Shot, Chameleon's Bash / Enforcer's Execute 2x, Infiltrator's Take Down 1.5x, Diplomat's Judgement 2x.
- **Marked:** Tracker's Hunter's Mark, Blackmailer's Curse of Exposure, Infiltrator's Expose Weakness, Confessor's Interrogate / Tracker's Aimed Shot 2x, Infiltrator's Hemorrhage 2x, Blackmailer's Dirty Secret 2x, Confessor's Mind Spike 3x.
- **Asleep:** Chemist's Sedative Dart and the Confessor's new Truth Serum / Tracker's Steady Shot 3x, Blackmailer's Ruin 2.5x.

Every opening has setups in at least two classes whose default roles differ, and exploits in at least two classes; every class has both (data tests).

Big and short: the 14 buffs and debuffs of 15% or less (counting Hemorrhage's 5%) became 25-40% for 6-10 seconds with cooldowns, so their average effect stays about the same but you can see them work, or became setups (Hunter's Mark, Curse of Exposure) or an exploit (Hemorrhage). Healers got a big single heal: the Confessor's Last Rites (900), the Quartermaster's Adrenal Shot (800) and the Chameleon's Healing Touch (420 to 750); the Diplomat already had Lay on Hands.

The new skills replace weaker learnables so each class still has ten: Pocket Sand replaces Rend, Last Rites replaces Flash Patch, Truth Serum replaces Panic, Adrenal Shot replaces Quick Fix, Fuel Spray replaces Shock Baton. The old skills stay in the kits for later. Skill descriptions name their openings automatically ("Leaves it Doused.", "On a Marked enemy: 2x damage."), so the level-up screen and rewards show them.

Reality against the spec: combos made teams stronger, so the early-loss guard rail failed (9 of 18). Heat damage went from 30% to 50% a level (decision 0048): 12 of 18 runs now lose an agent before operation 3, 7 of 18 win, deaths are in operations 1 and 2, 11.4 minutes on average, trash 12.6 s.

Found on the way, for ticket 08: default rules end in "always use X" on a skill with no cooldown, so a learned skill that isn't in a rule is never used. The cross-class combo test gives the Enforcer a Thunderclap rule for that reason.

