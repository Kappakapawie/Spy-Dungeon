Status: done
Blocked by: None

# 01: Per-caster effects and never doing nothing

- **Spec:** 003 (M1)
- **Process step:** 2.12b
- **Goals affected:** G1, G3
- **User stories:** 13–16

## What to build
Effects an agent applies are kept per caster: two agents with the same poison (or any same-skill effect) both have theirs on the target, and reapplying your own refreshes it. Enemy effects on agents keep their current rules. A skill is never cast when it would do nothing (its effect can't land, its target is gone or immune), and there is still no miss chance. The fight log and frames show each caster's copy.

## Acceptance criteria
- [x] Two agents using the same damage-over-time skill both tick on one target (scenario test)
- [x] Reapplying your own effect refreshes its duration instead of adding a second copy
- [x] Two casters' damage-taken debuffs both apply
- [x] No agent skill is cast with no effect (tested over a run of fights)
- [x] Enemy effects behave as before (existing tests pass)

## Comments

**2026-12-04 (session 10), done.**

- **Per caster:** an effect an agent applies only replaces that agent's own copy, so two agents' poisons, exposes or buffs all stay and all count (two 1.5x exposes make 2.25x). Enemies' effects on agents still share one copy, as before. "Don't re-apply what's already up" and the "missing effect" rule now look at the agent's own copy.
- **Never doing nothing:** agents no longer fire a heal when nobody in reach is hurt, a mana restore at full mana, a threat drop with no threat, a self-centred blast with nobody around, or a mana tap at full mana. A cast whose target falls switches to the next enemy in reach; with nobody left, the agent stops the cast and keeps its cost and cooldown. Anything an agent still fires for nothing emits a `no_effect` event, and a test over 12 fights (three Confessor runs) finds none in 1664 casts.
- **Misses:** still none.
- One older test drank a potion at full health with an "always" rule; it now starts the agent at half health, since a potion at full health would do nothing.

Measured: guard rails pass (18 runs, 8 won, a loss before operation 3 in 10 of 18, 12.1 minutes on average, trash 12.7 s). The early-loss rail now passes by one run, because agents waste less; later tickets that add power should watch it.

