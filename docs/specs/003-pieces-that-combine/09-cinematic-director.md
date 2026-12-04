Status: ready-for-agent
Blocked by: 02

# 09: The cinematic director and credit for every agent

- **Spec:** 003 (M1)
- **Process step:** 2.12b
- **Goals affected:** G1, G2
- **User stories:** 30–38

## What to build
A view-layer director turns fight events into short cinematic beats (1–2 s real time) for combo kills, signature hits, clutch saves (a heal or shield landing while an agent is below 10% health) and boss kills: slow motion, letterbox bars, a push-in and a comic panel with the agents involved (setup and payoff side by side for combos), a flash in the agent's accent colour, no text popup. One ordinary beat per 8 seconds of fight time at most; special beats (a two-agent combo kill, a signature kill, a boss kill) break through, never closer than 3 seconds. Replaces 0035's captions and held frames for these moments. The fight report gains each agent's best moment, shown with portraits on the after-action panel.

## Acceptance criteria
- [ ] Unit tests: the director picks the right beats, holds the cooldown, lets special beats through and never closer than 3 s
- [ ] Beats show no text popup
- [ ] A combo beat shows both agents
- [ ] The after-action panel shows each agent's best moment
- [ ] Spec 002 guard rails still pass; watching time in beats is reported

## Comments
