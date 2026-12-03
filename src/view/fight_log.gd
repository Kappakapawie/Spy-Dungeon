class_name FightLog
extends RefCounted
## Turns encounter events into plain-language log lines.


static func timestamp(tick: int) -> String:
	var seconds := tick * Encounter.TICK
	return "%d:%04.1f" % [int(seconds) / 60, fmod(seconds, 60.0)]


static func line(e: Dictionary, enc: Encounter) -> String:
	var text := describe(e, enc)
	return "" if text == "" else "[%s] %s" % [timestamp(int(e["tick"])), text]


static func describe(e: Dictionary, enc: Encounter) -> String:
	var src := _name(enc, e.get("source", ""))
	var dst := _name(enc, e.get("target", ""))
	match str(e["type"]):
		"damage":
			var crit := " (critical)" if bool(e.get("crit", false)) else ""
			return "%s hits %s with %s for %d%s" % [src, dst, _ability(enc, e), roundi(float(e["amount"])), crit]
		"heal":
			return "%s heals %s with %s for %d" % [src, dst, _ability(enc, e), roundi(float(e["amount"]))]
		"ability_used":
			var u := enc.unit(str(e["source"]))
			var ab: SimAbility = u.ability(str(e["ability"])) if u != null else null
			if ab != null and ab.cast_time > 0.0:
				return "%s starts %s on %s" % [src, ab.display_name, dst]
			return ""
		"rule_fired":
			var label := str(e.get("label", ""))
			return "%s follows rule %d%s" % [src, int(e["rule"]) + 1, ": " + label if label != "" else ""]
		"taunt":
			return "%s taunts %s" % [src, dst]
		"target_changed":
			return "%s turns on %s" % [src, dst]
		"downed":
			return "%s is down!" % dst
		"defeated":
			return "%s is defeated" % dst
		"victory":
			return "The team wins the fight."
		"wipe":
			return "The team is wiped out."
		"timeout":
			return "The fight ran out of time."
	return ""


static func _name(enc: Encounter, unit_id: Variant) -> String:
	var u := enc.unit(str(unit_id))
	return u.display_name if u != null else ""


static func _ability(enc: Encounter, e: Dictionary) -> String:
	var u := enc.unit(str(e.get("source", "")))
	var ab: SimAbility = u.ability(str(e.get("ability", ""))) if u != null else null
	return ab.display_name if ab != null else str(e.get("ability", ""))
