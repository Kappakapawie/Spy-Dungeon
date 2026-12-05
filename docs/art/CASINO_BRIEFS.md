# The Monte Carlo Casino: art briefs

Stories to draw from, not item lists (spec 004, decision 0057). The whole bible is in `docs/STORY_BIBLE.md`; how to hand files over is in `docs/art/HANDOFF.md`. Each brief ends with **at a glance**: what a player should read in half a second from across the room, and **layers**: the files it needs.

The room: a 1960s casino that was glamorous in 1931 and hasn't been cleaned since 1952. Dark felt green, burgundy velvet worn to the threads, brass gone brown. Everything was expensive once.

---

## Characters

### Casino Heavy

He's been throwing people out of this casino since before the Dancer owned it, and he's very proud of the carpet (imported, he'll tell you, while standing on your hand). He's stuck on the same crossword clue for a week and won't ask anyone. Threats come out as house rules. Under the menace he's a big kid who loves his ma, and he's sure the Lucky Lady is rigged against him personally.

He's the bruiser: big hits, lots of armour, always in your face. The animation will throw him around a lot (he's the one who gets knocked into the Lucky Lady), so he should look heavy enough that it's funny when he flies.

- **Look:** a fridge in a tuxedo two sizes too small, the seams going. Tiny head, no neck, huge fists, short legs. Brass knuckles, dull. A crossword folded in his breast pocket with a pencil behind his ear. Bow tie on a clip, slightly crooked.
- **Faces:** a neutral scowl; angry is the same scowl with veins; hurt is genuinely offended; KO is tongue out, eyes rolled up.
- **At a glance:** the biggest, squarest shape in the room that isn't the boss.
- **Layers:** the six required, plus `head_angry`, `head_hurt`, `head_ko`. No prop; his fists are the prop.

### Pit Boss

