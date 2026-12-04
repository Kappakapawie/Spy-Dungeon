Status: ready-for-agent
Approval: approved by the creator, 2026-12-04
Blocked by: None

# 003: Pieces that combine

- **Milestone:** M1 (part of "make it fun"; M1 isn't done without it)
- **Goals affected:** G1 (satisfying to watch), G2 (15–30 minute runs, never over 45), G3 ("one more agent")
- **Background:** the session 10 balance grill (`docs/SESSION_LOG.md`); decisions 0009 (counters), 0010 (power capped), 0035 (held frames), 0036 (fun before balance), 0043 (behaviours and consumables)

## Problem Statement

You don't control your agent in a fight, so the only way to shape a run is to choose skills, gear and behaviours, and to understand how they combine. Today most of those pieces don't combine and many can't be felt:

- Almost half of all talents (130 of 270) are flat stats such as "+3% critical chance" or "+10 power". Nothing on screen shows them working.
- World gear is only stats, and boss-loot bonuses are small percentages ("Mend heals 10% more").
- Thirteen skills are small buffs or debuffs of 15% or less ("the target takes 10% more damage").
- Hits within a class are all about the same size (the Confessor's two damage skills are 130 and 200). Nothing stands out the way a 1000 among 250s does.
- Pieces don't interact across agents. One agent's skill never sets up another agent's skill.
- When two agents bring the same skill, the second one's effect can't land while the first is up, because they share one effect slot. That punishes doubling up on a style you love (the creator's poison example; vanilla WoW's debuff cap did the same to warlocks).
- Nothing changes *when* things happen. A skill that fires late in a quick fight can't be moved to the start by a behaviour or a piece of gear.
- Big moments get a text caption and a short held frame. The creator doesn't like text popups, and support players get no moment at all.

The creator's ladder of skill: picking at random wins sometimes; understanding your picks and how they combine gets you further; a team that understands its picks and plans together gets furthest. Balance should stop any one strategy ruling them all, but must never stop insane builds and never make everything plain. Counters keep strong builds in check, never nerfs. Fun is a rollercoaster: some things must hit BIG.

## Solution

Every piece (skill, gear, behaviour) either does something you can see or changes a decision, and pieces combine, inside one agent and across the team.

1. **Openings and exploits.** Some skills leave an **opening** on an enemy: Doused, Blinded, Off balance, Marked or Asleep. Other skills are **exploits** that cash in an opening for a big effect: Ignite a Doused enemy, an execution on an Asleep one. An opening works for *anyone's* exploit, so my petrol sets up your lighter.
2. **Roles cover each other's holes.** Each opening can be set up by at least two classes in different roles, and exploited by at least two. If the tank didn't take the blind, the damage dealer can.
3. **Your effects are your own.** Two agents with the same poison both poison the target. Doubling up on a style is never punished.
4. **Signature skills hit BIG.** Each class gets one or two signature skills, three to four times its usual hit, paid for with a long cooldown, a cast or an opening.
5. **Timing pieces.** Some skills fire on their own every few seconds ("Inner Rage"). Behaviours and gear can change *when* things happen. An **Opening move** behaviour fires every timed skill at the start of a fight; a gadget makes them come round faster.
6. **Gear and talents with tricks.** Talents change how skills work instead of adding flat stats. Rarer gear (Classified, Top Secret) and boss loot carry a **trick**: a trigger or a skill change you can see.
7. **Cinematic moments.** A combo kill, a signature hit, a clutch save or a boss kill gets a short spy-movie beat: slow motion, letterbox bars, a push-in and a comic panel, with no text popup. The agent who set up the opening shares the panel, so support gets its moment. A cooldown keeps them rare; a special combo or a boss kill breaks through it.
8. **Light balance only.** No one piece should rule. The harness reports which pieces carry runs, and the guard rails from spec 002 keep pace and run length. Heavy tuning waits for polish (0036).

## User Stories

### Combining pieces (G1, G3)
1. As the creator, I want skills that leave an opening on an enemy, so that I can plan for a teammate to cash it in.
2. As the creator, I want exploit skills that do something big to an enemy with the right opening, so that a combo feels like a plan coming together.
3. As the creator, I want any agent's exploit to work on any agent's opening, so that combos happen across the team and not just inside one agent.
4. As the creator, I want to see an opening on an enemy (a petrol sheen, a crosshair, Zs), so that I understand what's set up without reading text.
5. As the creator, I want each opening to be offered by at least two classes in different roles, so that if one teammate lacks it, another can cover the hole.
6. As the creator, I want each opening to have at least two exploits in different classes, so that no combo depends on one class.
7. As the creator, I want an opening that helps the team survive (Blinded: the enemy hits 50% less), so that crowd control is a combo piece too and not only damage.
8. As the creator, I want reward offers and skill offers to say which openings a piece sets up or exploits, so that I can build toward a combo on purpose.
9. As the creator, I want a behaviour condition "the target has an opening" for my rules, so that my agent waits to cash in an opening instead of wasting the exploit.
10. As the creator, I want AI teammates to take and use combo pieces sensibly, so that my openings get cashed in even before multiplayer.
11. As the creator, I want a team whose builds fit together to do clearly better than five strong builds that ignore each other, so that building together is worth it.
12. As a future multiplayer player, I want to talk with my team about who covers which opening, so that the team plans together.

### Your effects are your own (G1, G3)
13. As the creator, I want my poison to land even when a teammate's poison is already on the target, so that doubling up on a style I love isn't punished.
14. As the creator, I want my own effect to refresh when I reapply it, so that I never waste a cast.
15. As the creator, I want a skill never to fire and do nothing, so that nothing feels like a misclick.
16. As the creator, I want hits never to miss, so that a skill always does what it says.

### Big moments (G1)
17. As the creator, I want each class to have one or two signature skills that hit three to four times harder than its usual hits, so that a big number feels special.
18. As the creator, I want signature skills to be paid for with a long cooldown, a cast or an opening, so that their timing is part of my plan.
19. As the creator, I want buffs and debuffs to be big and short rather than small and long (25% for a few seconds rather than 10% for 20), so that I can see them matter.
20. As the creator, I want heals to land in big visible chunks rather than many small ticks where it fits the skill, so that healing feels impactful too.

### Timing pieces (G3)
21. As the creator, I want some skills to fire on their own every few seconds, so that a build can rely on a steady rhythm.
22. As the creator, I want a behaviour that fires all my timed skills at the start of a fight, so that a quick trash fight doesn't end before they matter.
23. As the creator, I want gear that changes timing (timed skills come round faster, an opener fires twice), so that gear builds on my skills instead of only adding stats.
24. As the creator, I want behaviours that trigger on combo events (when an opening lands, when I exploit one), so that I can chain pieces.

### Talents and gear with tricks (G3)
25. As the creator, I want talents to change how my skills work (a stun leaves an opening, a heal also cleanses), so that levelling up changes what I see.
26. As the creator, I want at most one flat-stat talent per tree, so that most talent picks are choices I can feel.
27. As the creator, I want Classified and Top Secret gear to carry a trick, so that rare loot is exciting for more than its numbers.
28. As the creator, I want boss loot bonuses to be tricks rather than small percentages, so that beating a boss changes my build.
29. As the creator, I want tricks and talents that make insane builds possible, so that finding a broken combo is part of the fun.

### Cinematic moments (G1, G2)
30. As the creator, I want a combo kill to play a short spy-movie moment (slow motion, letterbox, a push-in, a comic panel), so that it feels like a scene from a film.
31. As the creator, I want the agent who set up the opening to share the panel with the one who cashed it in, so that the support player gets their moment.
32. As the creator, I want a clutch save (a heal or shield that keeps an agent above zero) to get a moment too, so that healers and tanks feel heroic.
33. As the creator, I want signature hits and boss kills to get a moment, so that the big peaks of the rollercoaster stand out.
34. As the creator, I want no text popups for these moments, so that they look like a film and not a spreadsheet.
35. As the creator, I want a cooldown so moments don't play back to back, so that they stay special.
36. As the creator, I want a special combo, a signature kill or a boss kill to break through that cooldown, so that the best moment is never skipped.
37. As the creator, I want each moment to be short (1–2 seconds), so that runs still fit 15–30 minutes.
38. As the creator, I want the after-action report to show each agent's best moment, not only who did the most damage, so that nobody feels like the third wheel.

### Balance, lightly (G2, G3)
39. As the creator, I want the harness to report which skills, tricks and behaviours carry winning runs, so that I can spot one strategy that rules them all.
40. As the creator, I want strong builds kept in check by counters (bosses and twists that punish them) rather than nerfs, so that great builds stay great.
41. As the creator, I want the spec 002 guard rails to keep passing, so that combos and cinematics don't break pace or run length.

## Implementation Decisions

- **Openings.** A new kind of effect on an enemy: Doused, Blinded, Off balance, Marked, Asleep. An opening is applied by a setup skill, lasts a few seconds, shows a clear marker on the unit and is consumed by an exploit (some exploits don't consume it). Blinded also has its own effect (the enemy deals 50% less damage). Asleep breaks on damage, except from an exploit. Names and exact numbers are set in the tickets after research.
- **Exploits.** A skill field says which opening it exploits and what it gains: more damage (a multiplier), an extra effect, or a refund. Exploits work on openings from any agent. The encounter emits a combo event naming the setup agent, the exploiting agent, the opening and the result.
- **Coverage.** Data tests enforce: every opening has setups in at least two classes covering at least two roles, and exploits in at least two classes; every class has at least one setup and one exploit among its skills.
- **Per-caster effects.** Effects an agent applies are kept per caster by default (the "{source}" mechanism the bosses already use): two casters' poisons both tick, and reapplying your own refreshes it. Openings are the exception: there is one of each opening per enemy, and anyone can set it or exploit it. Enemy effects on agents keep their current rules.
- **Signature skills.** One or two per class, marked as signature in the kit. They hit three to four times the class's median damage skill (the creator's "1000 among 250s"), paid for with a cooldown of 45–90 seconds, a cast, or an opening. They are learnable through skill offers from mid levels or as rare rewards.
- **Big and short.** The 13 skills with a 15% or smaller buff or debuff are reworked to bigger, shorter effects or turned into setups or exploits. Over-time heals keep existing, but each healer gets at least one big single heal.
- **Timed skills.** A new kind of skill fires on its own every N seconds without the global cooldown. An "Opening move" behaviour (earned, then on the unlock track) fires every timed skill at the start of a fight. New behaviour conditions: "the target has an opening", "an opening just landed", "at the start of a fight".
- **Talents.** Each tree keeps at most one pure-stat talent. The rest change skills: they add an opening to a skill, turn a skill into an exploit, change timing, add a side effect, or remove a cost. The talent screen states each change in plain words.
- **Gear tricks.** World gear keeps its rolled stats. Classified and Top Secret items roll one trick from a pool keyed to slot and class (a trigger, a timing change, an extra opening, a skill change). Boss loot bonuses become fixed tricks. The item card shows the trick, and the Fence and rewards explain why it suits your build.
- **AI and autopilot.** Teammates and the autopilot rate pieces higher when they set up or exploit an opening that someone on the team uses, and their default rules include exploit-when-opening rules.
- **Cinematic director.** A pure view-layer module turns encounter events into cinematic beats: combo kills, signature hits, clutch saves (a heal or shield landing while the agent is below 10% health) and boss kills. It enforces a cooldown (one ordinary beat every 8 seconds of fight time) and lets special beats (a combo kill using two agents' pieces, a signature kill, a boss kill) through, never closer than 3 seconds apart. A beat lasts 1–2 seconds of real time. It replaces the text captions and held frames of decision 0035 for these moments; the fight log keeps its text.
- **Cinematic look.** Drawn in code like the rest of the art (0035): letterbox bars, slow motion in the fight view, a camera push-in on the target, a comic panel with the agents involved (setup and payoff side by side for combos), and a flash in the acting agent's accent colour. Real art can be dropped in later.
- **Credit.** The fight report gains each agent's best moment: a combo, a save, an interrupt, crowd control or a signature hit. The after-action panel shows it with portraits, not a damage table only.
- **Harness.** The harness reports for each class which skills, tricks and behaviours appear in winning runs and their share of the damage and healing, plus combos landed per fight and the share of watching time spent in cinematic beats. These are reports, not rails, except the spec 002 guard rails, which must keep passing.
- **Counters, not nerfs.** Where a piece dominates, the first answer is a boss or twist that punishes it, in line with 0009. Numbers change only when no counter fits (0036).

## Testing Decisions

- Good tests check behaviour you can observe from outside: a fight's events and outcome, what a screen shows, what the harness reports. They never check private fields.
- **Seam 1, the encounter (highest and main seam):** scenario tests build a fight from setup dictionaries, run it, and assert on events. Prior art: `tests/scenarios/test_class_mechanics.gd`, `test_behaviours.gd`. Examples: two casters' poisons both tick; a Doused enemy hit by Ignite takes the exploit damage and emits a combo event naming both agents; an Opening move rule fires timed skills at time zero; a signature skill lands for three to four times the median.
- **Seam 2, kit and item data:** data tests over every class kit and the trick pools enforce coverage and the audit rules (at most one pure-stat talent per tree; every class has a setup and an exploit; every opening covered by two classes in two roles; no buff or debuff of 15% or less). Prior art: `tests/scenarios/test_class_kits.gd`, `test_all_classes.gd`.
- **Seam 3, the cinematic director:** unit tests feed event lists and assert which beats play, and when: the cooldown holds; special beats break through; beats are never closer than 3 seconds. Prior art: `tests/unit/test_fight_view.gd` and the key-moment checks.
- **Seam 4, the harness:** the spec 002 guard rails (`tests/scenarios/test_guard_rails.gd`) keep passing, and a report test checks the new piece and combo reports exist. Prior art: `test_guard_rails.gd`, `test_pace.gd`.
- All tests run headless, with no game windows.

## Out of Scope

- Heavy number balance and tuning (ticket 001/12, postponed by 0036).
- Fairness between players who face each other in the mole fight (M2). It needs tighter balance and gets its own spec.
- New classes, new bosses, multiplayer.
- Real art, sound or music for the cinematic moments (drawn in code until the creator drops assets in).
- Letting the player control the agent in fights (0006 stands).

## Further Notes

- **Research behind the choices:**
  - Divinity: Original Sin 2 builds combat around elements meeting surfaces (oil and fire, poison and fire) ([gamepressure: effects and combinations](https://www.gamepressure.com/originalsinii/environmental-effects-and-combinations/zea274)), so one character's setup becomes another's payoff. Our openings do the same with spy tools.
  - Hades' Duo Boons fuse two gods' boons into one stronger effect once you hold boons from both ([Prima Games: Duo Boons](https://primagames.com/tips/hades-what-are-duo-boons-how-get-duo-boons); [Rogue Ranker: Hades 2 Duo Boons](https://rogueranker.com/hades-2-duo-boons/)). That rewards building toward a pair. Our exploits reward building toward a teammate's opening.
  - Vanilla WoW's debuff cap crowded out warlock damage-over-time spells in big raids, and the developers later called the limit objectively worse design ([Engadget: the long fight for debuff rights](https://www.engadget.com/2012/11/09/wow-archivist-the-long-fight-for-debuff-rights/)). Hence per-caster effects.
  - WoW removed hit rating and misses in Warlords of Draenor so attacks land reliably ([Warcraft Wiki: Hit cap](https://warcraft.wiki.gg/wiki/Hit_cap)). We already have no misses and keep it that way.
  - Kill cams make a kill feel special but can break the flow of the game, and Sniper Elite 5 lets players set how often they appear ([gameskinny: bullet-time kill cams](https://www.gameskinny.com/opinion/a-matter-of-slow-death-kill-cams-x-ray-bullet-time/); [Game Developer: Sniper Elite 5 kill cam](https://www.gamedeveloper.com/press-release/sniper-elite-5-takes-kill-cam-to-the-next-level)). Hence a cooldown with breakthroughs, and short beats.
- **Audit (2026-12-04):**
  - 270 talents: 130 pure stat, 113 small skill tweaks, 27 other.
  - 13 skills with buffs or debuffs of 15% or less.
  - World gear is stats only; boss-loot bonuses are 2–10% tweaks.
  - Same-skill effects share one slot.
  - No skill fires on a timer, and no behaviour fires at the start of a fight.
  - No miss chance exists.
- **Decision changes on approval:** a new decision records "pieces that combine" (openings and exploits, per-caster effects, signature skills, tricks, counters not nerfs). 0035's held frames and captions are revised by the cinematic director for big moments. `docs/DESIGN.md` changes in the same commit.
- **Suggested tickets, in order:**
  1. Per-caster effects and "never do nothing".
  2. Openings and exploits in the encounter, with markers.
  3. Kit rework: setups, exploits, coverage, big-and-short effects.
  4. Signature skills.
  5. Timed skills and timing behaviours.
  6. Talent rework (at most one pure-stat talent per tree).
  7. Gear tricks and boss-loot tricks.
  8. AI and autopilot combo sense.
  9. The cinematic director and credit for every agent.
  10. Harness piece reports, with the spec 002 rails kept.

  Tickets 1 and 2 block the rest. Tickets 6, 7 and 9 can run alongside each other once 3 is done.
