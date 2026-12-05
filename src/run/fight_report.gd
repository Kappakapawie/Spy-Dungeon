class_name FightReport
extends RefCounted
## Turns a finished encounter into what the creator needs to say why it went
## well or badly (goal G1): per-agent numbers, up to three key moments in plain
## words, and a recap of the last ten seconds before an agent went down.

const MAX_KEY_MOMENTS := 3
const RECAP_SECONDS := 10.0
## A heal on someone below this share of their health counts as a save (the
## fight reading's, so every screen agrees).
const SAVE_BELOW := FightReading.SAVE_BELOW


## {agents: {id: {name, damage, healing, taken, interrupts, dispels, downed}},
##  key_moments: [String], seconds: float}
static func summarize(enc: Encounter, player_id: String) -> Dictionary:
	var agents := {}
	# Pets' work counts for the agent who brought them.
	var reading := FightReading.read(enc)
	for u in enc.units:
		if u.team == SimUnit.Team.AGENTS and not u.is_pet:
			agents[u.id] = {"name": u.display_name, "class": u.class_id, "damage": 0.0, "healing": 0.0, "taken": 0.0,
				"interrupts": 0, "dispels": 0, "downed": false}
	for e in enc.events:
		var src := reading.owner_of(str(e.get("source", "")))
		var dst := str(e.get("target", ""))
		match str(e["type"]):
			"damage":
				if agents.has(src) and not agents.has(dst):
					agents[src]["damage"] += float(e["amount"])
				if agents.has(dst):
					agents[dst]["taken"] += float(e["amount"])
			"heal":
				if agents.has(src):
					agents[src]["healing"] += float(e["amount"])
			"interrupted":
				if agents.has(src):
					agents[src]["interrupts"] += 1
			"dispelled":
				if agents.has(src):
					agents[src]["dispels"] += 1
			"downed":
				if agents.has(dst):
					agents[dst]["downed"] = true
	return {"agents": agents, "key_moments": key_moments(enc, player_id), "seconds": enc.time(),
		"best_moments": best_moments(enc, reading)}


## Each agent's best moment (spec 003, ticket 09), so support gets credit too:
## {agent id: {kind, text, tick}}. Kinds, best first: a signature kill, a combo
## (payoff) or the setup for one, a save, an interrupt, crowd control, a
## signature hit, else the agent's biggest hit or heal.
static func best_moments(enc: Encounter, reading: FightReading = null) -> Dictionary:
	if reading == null:
		reading = FightReading.read(enc)
	var agents := {}
	for u in enc.units:
		if u.team == SimUnit.Team.AGENTS and not u.is_pet:
			agents[u.id] = true
	var best := {}
	for m in reading.moments:
		var src := str(m["source"])
		var dst := str(m["target"])
		var tick := int(m["tick"])
		var ability := _ability_name(enc, str(m["actor"]), str(m.get("ability", "")))
		match str(m["kind"]):
			"combo":
				var setup := str(m["setup"])
				var opening := Openings.name_of(str(m["opening"])) if Openings.exists(str(m["opening"])) else str(m["opening"])
				var kill := bool(m["kill"]) or _killed_soon(reading, dst, tick)
				var tail := ", and it was a kill" if kill else ""
				_credit(best, agents, src, "combo", 60 + (10 if kill else 0), tick,
					"Cashed in %s on %s with %s%s." % [opening, _name(enc, dst), ability, tail])
				if setup != src:
					_credit(best, agents, setup, "setup", 58 + (10 if kill else 0), tick,
						"Left %s on %s for %s's %s%s." % [opening, _name(enc, dst), _name(enc, src), ability, tail])
			"signature_hit":
				if not reading.is_agent(dst):
					var kill := _killed_soon(reading, dst, tick)
					_credit(best, agents, src, "signature", 75 if kill else 30, tick,
						"%s hit %s for %d%s." % [ability, _name(enc, dst), roundi(float(m["amount"])), ", a kill" if kill else ""])
				else:
					_credit(best, agents, src, "signature", 30, tick,
						"%s healed %s for %d." % [ability, _name(enc, dst), roundi(float(m["amount"]))])
			"save":
				if not bool(m["self"]):
					var how := "Shielded" if bool(m["shield"]) else "Saved"
					var with_what := str(m.get("name", "")) if bool(m["shield"]) else ability
					_credit(best, agents, src, "save", 50 + (1.0 - float(m["before"])) * 5.0, tick,
						"%s %s at %d%% health with %s." % [how, _name(enc, dst), roundi(float(m["before"]) * 100.0), with_what])
			"control":
				_credit(best, agents, src, "control", 35, tick, "Locked down %s with %s." % [_name(enc, dst), str(m["name"])])
			"interrupt":
				_credit(best, agents, src, "interrupt", 40, tick,
					"Stopped %s's %s." % [_name(enc, dst), _ability_name(enc, dst, str(m["ability"]))])
	# With nothing better, the agent's biggest hit or heal.
	for id in agents:
		var hit := reading.biggest(str(id), "damage")
		if not hit.is_empty():
			_credit(best, agents, str(id), "hit", 1.0 + float(hit["amount"]) / 100000.0, int(hit["tick"]),
				"Hit %s for %d with %s." % [_name(enc, hit["target"]), roundi(float(hit["amount"])), _ability_name(enc, str(hit["actor"]), str(hit["ability"]))])
		var heal := reading.biggest(str(id), "heal")
		if not heal.is_empty():
			_credit(best, agents, str(id), "heal", 1.0 + float(heal["amount"]) / 100000.0, int(heal["tick"]),
				"Healed %s for %d with %s." % [_name(enc, heal["target"]), roundi(float(heal["amount"])), _ability_name(enc, str(heal["actor"]), str(heal["ability"]))])
	for id in best:
		best[id].erase("score")
	return best


