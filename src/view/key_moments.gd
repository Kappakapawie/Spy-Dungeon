class_name KeyMoments
extends RefCounted
## Picks the moments that deserve comic-book emphasis (ticket 11): big hits,
## crits, saves and deaths. Each gets a caption and a short held frame; the
## view decides how to show them. Reads events only; changes nothing.

## A hit this share of the target's health is a big hit.
const BIG_HIT := 0.2
## A heal on someone below this share of health is a save.
const SAVE_BELOW := 0.25

const CRIT_HOLD := 0.08
const BIG_HOLD := 0.14
const SAVE_HOLD := 0.22
const DEATH_HOLD := 0.35


## {text, hold (seconds), priority, big} or {} for an ordinary event.
static func classify(e: Dictionary, enc: Encounter) -> Dictionary:
	var target := enc.unit(str(e.get("target", "")))
	match str(e["type"]):
		"damage":
			if target == null:
				return {}
			var crit := bool(e.get("crit", false))
			var big := float(e.get("amount", 0.0)) >= target.max_health * BIG_HIT
			if crit and big:
				return _moment("KA-POW!", BIG_HOLD, 3)
			if big:
				return _moment("WHAM!", BIG_HOLD, 2)
			if crit:
				return _moment("POW!", CRIT_HOLD, 1)
		"heal":
			if target == null:
				return {}
			var before := float(e.get("before", target.health - float(e.get("amount", 0.0))))
			if before < target.max_health * SAVE_BELOW and float(e.get("amount", 0.0)) > 0.0:
				return _moment("SAVED!", SAVE_HOLD, 4)
		"revived":
			return _moment("BACK UP!", SAVE_HOLD, 4)
		"downed":
			return _moment("DOWN!", DEATH_HOLD, 5)
		"defeated":
			if target != null and Bosses.IDS.has(target.id):
				return _moment("TAKEDOWN!", DEATH_HOLD, 5)
			return _moment("OUT!", CRIT_HOLD, 1)
	return {}


static func _moment(text: String, hold: float, priority: int) -> Dictionary:
	return {"text": text, "hold": hold, "priority": priority, "big": true}
