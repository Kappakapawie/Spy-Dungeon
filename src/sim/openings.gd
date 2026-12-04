class_name Openings
extends RefCounted
## Openings (spec 003): a state one agent leaves on an enemy that any agent's
## exploit can cash in. There is one of each opening per enemy, whoever left
## it. Durations follow crowd control in comparable games: Divinity: Original
## Sin 2's statuses last one or two rounds (6-12 s), WoW's Blind about 10 s;
## we keep them short so an opening asks for a quick answer. Ticket 003/03
## tunes the setups and exploits that use them.

const LIST := {
	"doused": {"name": "Doused", "duration": 8.0, "marker": "drip",
		"description": "Soaked in petrol: fire and sparks hit far harder."},
	"blinded": {"name": "Blinded", "duration": 6.0, "marker": "flash",
		"description": "Blinded by a flash: deals 50% less damage."},
	"off_balance": {"name": "Off balance", "duration": 6.0, "marker": "tilt",
		"description": "Knocked off balance: open to a takedown."},
	"marked": {"name": "Marked", "duration": 8.0, "marker": "crosshair",
		"description": "Cover blown: a sniper or a planted shot finds the mark."},
	"asleep": {"name": "Asleep", "duration": 8.0, "marker": "zzz",
		"description": "Asleep: does nothing until hurt, except by an exploit."},
}
const IDS := ["doused", "blinded", "off_balance", "marked", "asleep"]
## Blinded enemies deal this share of their damage.
const BLINDED_DAMAGE := 0.5


static func exists(id: String) -> bool:
	return LIST.has(id)


static func name_of(id: String) -> String:
	return str(LIST.get(id, {}).get("name", id))


static func duration(id: String) -> float:
	return float(LIST.get(id, {}).get("duration", 0.0))


static func marker(id: String) -> String:
	return str(LIST.get(id, {}).get("marker", ""))


static func description(id: String) -> String:
	return str(LIST.get(id, {}).get("description", ""))


## The effect an opening is kept as on the enemy.
static func effect(id: String, seconds: float, source: String) -> SimEffect:
	var e := SimEffect.from_dict({"id": id, "name": name_of(id), "kind": "opening",
		"duration": seconds if seconds > 0.0 else duration(id), "harmful": true}, source)
	return e
