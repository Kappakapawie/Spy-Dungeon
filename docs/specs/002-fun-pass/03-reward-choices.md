Status: done
Blocked by: 02

# 03: Rewards are choices

- **Spec:** 002 (M1)
- **Process step:** 2.12a
- **Goals affected:** G3
- **User stories:** 19–24, 46

## What to build
After a fight node the player picks one of three rewards: gear, a skill or credits (behaviours and consumables join in ticket 04). Offers are seeded and weighted toward what suits the agent's class, role and rules, with a one-line reason ("fits your Taunt rule"). Elites offer better rewards. AI teammates take their own rewards using the autopilot's logic.

## Acceptance criteria
- [x] After a Mission or Elite the player is offered three rewards and takes one
- [x] The same seed gives the same offers
- [x] Offers lean toward the agent's class and role (a tank is offered tank gear and skills more often)
- [x] Each offer shows why it suits the agent
- [x] Elite offers are better (rarer gear, or four choices)
- [x] AI teammates take a reward after each fight node

## Comments

**2026-12-03 (session 10), done.**

Research before the numbers:
- Slay the Spire: three card choices after every fight, always cards of your own class; rare chance 3% after a normal fight, 10% after an elite, 100% after a boss ([wiki: Card Rewards](https://slay-the-spire.fandom.com/wiki/Card_Rewards), [wiki: Cards](https://slaythespire.wiki.gg/wiki/Cards)).
- Hades: three boons per god, each a trade-off against your weapon, with rarity as a separate axis ([boon rarity](https://www.dbltap.com/posts/hades-boon-rarity-guide-to-standard-and-special-boons-01ek30qqebzt), [boons and gods](https://maxroll.gg/hades-2/guides/hades-2-boons-and-gods-guide)). Three is enough for a real trade-off and quick to read (G3: keep decisions quick and focused).

Theorycraft:
- One of each kind (gear, skill, credits) makes the choice "what does my agent need now", which is story 20, rather than "which of three similar items".
- Leaning: gear is the best of three rolls by the class's stat weights (offered gear scores well over 1.2x a random roll per rarity point); skills weigh 3x when they fit the role, 1.5x for interrupts and stuns, 2x when a rule already uses them. A tank is offered tank skills well over 1.5x as often as the same class as damage.
- Credits on offer are 40 (70 after an Elite), the price of a standard Fence item, so money is a real alternative to the gear.
- Elites: four offers and rarity weights 0/65/30/5 instead of 60/30/9/1, with classified gear about 3x likelier, as in Slay the Spire's 3% to 10%.
- Drops: at 40% a kill, a three-enemy pack dropped 1.2 items a fight and rewards would drown in loot. At 15% it is about 0.45 a fight, about one item a Mission next to the chosen reward.

Notes:
- Bosses keep their loot tables instead of a choice.
- With rewards the autopilot gets stronger: no run died within 40 fights in the probe (2-4 of 6 did before). Balance stays postponed (0036). Ticket 05 ends the run after operation 3, and ticket 07's guard rails will watch death rates.
- Checked headless only: the reward screen is tested through its nodes, not by eye (the creator asked for no game windows during tests).