## Whether the target fell in the same moment (a kill can come just after the
## hit that set it up).
static func _killed_soon(reading: FightReading, target: String, tick: int) -> bool:
	for k in reading.moments_of("kill"):
		if str(k["target"]) == target and absi(int(k["tick"]) - tick) <= FightReading.SAME_MOMENT_TICKS:
			return true
	return false


static func _credit(best: Dictionary, agents: Dictionary, id: String, kind: String, score: float, tick: int, text: String) -> void:
	if not agents.has(id):
		return
	if best.has(id) and float(best[id]["score"]) >= score:
		return
	best[id] = {"kind": kind, "score": score, "tick": tick, "text": text}


## Up to three moments, most important first, each one sentence.
static func key_moments(enc: Encounter, player_id: String) -> Array[String]:
	var scored: Array = []  # [priority, tick, text]
	for e in enc.events:
		var src := _name(enc, e.get("source", ""))
		var dst := _name(enc, e.get("target", ""))
		var tick := int(e["tick"])
		match str(e["type"]):
			"downed":
				var killer := _last_hit(enc, str(e["target"]), tick)
				var priority := 100 if str(e["target"]) == player_id else 90
				scored.append([priority, tick, "%s went down at %s to %s." % [dst, FightLog.timestamp(tick), killer]])
			"revived":
				scored.append([85, tick, "%s got back on their feet." % dst])
			"interrupted":
				var stopped := _ability_name(enc, str(e["target"]), str(e["ability"]))
				var priority := 70 if str(e["source"]) == player_id else 60
				scored.append([priority, tick, "%s stopped %s's %s." % [src, dst, stopped]])
			"dispelled":
				scored.append([65, tick, "%s purged %s from %s." % [src, str(e.get("name", "")), dst]])
			"target_changed":
				var victim := enc.unit(str(e["target"]))
				if victim != null and not victim.is_tank:
					scored.append([55, tick, "%s pulled %s off the tank." % [dst, src]])
			"phase_change":
				scored.append([50, tick, "The boss changed disguise: %s." % str(e.get("name", ""))])
			"enraged":
				scored.append([95, tick, "%s enraged: the fight went on too long." % dst])
			"damage":
				# A critical big hit, as the fight reading means it.
				var struck := enc.unit(str(e["target"]))
				if str(e["source"]) == player_id and bool(e.get("crit", false)) and struck != null 						and float(e["amount"]) >= struck.max_health * FightReading.BIG_HIT:
					scored.append([40, tick, "%s landed a %d-point critical hit." % [src, roundi(float(e["amount"]))]])
	# Most important first; among equals, the earliest. Each sentence once.
	scored.sort_custom(func(a, b): return a[0] > b[0] or (a[0] == b[0] and a[1] < b[1]))
	var moments: Array[String] = []
	for entry in scored:
		var text := str(entry[2])
		if not moments.has(text):
			moments.append(text)
		if moments.size() >= MAX_KEY_MOMENTS:
			break
	return moments


