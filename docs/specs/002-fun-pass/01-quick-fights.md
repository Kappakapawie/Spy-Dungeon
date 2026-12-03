Status: done
Blocked by: None

# 01: Quick fights and the between-fight card

- **Spec:** 002 (M1)
- **Process step:** 2.12a
- **Goals affected:** G1, G2
- **User stories:** 1–7

## What to build
Trash packs die in about 10–15 seconds of watching at the default speed; boss fights last 45–90 seconds with more phases. Between ordinary fights a one-second result card replaces the after-action report, which opens only when something notable happened (an agent downed or revived, a level-up, a rare drop, a boss kill). The balance harness reports real seconds per trash fight and per boss fight.

## Acceptance criteria
- [x] The harness reports average real seconds per trash fight and per boss fight
- [x] Average trash fight is 10–15 seconds of watching at the default speed
- [x] Average boss fight is 45–90 seconds of watching
- [x] An ordinary fight shows a short card and moves on without a click
- [x] The full after-action report appears after a down, revive, rare drop, boss kill, mission end or wipe (level-up left out, see Comments)
- [x] Level-up choices still pause the flow (decision 0006)

## Comments

**2026-12-03 (session 10), done.**

Research before the numbers:
- Teamfight Tactics: PvE rounds about 30 s, PvP combat about 60 s on a shared timer ([wiki](https://wiki.leagueoflegends.com/en-us/Teamfight_Tactics_%28game%29), [game length](https://theglobalgaming.com/lol/how-long-are-tft-games)).
- Auto-battle players say 10–20 s a fight feels right when they only watch ([Penny Arcade thread](https://forums.penny-arcade.com/discussion/comment/19994197)).
- D&D design: about 3 rounds is the sweet spot for an ordinary fight; long fights are for bosses ([Nine Sides](https://ninesides.substack.com/p/balancing-combat-for-length-in-d)).
- Vanilla-era dungeons: 5–10 s between pulls, 4–6 packs per boss ([Blizzard forum](https://us.forums.blizzard.com/en/wow/t/wow-has-lost-its-eden-gone-is-the-dungeon-crawl/1829776?page=2)).
- Slay the Spire runs take 30–40 minutes ([run length](https://slaythespire.info/en/i-looked-into-the-time-required-for-a-single-run-broken-down-by-character/)); G2 aims for 15–30.

Theorycraft:
- Trash measured 14.7 s. About two-thirds of a trash fight is fixed overhead (walking in, cast times), not health, so health scales the rest only: 0.8 health brings it to 11.9 s, the middle of 10–15.
- Bosses measured 14–23 s, far too short to read. Health per boss (Dancer 3.2, Traitor 2.7, Ace 3.5, Phantom 2.3) stretches them; at full damage a longer fight outlasts the healer's sustained healing per second, so boss damage scales to 0.8 to keep the same pressure per fight.
- Result (boss_fight at run level, seeds 1–4): Dancer 61 s, Traitor 53 s, Ace 70 s, Phantom 67 s; 7 of 12 won in the wider probe. Balance stays postponed (0036).

Changes from the ticket:
- Level-up is not notable: early on nearly every fight levels up, so the report would open every time. The level-up choice still pauses the flow on its own (0006).
- "More phases" for bosses moves to ticket 05 (twists); this ticket only sets the length.
