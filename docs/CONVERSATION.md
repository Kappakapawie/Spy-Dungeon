# Conversation record

This is the full record of the founding conversation (2026-12-02 to 2026-12-03), so a
session on any computer can pick up where it left off. The creator's words are kept
close to verbatim. Settled outcomes also live in `README.md`, `docs/GOALS.md`,
`docs/MILESTONES.md` and `docs/DECISIONS.md`. If they disagree with this file, those
files win.

## 1. The brief (creator)

> I really want to make a game. It should be an idle, incremental strategy game. It
> should be multiplayer in the final version. You start out by choosing a class, and
> you play or run dungeons with other people until you die. When dead, that run is
> 100% over and you have to start a new one. The way the player has influence is by
> choosing gear, behaviour, talents and skills for your class. In general there
> should always be world gear that can drop, but all bosses have their own loot table
> and unique skills and tactics. Study how a player sees and experiences a World of
> Warcraft dungeon. The view should be something like League of Legends' view of the
> playing field. You don't control the characters themselves, but your choices of
> gear, behaviour, skills and talents all matter. It is a team game, so you only make
> choices for your own character. The classes should be based on WoW vanilla classes
> (look at vanilla class skills and talents). There should be times in the game where
> the player is presented with choices in these categories. The theme should be a
> spy, 2D comic-book style, something like *Into the Spider-Verse*, and the spy
> designs should be based on some of the most notorious spies from history. It's a
> dungeon-running loop, but mission chains fit the spy theme better. Even though it's
> spy themed, it's heavily based on the vanilla class system of tank, healer and DPS
> and how you need all three to complete a dungeon (mission). Every time you complete
> a run you choose a permanent buff: anything from unlocks to free skills. Make
> something you could consider a beta and let me play it.
>
> I don't want to make small changes to the game; that's up to you. You know the
> "what" and "how", I know the "why". Every question to me that starts with what or
> how, answer yourself by research. You are product minded, I am concept minded. You
> have access to this computer and do the necessary testing. Your task is to make
> this game and grill me on the why behind our decisions.

Working agreement that follows from this: the creator owns the *why*; Claude decides
the *what* and *how*, researches, builds and tests, and only asks why-questions.

## 2. First why-round (creator's answers)

1. **Permadeath.** We need to define it. When you choose a class and try your best
   until you are defeated, that *character* is dead forever. But the player gets meta
   progression, so the *player* does not die.
2. **Multiplayer.** A looking-for-group chat would be cool, plus an invite system.
   You should be able to play with friends and with completely random people.
3. **Why vanilla.** Its design thinking: it made a challenge for the player, and
   things were simpler and cleaner. Some classes were good against other classes;
   later versions made everybody somewhat balanced against everybody, which was dull.
   It was the first time the tank/healer/DPS trio worked with so many people. It feels
   awesome to level up and try new things you have to integrate into what you
   already have. Vanilla accepted that classes had weaknesses and strengths.
4. **Why spies.** A teammate could be an inside spy you have to deal with in the
   end. If you give that person too much power, they win by betraying you. Spies are
   fun and interesting. An old favourite is *Evil Genius*; the creator really likes
   its graphics.
5. **Why indirect control.** It's satisfying to see something you built do a lot of
   good work, or work out just as you wanted. It makes the game more casual: all you
   can do is hope you built a strong character. There is also building as a team: if
   two classes can heal but one healer is enough, the other goes DPS.
6. **Why permanent buffs.** A short, fresh game loop with lots of progression and new
   gear all the time, meaning frequent restarts, combined with feeling stronger after
   each run.
7. **Why historical spies.** References to the real world are cool; the world is
   crazy, so it can inspire interesting story and crazy skills or talents. It should
   be very comic-book like.
8. **Why Spider-Verse.** Not the humor, but the way they create masterpieces with
   graphics and all the energy of the comic-book style. Combine that style with a spy
   world. Maps must follow the 60/30/10 rule for value and colour combinations.
9. **Who and when.** You play after a long day when you don't want anything hectic,
   just to see your character succeed and get stronger.

The creator also supplied their standing workflow file, now `CLAUDE.md` at the repo
root.

## 3. Grill round 1 (accepted: "Yes to all")

| Q | Decision |
|---|----------|
| Q1 Success | Goals G1 satisfying to watch, G2 15-30 minute runs, G3 "one more agent" (see `docs/GOALS.md`). |
| Q2 Beta scope | M1 single-player browser beta with AI teammates, all 9 classes, one full mission chain; then M2 mole, M3 multiplayer, M4 content. |
| Q3 Team size | Five agents: 1 tank, 1 healer, 3 DPS. |
| Q4 Death | A downed agent can be revived by a teammate with a revive skill; it dies for good if the team wipes or the mission ends with it down. |
| Q5 Idle | Missions play live with a speed control; no offline progress in M1. |
| Q6 Choices | Only on level-up and between missions, never in combat. |
| Q7 Mole | Occasional and high-stakes. |

Claude's own calls: browser game in TypeScript; original spy names and art for
classes, skills and talents, faithful to vanilla's roles, talent trees and counters;
historical spies inspire looks and bosses, not literal depictions.

## 4. Grill round 2 (accepted 2026-12-03: "yes to all")

Each recommendation is accepted by answering "yes".

- **Q1 Where counters live.** Recommended: in boss design (each boss punishes some
  classes and rewards others) and in the mole showdown (class against class).
- **Q2 Legacy upgrades: power or variety.** Recommended: a mix leaning toward variety
  (unlock classes, starting gear options, extra talent pick, free skill), with capped
  stat bonuses so a veteran is better but a newcomer isn't dead weight.
- **Q3 Starting classes.** Recommended: start with 3 (one tank, one healer, one DPS);
  unlock the other 6 through legacy upgrades. AI teammates can be any class.
- **Q4 Real spies.** Recommended: codenamed characters that wink at real spies
  ("The Dancer", "The Gentleman Traitor"), with a "based on" note in an in-game codex.
- **Q5 Does every story end in death.** Recommended: yes. No retirement; chains
  escalate until death, and going deeper earns better legacy picks.

Logged as decisions 0009-0013.

## 5. Session 2 (2026-12-03, creator)

> So I don't think a browser game is the best choice when it comes to editing and
> upgrading the graphics. So maybe make it in Godot? And yes to all. Remember I want
> you to map the whole process with all the steps needed so I can follow what you
> are doing, but you need to ask me as few questions about the what and how.

Outcome: Godot 4 replaces the browser (0014); combat is a deterministic simulation
apart from the visuals (0015, Claude's call). The step-by-step process map lives in
`docs/PROCESS.md` and is kept current every session. The grill is done.

## 6. Next steps

See `docs/PROCESS.md`.