## What each of an agent's rules did in the fight (ticket 002/04), in rule
## order: [{index, label, fired, damage, healing, saves, interrupts, text}].
## Damage and healing count toward the rule that last started that ability;
## instant effects (interrupts) toward the rule that fired just before. A heal
## landing on someone below SAVE_BELOW of their health counts as a save.
static func rule_summary(enc: Encounter, unit_id: String) -> Array:
	var u := enc.unit(unit_id)
	if u == null:
		return []
	var rows: Array = []
	for i in u.rules.size():
		var label := u.rules[i].label if u.rules[i].label != "" else u.rules[i].ability_id
		rows.append({"index": i, "label": label, "fired": 0, "damage": 0.0, "healing": 0.0, "saves": 0, "interrupts": 0})
	var by_ability := {}
	var last_rule := -1
	for e in enc.events:
		if str(e.get("source", "")) != unit_id:
			continue
		match str(e["type"]):
			"rule_fired":
				last_rule = int(e["rule"])
				by_ability[str(e["ability"])] = last_rule
				rows[last_rule]["fired"] += 1
			"damage":
				var r := int(by_ability.get(str(e.get("ability", "")), -1))
				if r >= 0:
					rows[r]["damage"] += float(e["amount"])
			"heal":
				var r := int(by_ability.get(str(e.get("ability", "")), -1))
				if r >= 0:
					rows[r]["healing"] += float(e["amount"])
					var patient := enc.unit(str(e["target"]))
					if patient != null and float(e.get("before", patient.max_health)) < patient.max_health * SAVE_BELOW:
						rows[r]["saves"] += 1
			"interrupted":
				if last_rule >= 0:
					rows[last_rule]["interrupts"] += 1
	for row in rows:
		row["text"] = _rule_text(row)
	return rows


## One line for the short card: "Rules fired: 1 ×2, 3 ×9 · never: 2, 4".
static func rule_line(summary: Array) -> String:
	var fired: PackedStringArray = []
	var never: PackedStringArray = []
	var saves := 0
	for row in summary:
		if int(row["fired"]) > 0:
			fired.append("%d ×%d" % [int(row["index"]) + 1, int(row["fired"])])
		else:
			never.append(str(int(row["index"]) + 1))
		saves += int(row["saves"])
	var line := "Rules fired: " + (", ".join(fired) if not fired.is_empty() else "none")
	if not never.is_empty():
		line += "  ·  never fired: " + ", ".join(never)
	if saves > 0:
		line += "  ·  %d save%s" % [saves, "" if saves == 1 else "s"]
	return line


static func _rule_text(row: Dictionary) -> String:
	var head := "Rule %d \"%s\"" % [int(row["index"]) + 1, str(row["label"])]
	if int(row["fired"]) == 0:
		return head + ": never fired"
	var parts: PackedStringArray = ["fired %d×" % int(row["fired"])]
	if float(row["damage"]) >= 1.0:
		parts.append("%d damage" % roundi(float(row["damage"])))
	if float(row["healing"]) >= 1.0:
		parts.append("healed %d" % roundi(float(row["healing"])))
	if int(row["saves"]) > 0:
		parts.append("%d save%s" % [int(row["saves"]), "" if int(row["saves"]) == 1 else "s"])
	if int(row["interrupts"]) > 0:
		parts.append("stopped %d cast%s" % [int(row["interrupts"]), "" if int(row["interrupts"]) == 1 else "s"])
	return head + ": " + " · ".join(parts)


## Sums rule summaries over the fights of a node (same rules, same order).
static func merge_rules(total: Array, more: Array) -> Array:
	if total.size() != more.size():
		return more.duplicate(true)
	var merged: Array = []
	for i in total.size():
		var row: Dictionary = (total[i] as Dictionary).duplicate()
		for key in ["fired", "damage", "healing", "saves", "interrupts"]:
			row[key] = row[key] + more[i][key]
		row["text"] = _rule_text(row)
		merged.append(row)
	return merged


