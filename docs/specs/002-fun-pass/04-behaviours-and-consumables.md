Status: ready-for-agent
Blocked by: 03

# 04: Behaviours and consumables are the build

- **Spec:** 002 (M1)
- **Process step:** 2.12a
- **Goals affected:** G1, G3
- **User stories:** 25–30

## What to build
New rule conditions (for example an ally targeted by a caster, the boss below 30%, being the boss's target) and tactics (use a consumable, switch to the enemy healer, step back) drop as rewards and are added to the agent's pool for the run. Consumables (health potion, mana tonic, smoke pellet) fill a few slots, are used through rules and are spent when used; the Fence sells them. After each fight a rule summary says which rules fired and what they did.

## Acceptance criteria
- [ ] A rule like "drink a potion below 30% health" uses a potion at the right moment, and the potion is spent
- [ ] An agent with a potion rule survives a hit that downs the same agent without it
- [ ] New conditions and tactics can be offered as rewards and then used in the rule editor
- [ ] Consumables can be bought at a Fence and offered as rewards
- [ ] After each fight the player sees which rules fired and what they did (healing, damage, saves)
- [ ] Rules unused in a fight are listed as never fired

## Comments
