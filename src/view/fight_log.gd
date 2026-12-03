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
		"interrupted":
			return "%s interrupts %s's %s" % [src, dst, _ability_of(enc, str(e["target"]), str(e["ability"]))]
		"dispelled":
			return "%s purges %s from %s" % [src, str(e.get("name", "")), dst]
		"revived":
			return "%s is back on their feet" % dst
		"effect_applied":
			if src == "" or src == dst:
				return "%s gains %s" % [dst, str(e.get("name", ""))]
			return "%s puts %s on %s" % [src, str(e.get("name", "")), dst]
		"threat_dropped":
			return "%s slips out of the enemies' attention" % src
		"phase_change":
			return "Disguise change: %s" % str(e.get("name", ""))
		"summoned":
			return "%s brings in %s" % [src, str(e.get("name", ""))]
		"enraged":
			return "%s is ENRAGED!" % dst
		"zone_created":
			return "%s sets the ground on fire" % src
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


## Whether an event belongs in the short, readable log: decisions, counters,
## danger and outcomes rather than every hit.
static func is_notable(e: Dictionary, enc: Encounter, player_id: String) -> bool:
	match str(e["type"]):
		"rule_fired":
			# Only the player's rules that react to something; "always" rules are the baseline.
			if str(e["source"]) != player_id:
				return false
			var agent := enc.unit(player_id)
			var index := int(e["rule"])
			return agent != null and index < agent.rules.size() \
				and agent.rules[index].condition != SimRule.Condition.ALWAYS
		"interrupted", "dispelled", "revived", "taunt", "downed", "defeated", "victory", "wipe", "timeout", "threat_dropped":
			return true
		"phase_change", "summoned", "enraged", "zone_created":
			return true
		"target_changed":
			var target := enc.unit(str(e["target"]))
			return target != null and not target.is_tank
		"effect_applied":
			var target := enc.unit(str(e["target"]))
			if target == null:
				return false
			var harmful := bool(e.get("harmful", false))
			# Harm on agents is danger; a buff or control effect from an agent is a decision.
			return harmful if target.team == SimUnit.Team.AGENTS else str(e.get("source", "")) != ""
		"damage":
			return bool(e.get("crit", false)) and float(e["amount"]) >= 150.0
	return false


## A colour for the log line: gold for the player, green for saves and
## counters, red for danger, grey for the rest.
static func color(e: Dictionary, enc: Encounter, player_id: String) -> Color:
	if str(e.get("source", "")) == player_id:
		return Color("ffd23f")
	match str(e["type"]):
		"interrupted", "dispelled", "revived", "victory", "taunt":
			return Color("7fd17f")
		"downed", "wipe", "target_changed", "enraged", "zone_created", "phase_change", "summoned":
			return Color("ff6b5b")
		"effect_applied":
			var target := enc.unit(str(e["target"]))
			if target != null and target.team == SimUnit.Team.AGENTS and bool(e.get("harmful", false)):
				return Color("ff6b5b")
	return Color(1, 1, 1, 0.7)


static func _ability_of(enc: Encounter, unit_id: String, ability_id: String) -> String:
	var u := enc.unit(unit_id)
	var ab: SimAbility = u.ability(ability_id) if u != null else null
	return ab.display_name if ab != null else ability_id


static func _name(enc: Encounter, unit_id: Variant) -> String:
	var u := enc.unit(str(unit_id))
	return u.display_name if u != null else ""


static func _ability(enc: Encounter, e: Dictionary) -> String:
	var u := enc.unit(str(e.get("source", "")))
	var ab: SimAbility = u.ability(str(e.get("ability", ""))) if u != null else null
	return ab.display_name if ab != null else str(e.get("ability", "")).capitalize()
