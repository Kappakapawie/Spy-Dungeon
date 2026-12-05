class_name StoryBible
extends RefCounted
## The story bible (spec 004, decision 0057): each lair is a villain's lair in
## a campy 1960s-70s spy parody. Every lair has the villain's absurd plan and
## how it shows in the room, a history, henchmen busy at their jobs when the
## agents burst in, props whose stories cross each other, and one reactive
## running-joke prop (0060) that plays a gag on a fight-reading moment near it
## and never changes the fight. Every enemy and boss has a voice of their own,
## with lines for the start of a fight, a kill and their death.
##
## Art briefs are written from this file, and the readable copy for the
## creator is docs/STORY_BIBLE.md. Change both together.


static func lairs() -> Array:
	return [_casino(), _embassy(), _mountain()]


static func lair(id: String) -> Dictionary:
	for l in lairs():
		if str(l["id"]) == id:
			return l
	return {}


## The voice of an enemy or boss by the name the fight shows, or {}.
static func voice(name: String) -> Dictionary:
	var all := voices()
	return all.get(name, {})


## The pose a character strikes at their job when the agents burst in
## ("read", "phone", "deal", "rehearse"), or "" if they have none yet.
static func job_pose(name: String) -> String:
	for l in lairs():
		for j in l["jobs"]:
			if str(j["who"]) == name:
				return str(j.get("pose", ""))
	return ""


static func voices() -> Dictionary:
	var out := {}
	for l in lairs():
		for v in l["voices"]:
			out[str(v["name"])] = v
	return out


# --- The Monte Carlo Casino ---------------------------------------------------

static func _casino() -> Dictionary:
	return {"id": "casino", "villain": "The Dancer",
		"plan": "Operation Mirrorball: every chip lost at the tables is laundered through the cashier's cage into the Sequin, a satellite shaped like a giant disco ball. Once in orbit it will bounce her spotlight onto every world leader at once, and the whole planet will dance to her tune. Literally.",
		"plan_in_room": "Behind the stage curtain, a rocket gantry wears a disco ball the size of a bus. A pneumatic tube marked UP runs from the counting room to the ceiling, sucking banknotes out of sight, and a chalkboard reads SEQUIN FUND: 41 MILLION OF 50.",
		"history": "Built in 1931 by Count Orsini, who lost the whole casino to the Dancer in 1952 in a single hand of baccarat (she was dealing). In the twenty years since, nobody has won the jackpot, the carpet has never been cleaned, and the Count still works the coat check.",
		"jobs": [
			{"who": "Casino Heavy", "pose": "read", "job": "Dragging a sore loser to the door by his collar, or guarding the vault while stuck on the same crossword clue for a week."},
			{"who": "Pit Boss", "pose": "phone", "job": "Yelling at her accountants on the house phone with one foot on the hidden roulette button."},
			{"who": "Card Sharp", "pose": "deal", "job": "Dealing to a table of tourists with eleven aces up his sleeves, and taping a Heavy's knuckles between hands."},
			{"who": "The Dancer", "pose": "rehearse", "job": "Rehearsing on stage while the spotlight wanders off somewhere else."},
		],
		"props": [
			{"id": "lucky_lady", "name": "The Lucky Lady slot machine",
				"story": "Her third reel jammed on a lemon years ago, so she can never pay out. Someone wrote OUT OF ORDER on her, someone crossed it out and wrote STILL OUT OF ORDER. Her coin tray is worn shiny by Mr. Pfennig, an old regular who has fed her every Friday for eleven years and swears she's due.",
				"reactive": {"moment": "kill", "target": "Casino Heavy", "near": 6.0,
					"gag": "A Heavy knocked into her jolts the jammed reel loose: JACKPOT. Bells, lights and a fountain of coins spray across the floor. Then the reel clunks back onto the lemon and the STILL OUT OF ORDER sign drops off."}},
			{"id": "roulette_wheel", "name": "The roulette wheel",
				"story": "The wood is scuffed bare at 17, where the ball lands far too often. A thin wire runs under the carpet to a button under the croupier's shoe, and the Pit Boss has her own foot on a second one. Neither knows about the other, which is why it sometimes lands on 17 twice."},
			{"id": "cashiers_cage", "name": "The cashier's cage",
				"story": "Its bars are bent outward. Something got out, not in: last month's auditor, whom the Pit Boss locked in during inventory. He squeezed out, found the Sequin fund, and is now the body in the vault she keeps mentioning."},
			{"id": "dancers_stage", "name": "The Dancer's stage",
				"story": "Its spotlight is meant to follow her, but the operator, Lenny, is asleep in the rig with a bottle the Card Sharp won for him. The light drifts on its own, usually onto the wrong person. A feather boa snagged on a hook at the edge of the stage has been there since opening night, and nobody dares move it."},
			{"id": "pneumatic_tube", "name": "The UP tube",
				"story": "A brass tube from the counting room to the ceiling that sucks banknotes up to the Sequin. It also sucked up a toupee, two cocktail olives and the Count's best glove. On quiet nights you can hear it wheezing."},
			{"id": "high_roller_table", "name": "The high-roller table",
				"story": "Reserved for a shipping tycoon who never arrives. The Card Sharp keeps a fresh drink and a stacked deck waiting for him every night, and drinks the drink at closing."},
		],
		"voices": [
			{"name": "Casino Heavy", "how": "A hardened gangster who treats every threat as a house rule and is very proud of the carpet.",
				"lines": {"start": ["Youse can leave walkin' or leave in a bucket. House rules.", "Hey! No runnin' on the carpet. It's imported."],
					"kill": ["Nothin' personal. Okay, a little personal.", "Table's closed, pal."],
					"death": ["Tell my ma... the lemon was rigged..."]}},
			{"name": "Pit Boss", "how": "A businesswoman in far too deep, brisk and polite, doing murder like paperwork.",
				"lines": {"start": ["I have a board meeting at nine and a body in the vault. Let's make this quick, darling.", "Do you know what a quarterly report looks like when the quarter has bullet holes?"],
					"kill": ["Put it on the house. No, put it on HIM.", "That's one less line item."],
					"death": ["I was supposed to be a dentist..."]}},
			{"name": "Card Sharp", "how": "An oily smooth-talker who turns everything into a bet and patches people up with playing cards.",
				"lines": {"start": ["Pick a card. Any card. Wrong card.", "Odds are you're dead, friend. I never bet against the odds."],
					"kill": ["House always wins. I am the house's sleeve.", "Hold still, I've stitched worse with a two of clubs."],
					"death": ["Eleven aces... and not one for me..."]}},
			{"name": "The Dancer", "how": "A theatrical diva who thinks every fight is her show and keeps shouting at the spotlight.",
				"lines": {"start": ["Darlings! You're late for the show, and the show is your funeral.", "Spotlight! SPOTLIGHT! Lenny, you drunk, follow ME!"],
					"kill": ["Every man in that front row told me his secrets. You'll tell me yours.", "Encore? No? Pity."],
					"death": ["Don't... let them... dim the lights..."]}},
		]}


