Status: ready-for-agent
Approval: approved by the creator, 2026-12-05
Blocked by: None

# 004: A believable world

- **Milestone:** M1 (the "comic-book look" part of M1's "done when" grows into 2.5D lairs dressed with the creator's art, casino first)
- **Goals affected:** G1 (satisfying to watch), G2 (15–30 minute runs, never over 45), G3 ("one more agent")
- **Background:** the 2026-12-05 graphics grill (`docs/SESSION_LOG.md`); decisions 0035 (held frames), 0055 (cinematic beats), 0056 (one fight reading); spec 003 (beats and best moments)

## Problem Statement

The fights work and the pieces combine, but the world doesn't feel like a place. Today a fight is flat comic-style shapes on a top-down map. Nothing in a lair has a history, and the enemies are names on a list ("Casino Heavy", "Pit Boss", "Card Sharp") with no voice.

The creator has made many games. In their experience, a game whose world isn't believable doesn't affect you the same way, and the look of the world should shape gameplay and later design decisions. Working alone, they'd leave graphics to the end for lack of time. With Claude doing most of the building, they can afford graphics early, and they want to see the world take shape as it's built.

What's missing:

- **No fantasy.** The agents should feel like they're raiding a ridiculous villain lair: henchmen busy at their jobs when you burst in, traps, and the villain's absurd world-domination plan in plain sight. Evil Genius (Elixir Studios, 2004) is the touchstone. Its over-the-top animation makes it funny.
- **No stories.** An environment should be stories colliding, not items placed around a room. A brief that only lists items ("a slot machine, a roulette table") gives an artist nothing to draw from.
- **No voices.** Characters who talk should not sound the same.
- **No depth.** The view is flat top-down. The creator wants 2.5D: a mix of looking from above and from the side, with characters and props drawn from the side.
- **No real art.** The creator is an artist by trade and wants real artwork. In their view AI hasn't mastered art yet. Generated art is fine wherever it fits and looks good, and the creator is the judge.

## Solution

Each lair becomes a 3D room seen from an angled camera that can zoom, Evil Genius-style. Characters and hero props are the creator's own side-view drawings, standing in the room as flat cut-outs that always face the camera. Claude rigs them as cutout puppets (head, torso, arms, legs, props; the way South Park is animated) and animates them over the top: big wind-ups, squash and stretch, slapstick knockouts, hammy boss deaths. Effects, beats and the letterbox carry over from the 2D view. The simulation doesn't change.

A story bible gives every lair a villain's plan, a history and running jokes, and gives every talking character a distinct voice. Art briefs are written as stories, not item lists, so the creator draws objects that already have a past. Each lair gets one reactive running-joke prop that plays a gag in fights but never changes who wins.

The tone is a campy 1960s–70s spy parody with South Park-style humour. The joke is always the villains, the henchmen and spy clichés. There's no real-world politics or messaging that would break immersion.

Work never waits on the creator. Every room, rig and animation is built first with plain-shape placeholders, and the creator's drawings replace them as they arrive. All tools are local: Blender (scripted by Claude) and Godot. Downloads, such as a Blender connector or a local image-to-3D model, happen only with the creator's yes.

The Monte Carlo Casino is the vertical slice: fully dressed, voiced and animated before the embassy and the mountain base follow.

## User Stories

### The fantasy (G1, G3)

1. As the creator, I want each lair to look like a villain's lair, so that a raid feels like bursting into the bad guy's world.
2. As the creator, I want henchmen busy at their jobs when the fight starts (a croupier dealing, a guard asleep), so that the agents interrupt a living place.
3. As the creator, I want the villain's absurd plan visible in the room (the Dancer's casino secretly laundering money into a satellite), so that every lair tells me what's at stake without a word of exposition.
4. As the creator, I want campy 60s–70s spy-parody humour, so that the game is funny without breaking immersion.
5. As the creator, I want no real-world politics or messaging in the world, so that nothing pulls me out of it.

### Stories colliding (G1)

