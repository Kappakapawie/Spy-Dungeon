Status: ready-for-agent
Blocked by: 02

# 03: Rewards are choices

- **Spec:** 002 (M1)
- **Process step:** 2.12a
- **Goals affected:** G3
- **User stories:** 19–24, 46

## What to build
After a fight node the player picks one of three rewards: gear, a skill or credits (behaviours and consumables join in ticket 04). Offers are seeded and weighted toward what suits the agent's class, role and rules, with a one-line reason ("fits your Taunt rule"). Elites offer better rewards. AI teammates take their own rewards using the autopilot's logic.

## Acceptance criteria
- [ ] After a Mission or Elite the player is offered three rewards and takes one
- [ ] The same seed gives the same offers
- [ ] Offers lean toward the agent's class and role (a tank is offered tank gear and skills more often)
- [ ] Each offer shows why it suits the agent
- [ ] Elite offers are better (rarer gear, or four choices)
- [ ] AI teammates take a reward after each fight node

## Comments