# --- The Embassy Ball -----------------------------------------------------------

static func _embassy() -> Dictionary:
	return {"id": "embassy", "villain": "The Gentleman Traitor",
		"plan": "The Toast of the World: at midnight every ambassador at the ball raises a glass of champagne laced with Truth Serum No. 5 and confesses their nation's secrets into the microphones hidden in the canapés. The tapes go to the Syndicate, and the Traitor goes to a very nice island.",
		"plan_in_room": "An ice swan on the buffet sprouts a radio antenna. Under the tablecloth a reel-to-reel recorder turns, its cable running into the punch bowl. The seating chart has every guest crossed out with BUGGED, and a crate of champagne by the kitchen door is stamped DO NOT DRINK, YOU FOOL.",
		"history": "The embassy belongs to the Grand Duchy of Lichtenwald, a country so small its whole army is one man with a trumpet. The Gentleman Traitor has been its ambassador for thirty years, and nobody has noticed he isn't from there. He throws a ball every year, and every year a few guests forget everything they knew.",
		"jobs": [
			{"who": "Embassy Guard", "job": "Standing at attention so long he fell asleep on his feet, or checking invitations against a list of one name."},
			{"who": "Attaché Sharpshooter", "job": "Posing as a waiter, carrying a silver tray with a rifle under the napkin and a champagne bucket full of bullets."},
			{"who": "Poisoner", "job": "Dosing the salmon puffs in the kitchen, and tasting the wrong one by mistake (again)."},
			{"who": "The Old Boys", "job": "Drinking port by the fire and reminiscing about setting fire to the chaplain."},
		],
		"props": [
			{"id": "ice_swan", "name": "The ice swan",
				"story": "A swan carved from a block of ice with a radio antenna where its crown should be; the hidden microphone inside picks up every word at the buffet. It's melting, and the drips have been landing on the Lichtenwald flag all night.",
				"reactive": {"moment": "kill", "near": 3.0,
					"gag": "A kill beside the buffet snaps the swan's head off. It slides across the dance floor, and the microphone inside squeals feedback through every speaker in the ballroom with the loser's last words."}},
			{"id": "chandelier", "name": "The grand chandelier",
				"story": "Two hundred crystals hung from one chain, and the chain has been held together with a sock since the 1958 ball. The Embassy Guard is under orders not to look up."},
			{"id": "punch_bowl", "name": "The punch bowl",
				"story": "The Poisoner marks the poisoned ladle with a little skull. The waiters, who can't read skulls, keep swapping the ladles, which is why the guest list gets shorter every year and so does the waiting staff."},
			{"id": "grand_duke_portrait", "name": "The portrait of the Grand Duke",
				"story": "The Grand Duke's eyes have been cut out so somebody can watch the ballroom from behind it. Nobody knows who. The Phantom Network says it's Agent Nine. There is no Agent Nine."},
			{"id": "coat_check", "name": "The coat check",
				"story": "Twenty-seven identical trench coats, each with a fake moustache in the pocket and a ticket for a guest who doesn't exist. The Phantom Network's whole team, all of them him."},
		],
		"voices": [
			{"name": "Embassy Guard", "how": "A stiff parade-ground guard who recites regulations, including ones he just made up.",
				"lines": {"start": ["HALT! State your name, rank and dinner reservation.", "Regulation fourteen: no running in the ballroom."],
					"kill": ["Regulation fifteen: no dying on the carpet. You are in breach.", "Dismissed. Permanently."],
					"death": ["I was... not permitted... to look up..."]}},
			{"name": "Attaché Sharpshooter", "how": "A snooty head waiter who is offended you think he's a waiter.",
				"lines": {"start": ["Your table is ready, monsieur. It is a coffin.", "I am an attaché. The tray is purely tactical."],
					"kill": ["Canapé? No? A bullet, then.", "I'm afraid the gentleman has checked out."],
					"death": ["Service... is not... included..."]}},
			{"name": "Poisoner", "how": "A cheerful hostess who talks only about recipes and never remembers which ladle is which.",
				"lines": {"start": ["Try the salmon puffs! I made them myself. With hemlock.", "A pinch of arsenic really brings out the flavour."],
					"kill": ["Oh, they loved it. They LOVED it.", "More for the rest of us!"],
					"death": ["Did I use... the left ladle... or the right..."]}},
			{"name": "The Gentleman Traitor", "how": "An upper-class charmer who apologises beautifully for every murder.",
				"lines": {"start": ["Terribly sorry, old chap. Nothing personal. Duke and country, just not this one.", "A toast! To your health. What's left of it."],
					"kill": ["I've been betraying people since prep school. One gets awfully good at it.", "Do excuse the mess. Staff are so hard to find."],
					"death": ["Do tell my tailor... I died in his jacket..."]}},
			{"name": "The Phantom Network", "how": "One man speaking as twenty-seven invented agents, reading their reports from a stack of files.",
				"lines": {"start": ["Agent Fourteen reports you are surrounded. Agent Fourteen is me. So are Fifteen through Twenty-Seven.", "Activate the network! Yes. All of me."],
					"kill": ["You can't fight a man who was never there.", "Agent Three takes the credit. Agent Three is also me."],
					"death": ["Tell... the others... oh. There are no others."]}},
			{"name": "Old Boy Burgess", "how": "Plummy old school chums who treat a gunfight like a rugby match.",
				"lines": {"start": ["I say, Maclean, is that a spy? Jolly good, hit him."],
					"kill": ["Reminds me of the time we set fire to the chaplain!"],
					"death": ["Steady on, old thing..."]}},
		]}