She runs the floor, the books and, lately, the cover-ups. She has a board meeting at nine and a body in the vault (last month's auditor, who found the Sequin fund). She does violence the way she does paperwork: briskly, politely, and with a sigh. She was going to be a dentist. She has one foot on the hidden roulette button at all times, so she stands a little lopsided.

She's the gunman: she shoots from the back. She should look like the only competent person in the building, and like it's slowly killing her.

- **Look:** sharp burgundy skirt suit with big shoulders, tight bun with a pencil through it, cat-eye glasses on a chain, a clipboard in the back hand and a small pearl-handled pistol in the front hand. Heels, one of them wedged on that button. Bags under her eyes.
- **Faces:** neutral is a tight professional smile; angry is the smile with a twitching eye; hurt is outraged ("do you know who I am?"); KO is glasses askew, bun undone.
- **At a glance:** the sharpest, most angular shape in the room.
- **Layers:** the six required, `prop` (the pistol, in the front hand), `head_angry`, `head_hurt`, `head_ko`. The clipboard can be drawn on `arm_back`.

### Card Sharp

He deals to the tourists with eleven aces up his sleeves, turns everything into a bet, and patches up the Heavies between hands with tape and playing cards. He won the bottle that keeps Lenny the spotlight man asleep. He keeps a drink waiting at the high-roller table for a shipping tycoon who never arrives, then drinks it himself at closing. He's oily, smooth and never quite looks at you.

He's the specialist: the healer the team should kill first. He needs to read as "the clever one" so players learn to go for him.

- **Look:** tall and thin like a folded umbrella. Green dealer's visor, sleeve garters, a waistcoat, cards visibly peeking out of both cuffs. Pencil moustache, slicked hair, long fingers. A roll of tape on his belt.
- **Faces:** neutral is a sly half-smile; angry is a sneer; hurt is a wince with cards spilling out of the sleeves (draw a few loose cards on the hurt head if you like); KO is the visor down over his eyes.
- **At a glance:** the tall, thin one with a visor.
- **Layers:** the six required, `prop` (a fanned hand of cards), `head_angry`, `head_hurt`, `head_ko`.

### The Dancer (boss)

She won this casino in 1952 in one hand of baccarat (she was dealing) and has played it like a stage ever since. Every fight is her show, and the show is your funeral. She's a theatrical diva who keeps shouting at the spotlight, because Lenny is asleep and the light drifts off onto the wrong person. Everything lost at her tables flies up a tube into the Sequin, the disco-ball satellite that will make the whole world dance to her tune.

Her skills: Charm turns the strongest agent against the team, Fan Dance hits everyone close to her, and Dancer's Kiss is her big hit. She's the boss: the biggest presence in the room, glamorous and ridiculous.

- **Look:** a towering feathered headdress, sequins everywhere, long gloves, two huge feather fans. A beauty mark. Too much perfume, drawn as a faint haze if you like. A tiny disco-ball pendant, her little joke about the plan.
- **Faces:** neutral is a showgirl's dazzling smile; angry is the smile cracking into fury; hurt is pure melodrama, back of the hand to the forehead; KO is the hammy stage death: tongue out, eyes crossed, one feather drooping.
- **At a glance:** the tallest silhouette in the room, all feathers.
- **Layers:** the six required on a 1024 × 1280 canvas, `prop` (a feather fan in the front hand; the second fan can be drawn on `arm_back`), `head_angry`, `head_hurt`, `head_ko`.

---

## Hero props

### The Lucky Lady slot machine (running joke)

A 1930s one-armed bandit in chrome and cherry-red enamel, with a pin-up lady painted on the front, her paint chipped. Her third reel jammed on a lemon years ago, so she can never pay out. Someone wrote OUT OF ORDER on a card and taped it on; someone else crossed it out and wrote STILL OUT OF ORDER underneath. Her coin tray is worn shiny by Mr. Pfennig, an old regular who has fed her every Friday for eleven years and swears she's due. A small stool in front, the cushion squashed into the exact shape of Mr. Pfennig.

**The gag:** when a Heavy dies against her, the jammed reel jolts loose: JACKPOT. Bells, lights, a fountain of coins. Then the reel clunks back onto the lemon and the sign drops off.

- **At a glance:** the shiniest thing in the room, with a sad lemon in the window.
- **Layers:** `body.png` (the machine and stool), `reel_3.png` (the third reel window strip: lemon, then a row of cherries or 7s above and below so I can spin it), `sign.png` (the taped card), `arm.png` (the lever, so it can yank), `coin.png` (one coin, small canvas is fine; I'll spray hundreds).

### The roulette wheel

A mahogany wheel set into a green felt table. The wood is scuffed bare at 17, where the ball lands far too often. A thin wire runs from under the table along the carpet to a button under the croupier's shoe, and the Pit Boss has her own foot on a second, separate button. Neither knows about the other, which is why it sometimes lands on 17 twice. Chips are stacked high on 17 in front of an empty chair.

- **At a glance:** a wheel on felt; the bare patch at 17 is the detail you notice the second time.
- **Layers:** `table.png` (table, felt, chips, wire), `wheel.png` (the wheel alone, drawn as an ellipse from the side-and-above view, so I can spin it).

### The cashier's cage

A brass teller's cage with a little arched window and a bell. Its bars are bent outward, as if something huge squeezed out. Something got out, not in: last month's auditor, locked in by the Pit Boss during inventory. He found the Sequin fund. Inside, the ledgers are stacked neatly except one torn in half, and a pneumatic tube marked UP sucks banknotes out of the top of the cage into the ceiling. A sign on the window: BACK IN 5 MINUTES, with the 5 corrected to 50 and then to "NEVER".

- **At a glance:** a cage with its bars bulging out.
- **Layers:** `cage.png` (one piece), `banknote.png` (one note, small; I'll make them fly up the tube).

### The Dancer's stage

A small, curved stage with a red velvet curtain that has seen better decades. A spotlight rig hangs over it, and Lenny, the operator, is asleep up there with a bottle, one leg dangling. The light is meant to follow the Dancer but drifts on its own, usually onto the wrong person. A feather boa has been snagged on a hook at the edge of the stage since opening night, and nobody dares move it. Through a gap in the curtain you can just see a rocket gantry and the bottom of a disco ball the size of a bus.

- **At a glance:** a stage with a spotlight that's pointing the wrong way.
- **Layers:** `stage.png` (stage, curtain, the boa and the gap with the gantry behind), `spotlight.png` (the lamp head alone, so it can swing), `lenny.png` (Lenny and his bottle; he'll snore and twitch). I'll make the beam of light itself.