## What hit an agent in the ten seconds before it went down, and a hint on
## what might have prevented it. Empty if the agent never went down.
static func death_recap(enc: Encounter, unit_id: String) -> Dictionary:
	var down_tick := -1
	for e in enc.events_of_type("downed"):
		if e["target"] == unit_id:
			down_tick = int(e["tick"])
	if down_tick < 0:
		return {}
	var from_tick := down_tick - roundi(RECAP_SECONDS * Encounter.TICKS_PER_SECOND)
	var lines: Array[String] = []
	var total := 0.0
	var healed := 0.0
	var by_source := {}
	for e in enc.events:
		var tick := int(e["tick"])
		if tick < from_tick or tick > down_tick or str(e.get("target", "")) != unit_id:
			continue
		match str(e["type"]):
			"damage":
				total += float(e["amount"])
				var src := _name(enc, e.get("source", ""))
				by_source[src] = float(by_source.get(src, 0.0)) + float(e["amount"])
				lines.append(FightLog.line(e, enc))
			"heal":
				healed += float(e["amount"])
				lines.append(FightLog.line(e, enc))
	return {
		"unit": unit_id,
		"killer": _last_hit(enc, unit_id, down_tick),
		"lines": lines,
		"damage": total,
		"healing": healed,
		"hint": _hint(enc, unit_id, down_tick, by_source, healed),
	}


static func _hint(enc: Encounter, unit_id: String, down_tick: int, by_source: Dictionary, healed: float) -> String:
	var victim := enc.unit(unit_id)
	# The tank fell first: with nobody holding the enemies, everyone else follows.
	if victim != null and not victim.is_tank:
		for e in enc.events_of_type("downed"):
			var fallen := enc.unit(str(e["target"]))
			if fallen != null and fallen.is_tank and int(e["tick"]) < down_tick:
				return "The tank went down first, and with nobody holding the enemies the rest followed. Keep the tank alive: healing, shields, Shield Wall, or fewer enemies at once."
	# Pulled aggro: an enemy turned on a non-tank shortly before it went down.
	if victim != null and not victim.is_tank:
		for e in enc.events_of_type("target_changed"):
			if e["target"] == unit_id and int(e["tick"]) >= down_tick - 100:
				return "An enemy turned on them. Less threat (Feint, Fade, a lower-damage opener) or a faster taunt would have kept it on the tank."
	for e in enc.events_of_type("effect_applied"):
		if e["target"] == unit_id and int(e["tick"]) >= down_tick - 100 and str(e["effect"]) in ["poisoned_toast"]:
			return "Poisoned Toast cut their healing. Shields and defensive cooldowns work where heals don't."
	var healers := 0
	for u in enc.units:
		if u.team == SimUnit.Team.AGENTS and u.role == "healer" and u.is_alive():
			healers += 1
			if u.resource_kind == SimUnit.ResourceKind.MANA and u.resource < u.max_resource * 0.1:
				return "The healer was out of mana. More mana (Intellect, Wits, Meditation) or a shorter fight would help."
	if healers == 0:
		return "Nobody was left to heal them."
	if healed < 1.0:
		return "They took damage with no healing at all. Check the healer's rules reach them."
	if by_source.size() >= 2:
		return "Several enemies hit them at once. Crowd control or a defensive cooldown buys time."
	return "The damage outpaced the healing. A defensive cooldown, a shield or more Stamina would help."


static func _last_hit(enc: Encounter, unit_id: String, at_tick: int) -> String:
	var last := "unknown causes"
	for e in enc.events_of_type("damage"):
		if e["target"] == unit_id and int(e["tick"]) <= at_tick:
			var src := _name(enc, e.get("source", ""))
			var ab := _ability_name(enc, str(e.get("source", "")), str(e.get("ability", "")))
			last = "%s's %s" % [src, ab] if src != "" else ab
	return last


static func _name(enc: Encounter, unit_id: Variant) -> String:
	var u := enc.unit(str(unit_id))
	return u.display_name if u != null else ""


static func _ability_name(enc: Encounter, unit_id: String, ability_id: String) -> String:
	var u := enc.unit(unit_id)
	var ab: SimAbility = u.ability(ability_id) if u != null else null
	return ab.display_name if ab != null else ability_id.capitalize()
