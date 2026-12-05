Status: done
Blocked by: 02

# 09: The cinematic director and credit for every agent

- **Spec:** 003 (M1)
- **Process step:** 2.12b
- **Goals affected:** G1, G2
- **User stories:** 30–38

## What to build
A view-layer director turns fight events into short cinematic beats (1–2 s real time) for combo kills, signature hits, clutch saves (a heal or shield landing while an agent is below 10% health) and boss kills: slow motion, letterbox bars, a push-in and a comic panel with the agents involved (setup and payoff side by side for combos), a flash in the agent's accent colour, no text popup. One ordinary beat per 8 seconds of fight time at most; special beats (a two-agent combo kill, a signature kill, a boss kill) break through, never closer than 3 seconds. Replaces 0035's captions and held frames for these moments. The fight report gains each agent's best moment, shown with portraits on the after-action panel.

## Acceptance criteria
- [x] Unit tests: the director picks the right beats, holds the cooldown, lets special beats through and never closer than 3 s
- [x] Beats show no text popup
- [x] A combo beat shows both agents
- [x] The after-action panel shows each agent's best moment
- [x] Spec 002 guard rails still pass; watching time in beats is reported

## Comments

- **Research (Claude, 2026-12-05):** kill cams make a moment land but break the flow; Sniper Elite 5 lets players set how often they show (spec 003's sources), and Fallout players' most common kill-cam mods shorten the slow motion, raise its speed (0.05 to 0.10) and add a cooldown or trigger odds (https://www.nexusmods.com/fallout4/mods/71381 and similar). Burnout's takedown cam flicks to slow motion and straight back. So beats are short (1.2 s, 1.8 s special), slow the fight to a fifth rather than stopping it, and are rationed (8 s ordinary, 3 s special).
- **Built:** `CinematicDirector` (src/view) reads events only and returns beats: combo kills (special if two agents), signature hits and kills, clutch saves (a heal or shield on someone below 10%), boss kills; a bigger moment within half a second upgrades the beat. The fight view slows the fight, closes letterbox bars, pushes in on the target, flashes the agent accent and draws a comic panel with the agents' silhouettes and class glyphs (setup, then payoff), with captions and held frames hidden while it plays. `effect_applied` events now say whether the effect is a shield or disables, and the target's health. `FightReport.best_moments` credits each agent's best moment; the after-action panel shows them with small comic portraits. Checked by eye in a captured frame (a save beat: healer then tank, no caption).
- **Harness:** beats count in watching time: 1.7 a fight, 12.6% of watching time, trash 13.7 s. That pushed Ace of Spies to 93.5 s (rail 90 s); his health multiplier went 2.7 to 2.5 (89.2 s, 0/4) then 2.3 (85.7 s, 1/4 won). Guard rails: 12 of 18 runs lose an agent early, 7 win, 11.6 minutes on average. 311 tests pass, headless (decision 0055).
