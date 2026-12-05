class_name FightReport
extends RefCounted
## Turns a finished encounter into what the creator needs to say why it went
## well or badly (goal G1): per-agent numbers, up to three key moments in plain
## words, and a recap of the last ten seconds before an agent went down.

const MAX_KEY_MOMENTS := 3
const RECAP_SECONDS := 10.0
## A heal on someone below this share of their health counts as a save.
const SAVE_BELOW := 0.3


## {agents: {id: {name, damage, healing, taken, interrupts, dispels, downed}},
##  key_moments: [String], seconds: float}
static func summarize(enc: Encounter, player_id: String) -> Dictionary:
	var agents := {}
	# Pets' damage counts for the agent who brought them.
	var owners := {}
	for e in enc.events_of_type("summoned"):
		owners[str(e["target"])] = str(e["source"])
	for u in enc.units:
		if u.team == SimUnit.Team.AGENTS and not u.is_pet:
			agents[u.id] = {"name": u.display_name, "class": u.class_id, "damage": 0.0, "healing": 0.0, "taken": 0.0,
				"interrupts": 0, "dispels": 0, "downed": false}
	for e in enc.events:
		var src := str(owners.get(str(e.get("source", "")), e.get("source", "")))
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
		"best_moments": best_moments(enc)}


## Each agent's best moment (spec 003, ticket 09), so support gets credit too:
## {agent id: {kind, text, tick}}. Kinds, best first: a signature kill, a combo
## (payoff) or the setup for one, a save, an interrupt, crowd control, a
## signature hit, else the agent's biggest hit or heal.
static func best_moments(enc: Encounter) -> Dictionary:
	var owners := {}
	for e in enc.events_of_type("summoned"):
		owners[str(e["target"])] = str(e["source"])
	var agents := {}
	var signatures := {}
	for u in enc.units:
		if u.team == SimUnit.Team.AGENTS and not u.is_pet:
			agents[u.id] = true
			var skills: Dictionary = ClassKits.kit(u.class_id).get("skills", {}) if u.class_id != "" else {}
			signatures[u.id] = skills.keys().filter(func(id): return bool(skills[id].get("signature", false)))
	var best := {}
	var kills := {}
	for e in enc.events_of_type("defeated"):
		kills[str(e["target"])] = int(e["tick"])
	var killed := func(target: String, tick: int) -> bool:
		return kills.has(target) and absi(int(kills[target]) - tick) <= CinematicDirector.SAME_MOMENT_TICKS
	for e in enc.events:
		var src := str(owners.get(str(e.get("source", "")), e.get("source", "")))
		var dst := str(e.get("target", ""))
		var tick := int(e["tick"])
		var ability := _ability_name(enc, str(e.get("source", "")), str(e.get("ability", "")))
		match str(e["type"]):
			"combo":
				var setup := str(e.get("setup", src))
				var opening := Openings.name_of(str(e["opening"])) if Openings.exists(str(e["opening"])) else str(e["opening"])
				var kill: bool = killed.call(dst, tick)
				var tail := ", and it was a kill" if kill else ""
				_credit(best, agents, src, "combo", 60 + (10 if kill else 0), tick,
					"Cashed in %s on %s with %s%s." % [opening, _name(enc, dst), ability, tail])
				if setup != src:
					_credit(best, agents, setup, "setup", 58 + (10 if kill else 0), tick,
						"Left %s on %s for %s's %s%s." % [opening, _name(enc, dst), _name(enc, src), ability, tail])
			"damage":
				if agents.has(src) and not agents.has(dst):
					if (signatures.get(src, []) as Array).has(str(e.get("ability", ""))):
						var kill: bool = killed.call(dst, tick)
						_credit(best, agents, src, "signature", 75 if kill else 30, tick,
							"%s hit %s for %d%s." % [ability, _name(enc, dst), roundi(float(e["amount"])), ", a kill" if kill else ""])
					else:
						_credit(best, agents, src, "hit", 1.0 + float(e["amount"]) / 100000.0, tick,
							"Hit %s for %d with %s." % [_name(enc, dst), roundi(float(e["amount"])), ability])
			"heal":
				var target := enc.unit(dst)
				if agents.has(src) and target != null and float(e["amount"]) > 0.0:
					var before := float(e.get("before", target.max_health)) / maxf(target.max_health, 1.0)
					if before < SAVE_BELOW and src != dst:
						_credit(best, agents, src, "save", 50 + (1.0 - before) * 5.0, tick,
							"Saved %s at %d%% health with %s." % [_name(enc, dst), roundi(before * 100.0), ability])
					else:
						_credit(best, agents, src, "heal", 1.0 + float(e["amount"]) / 100000.0, tick,
							"Healed %s for %d with %s." % [_name(enc, dst), roundi(float(e["amount"])), ability])
			"effect_applied":
				if agents.has(src) and bool(e.get("absorb", false)) and agents.has(dst) and src != dst and float(e.get("health", 1.0)) < SAVE_BELOW:
					_credit(best, agents, src, "save", 50 + (1.0 - float(e.get("health", 1.0))) * 5.0, tick,
						"Shielded %s at %d%% health with %s." % [_name(enc, dst), roundi(float(e["health"]) * 100.0), str(e.get("name", ""))])
				elif agents.has(src) and bool(e.get("disables", false)) and not agents.has(dst) and not Openings.exists(str(e.get("effect", ""))):
					_credit(best, agents, src, "control", 35, tick, "Locked down %s with %s." % [_name(enc, dst), str(e.get("name", ""))])
			"interrupted":
				if agents.has(src):
					_credit(best, agents, src, "interrupt", 40, tick,
						"Stopped %s's %s." % [_name(enc, dst), _ability_name(enc, dst, str(e.get("ability", "")))])
	for id in best:
		best[id].erase("score")
	return best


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
				if str(e["source"]) == player_id and bool(e.get("crit", false)) and float(e["amount"]) >= 250.0:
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
