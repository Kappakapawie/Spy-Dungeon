Status: done
Blocked by: None

# 01: Tone and story bible for all three lairs

- **Spec:** 004 (M1)
- **Process step:** 2.12c
- **Goals affected:** G1, G3
- **User stories:** 1–10, 20–21

## What to build
A story bible as game data, read by tests, briefs and later the view. For each lair (the Monte Carlo Casino, the Embassy Ball, the Mountain Base): the villain's absurd plan and how it shows in the room, the lair's history, the henchmen's jobs when the agents burst in, props with stories that cross each other, and one reactive running-joke prop with its trigger and gag. Every enemy and boss gets a voice: a one-line description of how they talk and a few sample lines, so no two sound the same. The tone is a campy 60s–70s spy parody with South Park-style humour aimed at villains and spy clichés, with no real-world politics (0057). A readable copy for the creator sits beside the data.

## Acceptance criteria
- [x] Every lair has a plan, a history, henchmen jobs, at least four props with stories and exactly one reactive prop
- [x] Every enemy name in the missions and every boss has a voice entry with at least three sample lines
- [x] Data tests check both of the above
- [x] The casino samples from the spec (Lucky Lady, roulette at 17, the cashier's cage, the Dancer's stage, the Heavy and the Pit Boss) are in
- [x] The creator has read the bible and signed off on the tone

## Comments

- **Built (Claude, 2026-12-05):** `StoryBible` (data) holds the three lairs: the villain's plan and how it shows in the room, the history, henchmen jobs, five or six props each with stories that cross (the Pit Boss's "body in the vault" is the auditor who bent the cashier's cage), one reactive prop each (the Lucky Lady's jackpot, the Embassy's ice swan, the Mountain Base's furious wooden cuckoo), triggered by a fight-reading kill near it. Sixteen voices (every trash enemy, every boss, the Old Boys and the Admiral's Guard), each with a description and start, kill and death lines, no line shared. The readable copy is `docs/STORY_BIBLE.md`. 321 tests pass. Waiting for the creator's sign-off on the tone.
- **Signed off** by the creator, 2026-12-05.