6. As the creator, I want every object in a room to have a history, so that the room tells stories instead of displaying items.
7. As the creator, I want art briefs written as stories (the Lucky Lady slot's third reel jammed on a lemon so it can never pay, "OUT OF ORDER" crossed out and rewritten "STILL OUT OF ORDER", a coin tray worn shiny by one old regular), so that I know what to draw and why.
8. As the creator, I want stories that cross each other (the roulette wheel scuffed at 17, with a wire to a button under the croupier's shoe, because the Pit Boss rigs it), so that the room feels lived in by people with their own agendas.
9. As the creator, I want every talking character to have a distinct voice, so that the Casino Heavy ("Youse can leave walkin' or leave in a bucket. House rules.") never sounds like the Pit Boss ("I have a board meeting at nine and a body in the vault. Let's make this quick, darling.").
10. As the creator, I want one story bible covering all three lairs, so that the world stays consistent as it grows.

### 2.5D (G1)

11. As the creator, I want lairs as 3D rooms (floor, walls, lighting, the comic ink outline) seen from an angled camera, so that the world has depth like Evil Genius.
12. As the creator, I want characters and props drawn from the side and standing in the room, so that my drawings look the way I drew them.
13. As the creator, I want the camera to zoom, so that I can take in the whole lair or get close to the action.
14. As a player, I want characters nearer the camera drawn in front of those behind, so that a crowded fight still reads.
15. As a player, I want to tell agents, enemies and the boss apart at a glance in a 2.5D room, so that I can still say why a fight went well or badly (G1's metric).

### Over-the-top animation (G1)

16. As the creator, I want my drawings rigged as cutout puppets from layers I hand over (head, torso, arms, legs, props as transparent PNGs), so that I draw once and Claude animates.
17. As the creator, I want big wind-ups, squash and stretch, slapstick knockouts and hammy boss deaths, so that the animation is funny and every action is readable.
18. As a player, I want the cinematic beats, the letterbox, captions and effects in the 2.5D view, so that spec 003's big moments still land.
19. As a player, I want animations that never slow the fight, so that runs stay 15–30 minutes (G2).

### Running jokes (G1, G3)

20. As the creator, I want one reactive prop per lair (the Lucky Lady spits coins when a Heavy is knocked into it), so that each lair has a gag I look forward to.
21. As a player, I want the gag never to change who wins, so that the fun stays fair.

### Who makes what (all)

22. As the creator, I want to draw characters with faces and hero props, so that the world has real artwork where it matters most.
23. As the creator, I want Claude to build rooms, rigs, animation, effects and integration, so that my time goes into drawing.
24. As the creator, I want placeholders everywhere until my art arrives, so that work never waits on me.
25. As the creator, I want generated art allowed wherever it fits and looks good, with me as the judge, so that background filler doesn't eat my drawing time.
26. As the creator, I want a handoff sheet (sizes, layers, pivots, file names, where to drop files), so that what I draw slots straight in.
27. As the creator, I want everything made with local tools, so that the art pipeline doesn't depend on outside services.

## Implementation Decisions

- **The simulation doesn't change.** Encounters, the fight reading, key moments and the cinematic director stay as they are. Only the view and the content change, so the guard rails and the encounter suite stand unchanged.
- **The fight view keeps its seam.** The view still streams events through the fight reading and the cinematic director. A 3D room replaces the 2D map drawing behind that same seam. Sim positions (x, y) map onto the room's floor plane.
- **Billboarded cutouts.** Characters and props are flat sprites in the 3D room that always face the camera, with their feet on the floor so they sort by depth. Don't Starve and Cult of the Lamb use the same approach. The ink-outline look carries over to the room.
- **Cutout rig as data.** A rig is a set of named parts (head, torso, arms, legs, props), each with an image, a pivot and a parent. Animations are poses over time on those parts: idle, walk, wind-up, hit, hurt, knocked down, and a boss death. Every character uses the same animation set, so new art only means new images. A placeholder rig uses plain shapes with the same parts.
- **Exaggeration is tuned, not hard-coded.** Wind-up length, squash and stretch amount and knockback distance are tuning values. Animations play within the sim's timing and never hold the fight up. Only cinematic beats slow time, as they do now.
- **Story bible as data.** Each lair has a villain's plan, its history, characters with a voice (a few sample lines each), props with stories, and one reactive prop. Tests and briefs read the same data.
- **Reactive props trigger off fight events** (a knockback or kill near the prop) and play a gag only. They never change sim state.
- **Rooms built by script.** Claude builds room geometry and non-hero props by script, in Blender and in Godot. The creator's PNGs drop into a fixed folder layout described in the handoff sheet.
- **Tools.** Blender 4.1 is already installed. A Blender connector (MCP) or a local image-to-3D model (Hunyuan3D-2 mini fits the RTX 2060's 6 GB) are optional, and each is downloaded only with the creator's yes.
- **Casino first.** Tickets build the shared pieces on the casino, then the other two lairs reuse them.

## Testing Decisions

A good test checks behaviour a player or the creator would notice, through the module's interface. It doesn't check how a scene is assembled.

- **Unchanged:** the encounter suite, `tests/scenarios/test_guard_rails.gd` and the fight reading and cinematic director tests. The simulation is untouched, so they must pass as they are.
- **Rig (headless unit tests):** a rig built from part data plays each animation in the set, reaches its key poses at the right times, and swapping placeholder parts for art keeps the same animations. Prior art: `tests/unit/test_cinematic_director.gd`.
- **Room (headless unit tests):** sim positions map onto the floor, draw order follows depth (nearer is in front), and the camera's zoom stays within its limits.
- **Fight view in 2.5D (scenario):** a real fight streamed through the new view still produces the same beats and best moments, and the watch time stays inside the G2 rails. Prior art: `tests/unit/test_fight_view.gd`, `BalanceHarness.watch_fight`.
- **Story bible (data tests):** every lair has a plan, at least two voiced characters with lines, props with stories and exactly one reactive prop. Every enemy name in `data/missions.gd` and every boss has a voice entry. Prior art: `tests/scenarios/test_art.gd`.
- **Reactive props:** a gag fires on its trigger event and leaves the encounter's outcome and events identical to a run without it.
- **The look:** captured frames (the existing probe pattern) checked by eye by Claude and then by the creator. The look isn't unit-tested.

## Out of Scope

- The run recorder and replays. That's spec 006, after spec 005 (choices worth looking at): Claude finds problems in auto runs and replays the exact fight for the creator.
- Any change to the simulation, balance or abilities.
- Sound and music.
- New lairs beyond the three in `data/missions.gd`.
- The Windows build and the playtest. They come after this spec and specs 005 and 006.
- Animating the menus, run map and after-action screens in 2.5D. They keep the comic look and may get the creator's portraits.

## Further Notes

- **Research behind the choices:**
  - Evil Genius is a 2004 lair-building game in which you play a 60s-style Bond villain; its henchmen, traps and over-the-top animation carry the humour ([Wikipedia: Evil Genius](https://en.wikipedia.org/wiki/Evil_Genius_(video_game)); [GameSpot impressions](https://www.gamespot.com/articles/evil-genius-impressions/1100-6028567/)).
  - 2D characters in a 3D world are a common, proven mix in Godot ([Godot forum: 3D world with 2D sprites](https://forum.godotengine.org/t/isometric-game-with-3d-world-but-2d-character-sprites/26916); [80.lv: mixing 2D billboards and 3D environments](https://80.lv/articles/mixing-2d-billboards-and-3d-environments-in-a-game/)).
  - Cutout animation from layered drawings is how South Park is made, which suits an artist handing over layers and an animator who rigs them.
- **Story samples, casino** (more go in the bible):
  - Lucky Lady slot: third reel jammed on a lemon, "OUT OF ORDER" crossed out and rewritten "STILL OUT OF ORDER", a coin tray worn shiny by an old regular. Its reactive gag: it spits coins when a Heavy is knocked into it.
  - Roulette wheel: scuffed at 17, with a wire to a button under the croupier's shoe. The Pit Boss rigs it.
  - Cashier's cage: bars bent outward. Something got out, not in.
  - The Dancer's stage: a spotlight that follows on its own because the operator is asleep with a bottle, and a feather boa snagged on a hook.
- **Open:** the creator's drawing pace sets how fast placeholders turn into art. Nothing in this spec waits on it.
- **Risks:** longer animations could eat watching time (G2). The guard rails and the 2.5D watch-time test cover that. Moving the fight view from 2D to 3D is the biggest code change. The view's seam stays, so the simulation side is safe.
- **Decision changes on approval:** new decisions record the tone (Evil Genius-style villain lairs, campy spy parody, no real-world politics), 2.5D billboarded cutouts, the art pipeline (the creator draws, Claude builds, placeholders first, local tools) and one reactive prop per lair. `docs/DESIGN.md` and M1's "done when" in `docs/MILESTONES.md` change in the same commit.
- **Suggested tickets, in order:**
  1. Tone and story bible for all three lairs.
  2. Art handoff sheet and the casino's briefs.
  3. 2.5D room and camera behind the fight view's seam.
  4. Cutout rig and the animation set, with placeholders.
  5. Effects, beats and the letterbox in 2.5D.
  6. The casino fully dressed: the vertical slice, with the reactive prop.
  7. The embassy and the mountain base.

  Ticket 3 blocks 4, 5 and 6. Tickets 1 and 2 can run alongside 3. Ticket 7 waits on 6.
