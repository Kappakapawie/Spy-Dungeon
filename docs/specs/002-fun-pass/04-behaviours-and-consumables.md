Status: done
Blocked by: 03

# 04: Behaviours and consumables are the build

- **Spec:** 002 (M1)
- **Process step:** 2.12a
- **Goals affected:** G1, G3
- **User stories:** 25–30

## What to build
New rule conditions (for example an ally targeted by a caster, the boss below 30%, being the boss's target) and tactics (use a consumable, switch to the enemy healer, step back) drop as rewards and are added to the agent's pool for the run. Consumables (health potion, mana tonic, smoke pellet) fill a few slots, are used through rules and are spent when used; the Fence sells them. After each fight a rule summary says which rules fired and what they did.

## Acceptance criteria
- [x] A rule like "drink a potion below 30% health" uses a potion at the right moment, and the potion is spent
- [x] An agent with a potion rule survives a hit that downs the same agent without it
- [x] New conditions and tactics can be offered as rewards and then used in the rule editor
- [x] Consumables can be bought at a Fence and offered as rewards
- [x] After each fight the player sees which rules fired and what they did (healing, damage, saves)
- [x] Rules unused in a fight are listed as never fired

## Comments

**2026-12-04 (session 10), done.**

Research before the numbers:
- Final Fantasy XII's gambits are the closest match to our rules: "Ally: HP < 30% → Potion" and "Ally: KO → Phoenix Down" are the standard setup, and new gambit conditions are bought or found during the game, so the vocabulary grows as you play ([StrategyWiki: Gambits](https://strategywiki.org/wiki/Final_Fantasy_XII/Gambits), [Prima: Gambits](https://primagames.com/eguides/final-fantasy-xii-the-zodiac-age-eguide/gambits), [Steam tip on the 30% gambit](https://steamcommunity.com/app/595520/discussions/0/1727575977592270263)).
- Dragon Age: Origins tactics: players put "Self: Health < 25% → health poultice" in the top slot; guides suggest 25% or 50% ([altered gamer](https://www.alteredgamer.com/dragon-age-origins/72614-doa-tactics-healing), [Prima: tactics](https://primagames.com/eguides/dragon-age-origins-awakening-eguide/essentials/the-party/tactics), [Steam](https://steamcommunity.com/app/47810/discussions/0/2299597907736626835)).
- Slay the Spire potions: three slots, a 40% drop chance after a fight (down 10% after a drop, up 10% after none), shop prices 50/75/100 by rarity ([wiki: Potion](https://slaythespire.wiki.gg/wiki/Potion), [wiki: Shop](https://slaythespire.wiki.gg/wiki/Shop)).

Theorycraft and choices:
- **Slots:** 3 consumables, as in Slay the Spire. Enough for a plan (a potion and a pellet), small enough that the Fence and rewards stay interesting.
- **Health Potion, 35% of max health:** between World of Warcraft's potions (about a third of a level-capped character's health) and Diablo III's 60%. In the duel test (1000 health, taking 200 a second, killing a 1100-health enemy in six swings), 35% turns a loss in the fifth second into a win with 150 health left. Default rule: below 30%, the threshold FFXII and DA:O players use.
- **Mana Tonic, 40% of mana**, only offered to mana users; its rule fires below 20% mana (needed a new basic condition, "My mana or energy below").
- **Smoke Pellet, drops 90% threat**, never offered to tanks; rule below 50% health.
- **Cooldown:** 10 s per kind, off the global cooldown. WoW's shared potion cooldown is minutes long, but our fights are 10-90 s, and the cooldown only stops two potions being drunk in one burst.
- **Prices:** Slay the Spire prices a common potion like a common card (50) and an uncommon one at 75. Our standard item is 40, so Potion and Tonic 40, Pellet 60. A trash fight pays 15, so a potion costs about three fights.
- **Rewards:** the second offer is now a skill or a behaviour (half each when both are left), and the third is a consumable 40% of the time when a slot is free (Slay the Spire's drop chance), otherwise credits. Behaviours that suit the role are 3x likelier, like skills.
- **Behaviours earned:** conditions "The boss's health below", "An enemy is attacking me" (the general form of "I am the boss's target") and "An enemy is casting at an ally"; tactics "Switch to their healer" and "Guard our healer" (focus the enemy attacking our healer). "Step back" was left out: the movement code would undo it the next tick. All the basic conditions stay known; ticket 06 can move some to the unlock track.
- **Ready rules:** a consumable or tactic comes with its rule at the top. With no free slot it replaces the lowest plain "always" rule (that skill is still used when ready, because unruled skills fall back to the rotation); a healer's rules have none, so nothing is replaced. Taking a behaviour or consumable opens the rule editor; the map now has a "Rules and consumables" button.
- **Rule summary:** every fight report lists each rule: how often it fired, damage, healing, saves (a heal landing below 30% health) and interrupts, or "never fired". The short card shows one line, the full report every rule, and the map the totals for the last node.
- **Teammates** take behaviours but not consumables (they're rebuilt each fight from their rewards, so spent potions would come back).

Measured: 181 tests pass headless. The 40-fight run probe is unchanged (0 of 6 die, 6.3 operations): the autopilot takes gear and skills first. Balance stays postponed (0036).
