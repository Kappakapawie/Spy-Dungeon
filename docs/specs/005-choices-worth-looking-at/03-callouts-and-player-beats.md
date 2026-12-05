Status: ready-for-agent
Blocked by: 02

# 03: Callouts for the player's follow-ups, and beats that favour the player

- **Spec:** 005 (M1)
- **Process step:** 2.12d
- **Goals affected:** G1, G2
- **User stories:** 36–39, 40
- **Decision:** 0064

## What to build
Every time the player's agent follows up on something (cashes in an opening, lands a combo), the fight shows a quick full-speed callout: an accent flash on the skill's icon on the bar and a word over the agent ("COMBO!", "EXPLOITED: Off balance"). The fight never slows for it. The cinematic director favours the player: ordinary beats go only to the player's own moments, and special beats (a combo kill on the player's setup, a clutch save, a signature kill, a boss kill) still go to anyone. Watching time stays inside the rails.

## Acceptance criteria
- [ ] In a real fight, every combo or exploit moment with the player as source makes a callout, and no teammate-only ordinary moment does (test)
- [ ] Ordinary beats only play for the player's moments; special beats still play for anyone (test)
- [ ] Guard rails pass with unchanged thresholds (trash watching 10–15 s, runs under 45 minutes)
- [ ] Captured frames of a callout checked by eye

## Comments
