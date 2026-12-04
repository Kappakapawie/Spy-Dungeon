Status: ready-for-agent
Blocked by: None

# 01: Per-caster effects and never doing nothing

- **Spec:** 003 (M1)
- **Process step:** 2.12b
- **Goals affected:** G1, G3
- **User stories:** 13–16

## What to build
Effects an agent applies are kept per caster: two agents with the same poison (or any same-skill effect) both have theirs on the target, and reapplying your own refreshes it. Enemy effects on agents keep their current rules. A skill is never cast when it would do nothing (its effect can't land, its target is gone or immune), and there is still no miss chance. The fight log and frames show each caster's copy.

## Acceptance criteria
- [ ] Two agents using the same damage-over-time skill both tick on one target (scenario test)
- [ ] Reapplying your own effect refreshes its duration instead of adding a second copy
- [ ] Two casters' damage-taken debuffs both apply
- [ ] No agent skill is cast with no effect (tested over a run of fights)
- [ ] Enemy effects behave as before (existing tests pass)

## Comments
