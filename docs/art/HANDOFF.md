# Art handoff sheet

How to hand over drawings so they drop straight into the game (spec 004, decision 0059). You draw; I cut, rig, animate and light. If something here gets in the way of drawing well, tell me and I'll change the pipeline, not your drawing.

## Characters

**One folder per character:** `art/cutouts/characters/<id>/`. The casino's folders are already waiting:

| Character | Folder id |
|---|---|
| Casino Heavy | `casino_heavy` |
| Pit Boss | `pit_boss` |
| Card Sharp | `card_sharp` |
| The Dancer | `dancer` |

**Pose and view.** Side view, facing **right** (I mirror for left). A relaxed standing pose with arms and legs hanging fairly straight, so I can bend them any way. The arm and leg nearer the camera are "front", the far ones are "back".

**Canvas.** Every layer of one character is a full canvas of the **same size**, drawn in place, so the layers stack back into the whole figure. Export as transparent PNG, one file per layer (Photoshop's *Export Layers to Files*, Krita's *Export Layers*, or Clip Studio's *Export layers* all do this).

- Henchmen: **1024 × 1024**. The Dancer and other bosses: **1024 × 1280** (room for a headdress).
- Feet touch the **bottom edge** of the canvas.
- At least 512 px tall. At the closest zoom a character stands about 400 px tall on a 1080p screen, so 1024 leaves room.

**Layers (required).** Name the files exactly like this:

| File | What it is |
|---|---|
| `torso.png` | Chest, belly and hips in one piece |
| `head.png` | Head and neck, neutral face |
| `arm_front.png` | Near arm with hand |
| `arm_back.png` | Far arm with hand |
| `leg_front.png` | Near leg with foot |
| `leg_back.png` | Far leg with foot |

**Layers (optional, each makes the animation funnier).**

| File | What it adds |
|---|---|
| `head_angry.png`, `head_hurt.png`, `head_ko.png` | Faces swapped in for yelling, hits and knockouts (cross-eyed stars welcome) |
| `prop.png` | The thing they hold (a pistol, a deck, a fan). Drawn in the front hand |
| `arm_front_lower.png` (and `arm_back_`, `leg_front_`, `leg_back_`) | Split an arm or leg at the elbow or knee if you want it to bend. The upper part keeps the plain name |

**Joints: just overlap.** Let each part tuck under its parent a little, like a paper puppet: the top of an arm overlaps the shoulder, the neck overlaps the torso, the top of a leg overlaps the hips. Draw the hidden bit round, so it doesn't show a corner when the arm swings. I pin each part in the middle of where it overlaps its parent, so you never mark pivots.

**Style.** The game's comic look: a bold dark ink outline around every part (about 6–8 px at 1024), flat colour with simple shading, no background, no drop shadow (the room adds one). Big, readable silhouettes beat detail: from across the room you should know who it is by shape alone. Exaggerate. Over-the-top proportions make the slapstick work.

**Colour.** Each lair has three colours: 60% dominant, 30% secondary, 10% accent. The casino is dark felt green (#10241B), burgundy (#6B2433) and gold (#FFCF33). Gold is kept for the agents, danger and loot, so henchmen and their clothes stay off bright gold (dull brass is fine).

## Props

**One folder per prop:** `art/cutouts/props/<id>/`. Draw props from the same side-on view as the characters (seen slightly from above is fine; they stand in a 3D room). Each brief names the layers a prop needs. Moving bits (a reel, a wheel, a spotlight) go on their own layers, same canvas, drawn in place. Every PNG in a prop's folder stands in the room in place of its placeholder shapes, stacked back to front by file name (so `1_cabinet.png` sits behind `2_reels.png`), as tall as the prop it replaces.

## Handing over

**See it move first.** HQ has an *Animation template* button: every animation the game plays, side by side on the little stand-in man. *Show joints* marks where each layer turns; *Show layers* tints each layer. Your character folders show up in its picker, so you can watch your drawing animate (or see what's still missing) before it goes into a fight.

Drop the files into the folder and tell me. I run a check that lists anything missing, misnamed, the wrong size, not overlapping its parent, or not standing on the bottom edge, and fix what I can myself. Until your drawing arrives, the game uses a plain-shape stand-in with the same parts, so nothing waits on you and you can hand over a character one layer at a time.