# --- The Mountain Base ----------------------------------------------------------

static func _mountain() -> Dictionary:
	return {"id": "mountain", "villain": "The Admiral",
		"plan": "Operation Cuckoo: the whole mountain is the world's largest cuckoo clock, and the cuckoo is a missile. At noon on the day of the Syndicate's ultimatum (one billion, in gold, in a sack) the doors open and the cuckoo sings. The Admiral has also sold the plans to the people trying to stop him, so he wins either way.",
		"plan_in_room": "A clock face the size of a house is carved into the rock wall, its hands at five to twelve. Giant gears turn behind every wall, a pendulum swings right through the briefing room, and on the launch gantry a missile has a hand-painted beak.",
		"history": "A clockmaker spent forty years carving a cuckoo clock into the mountain, died of the cold, and left it to his cat. The Syndicate bought it at auction from the cat. It still chimes every hour, and the whole base has to wait for the chimes to stop before anyone can hear the orders.",
		"jobs": [
			{"who": "Mountain Commando", "job": "Doing push-ups in the snow in shorts, or oiling the giant gears with a very small can."},
			{"who": "Ridge Sniper", "job": "Lying on a ledge for his eighth hour, sharing a thermos with a goat."},
			{"who": "Radio Operator", "job": "Trying to order a pizza to a mountain that doesn't deliver, with the first-aid kit taped to the radio."},
			{"who": "Ace of Spies", "job": "In the dressing room, trying to decide which of his disguises to be today."},
			{"who": "The Admiral", "job": "Playing chess against himself, and losing on purpose to both sides."},
		],
		"props": [
			{"id": "pendulum", "name": "The pendulum",
				"story": "It swings through the briefing room every two seconds. Someone painted a yellow line where it clips the Mountain Commando who always stands there, and he still stands there."},
			{"id": "clock_face", "name": "The great clock face",
				"story": "Its hands are the countdown to the launch, and its little wooden door is where the cuckoo should come out; the real cuckoo is on the gantry, so the clockmaker's original wooden bird is left in there, still on duty, furious about it.",
				"reactive": {"moment": "kill", "near": 4.0,
					"gag": "A kill near the clock sends the little wooden door flying open. The clockmaker's old cuckoo pops out, squawks CUCKOO once for every enemy down, and slams the door again."}},
			{"id": "disguise_wardrobe", "name": "Ace of Spies' wardrobe",
				"story": "Three hangers are empty: the Count, the Diplomat and the Sailor. The rest hold costumes he's too proud to admit didn't work, including a nun, a lighthouse and a very convincing horse."},
			{"id": "snow_cat", "name": "The snow cat",
				"story": "The base's only vehicle, with three hundred tally marks scratched on the door, one for every time it failed to start. The Radio Operator has radioed for a mechanic every day. The radio is also broken."},
			{"id": "chessboard", "name": "The Admiral's chessboard",
				"story": "He plays both sides, white for the Syndicate and black for whoever's trying to stop it. Black is winning, and he's fine with that."},
		],
		"voices": [
			{"name": "Mountain Commando", "how": "A gung-ho drill instructor who loves the cold and counts everything out loud.",
				"lines": {"start": ["Cold? This is shorts weather!", "One hundred push-ups, then I kill you. Ninety-nine..."],
					"kill": ["I've wrestled bears up here. The bears filed a complaint.", "Drop and give me zero. You're done."],
					"death": ["Tell the bears... I said sorry..."]}},
			{"name": "Ridge Sniper", "how": "A laconic, bored marksman who talks in clipped two-word sentences.",
				"lines": {"start": ["Got you. Probably.", "Wind's left. You're dead."],
					"kill": ["Eight hours. Worth it.", "Goat saw nothing."],
					"death": ["Should've. Stayed. Home."]}},
			{"name": "Radio Operator", "how": "A jittery radio man who wraps every sentence in radio protocol and gets it wrong.",
				"lines": {"start": ["Base, this is Base. Over. Wait, I'm Base.", "Mayday, mayday! No, sorry, it's Tuesday."],
					"kill": ["Hold still, the manual says... page forty... page forty is missing.", "Base, we got one! Over! Out! Hooray!"],
					"death": ["This is Base... signing... over... and out..."]}},
			{"name": "Ace of Spies", "how": "A master of disguise whose voice changes with every costume: an old count, a smarmy diplomat, a salty sailor.",
				"lines": {"start": ["Welcome to my mountain. Do mind the bodies.", "Let us negotiate. I'll go first: die."],
					"kill": ["Ahoy! Wrong disguise, but ahoy anyway!", "Another one for the wardrobe."],
					"death": ["Which one of me... lost?"]}},
			{"name": "The Admiral", "how": "A dry chess master who plays both sides and is never surprised.",
				"lines": {"start": ["I have betrayed better men than you before breakfast. I had eggs.", "Guards. Do something guard-like."],
					"kill": ["Check. For both of us, technically.", "As I planned. Or as I planned for you to plan."],
					"death": ["Well played. By whom, I'm not entirely sure."]}},
			{"name": "Admiral's Guard", "how": "An eager bodyguard who never knows which side they're on today.",
				"lines": {"start": ["Sir, yes sir! Which side are we on today, sir?"],
					"kill": ["Got him, sir! He was one of ours? Oh."],
					"death": ["Permission to... lie down... sir..."]}},
		]}
