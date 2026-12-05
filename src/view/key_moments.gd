class_name KeyMoments
extends RefCounted
## Picks the moments that deserve comic-book emphasis (ticket 11): big hits,
## crits, saves and deaths. Each gets a caption and a short held frame; the
## view decides how to show them. Reads the fight reading's moments only.

const CRIT_HOLD := 0.08
const BIG_HOLD := 0.14
const SAVE_HOLD := 0.22
const DEATH_HOLD := 0.35


## One raw event read on its own: {text, hold (seconds), priority, big} or {}.
static func classify(e: Dictionary, enc: Encounter) -> Dictionary:
	var best := {}
	for m in FightReading.for_encounter(enc).feed(e):
		var found := of(m)
		if not found.is_empty() and (best.is_empty() or int(found["priority"]) > int(best["priority"])):
			best = found
	return best


## A moment from the fight reading as a caption and held frame, or {}.
## What counts as a big hit or a save is the reading's (FightReading).
static func of(m: Dictionary) -> Dictionary:
	match str(m["kind"]):
		"big_hit":
			return _moment("KA-POW!", BIG_HOLD, 3) if bool(m["crit"]) else _moment("WHAM!", BIG_HOLD, 2)
		"crit":
			return _moment("POW!", CRIT_HOLD, 1)
		"save":
			return _moment("SAVED!", SAVE_HOLD, 4)
		"revived":
			return _moment("BACK UP!", SAVE_HOLD, 4)
		"downed":
			return _moment("DOWN!", DEATH_HOLD, 5)
		"kill":
			return _moment("TAKEDOWN!", DEATH_HOLD, 5) if bool(m["boss"]) else _moment("OUT!", CRIT_HOLD, 1)
	return {}


static func _moment(text: String, hold: float, priority: int) -> Dictionary:
	return {"text": text, "hold": hold, "priority": priority, "big": true}
