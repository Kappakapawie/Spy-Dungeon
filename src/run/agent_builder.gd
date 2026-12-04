class_name AgentBuilder
extends RefCounted
## Turns a build (class, level, role, talents, learned skills) into a unit
## dictionary the Encounter can run.
##
## Spec keys: class (required), id, name, level (1), role (kit default),
## talents ([]), skills (learned skills, []), slotted (optional full list of
## slotted skills, max 6), gear (equipped items, []), rules (optional
## override), x, y.

const MAX_SLOTTED := 6
## Health, armor, mana and weapon damage grow by this much per level.
const LEVEL_GROWTH := 0.08
const POWER_PER_LEVEL := 5.0


static func build(spec: Dictionary) -> Dictionary:
	var class_id := str(spec["class"])
	var kit := ClassKits.kit(class_id)
	var level := int(spec.get("level", 1))
	var role := str(spec.get("role", kit["default_role"]))
	var role_data: Dictionary = kit["roles"].get(role, {})
	var growth := 1.0 + LEVEL_GROWTH * (level - 1)
	var base: Dictionary = (kit["base"] as Dictionary).duplicate()
	base.merge(role_data.get("base", {}), true)
	var is_mana := str(base.get("resource", "none")) == "mana"

	var unit := {
		"id": str(spec.get("id", class_id)),
		"name": str(spec.get("name", kit["name"])),
		"class": class_id,
		"team": "agents",
		"role": role,
		"tank": role == "tank",
		"rest_revive": bool(kit.get("rest_revive", false)),
		"rules_only": bool(role_data.get("rules_only", false)),
		"opening_move": bool(spec.get("opening_move", false)),
		"max_health": float(base.get("max_health", 1000)) * growth,
		"armor": float(base.get("armor", 0)) * growth,
		"power": float(base.get("power", 0)) + POWER_PER_LEVEL * (level - 1),
		"crit": float(base.get("crit", 0)),
		"resource": str(base.get("resource", "none")),
		"max_resource": float(base.get("max_resource", 100)) * (growth if is_mana else 1.0),
		"mana_regen": float(base.get("mana_regen", 0)) * growth,
		"weapon_damage": float(base.get("weapon_damage", 0)) * growth,
		"weapon_speed": float(base.get("weapon_speed", 0)),
		"threat_multiplier": 1.0,
		"x": float(spec.get("x", 0.0)),
		"y": float(spec.get("y", 0.0)),
	}
	_apply_gear(unit, spec.get("gear", []), is_mana)
	# What this agent brings, for the harness's piece reports (ticket 003/10).
	var tricks: Array = []
	for item in spec.get("gear", []):
		if (item as Dictionary).has("trick"):
			tricks.append(str(item["trick"]["id"]))
	var behaviours: Array = (spec.get("tactics", []) as Array) + (spec.get("consumables", []) as Array)
	if bool(spec.get("opening_move", false)):
		behaviours.append("opening_move")
	unit["pieces"] = {"tricks": tricks, "behaviours": behaviours}
	var role_stats: Dictionary = role_data.get("stats", {})
	unit["threat_multiplier"] = float(role_stats.get("threat_multiplier", 1.0))
	unit["armor"] = float(unit["armor"]) * float(role_stats.get("armor_mul", 1.0))

	# Skills: core plus learned, at most six slotted; talents may grant more.
	var slotted: Array = spec.get("slotted", ClassKits.core(class_id, role) + (spec.get("skills", []) as Array))
	slotted = slotted.slice(0, MAX_SLOTTED)
	var talents: Array = spec.get("talents", [])
	for talent_id in talents:
		for mod in ClassKits.talent(class_id, str(talent_id)).get("mods", []):
			if mod.has("grant") and not slotted.has(mod["grant"]):
				slotted.append(mod["grant"])
	var abilities: Array = []
	for skill_id in slotted:
		if not kit["skills"].has(skill_id):
			push_error("Unknown skill %s for %s" % [skill_id, class_id])
			continue
		var ability: Dictionary = (kit["skills"][skill_id] as Dictionary).duplicate(true)
		ability["id"] = skill_id
		abilities.append(ability)

	# Talents and gear (boss items' mods, tricks) change the unit and its skills.
	for talent_id in talents:
		for mod in ClassKits.talent(class_id, str(talent_id)).get("mods", []):
			_apply_mod(unit, abilities, mod)
	for item in spec.get("gear", []):
		var item_mods: Array = (item.get("mods", []) as Array).duplicate()
		item_mods.append_array(item.get("trick", {}).get("mods", []))
		for mod in item_mods:
			_apply_mod(unit, abilities, mod)
	if bool(kit.get("hybrid", false)):
		_apply_hybrid_tax(unit, abilities, role)
	for ability in abilities:
		for key in ["cooldown", "cast", "cost"]:
			if ability.has(key):
				ability[key] = maxf(float(ability[key]), 0.0)

	# Consumables (one ability per kind, with a charge per one carried) and
	# earned tactics come on top of the six slotted skills (ticket 002/04).
	var counts := {}
	for consumable_id in spec.get("consumables", []):
		counts[str(consumable_id)] = int(counts.get(str(consumable_id), 0)) + 1
	for consumable_id in counts:
		abilities.append(Behaviours.consumable_ability(consumable_id, int(counts[consumable_id])))
	for tactic_id in spec.get("tactics", []):
		abilities.append(Behaviours.tactic_ability(str(tactic_id)))

	unit["abilities"] = abilities
	unit["rules"] = spec.get("rules", role_data.get("rules", []))
	return unit


## Hybrids do about 10% less healing, damage or mitigation than a pure class.
static func _apply_hybrid_tax(unit: Dictionary, abilities: Array, role: String) -> void:
	if role == "tank":
		unit["armor"] = float(unit["armor"]) * ClassKits.HYBRID_TAX
	unit["weapon_damage"] = float(unit["weapon_damage"]) * ClassKits.HYBRID_TAX
	for ability in abilities:
		var effect := str(ability.get("effect", "damage"))
		if effect == "damage" or effect == "heal":
			ability["amount"] = float(ability.get("amount", 0.0)) * ClassKits.HYBRID_TAX
		var applied: Dictionary = ability.get("apply", {})
		if str(applied.get("kind", "")) in ["dot", "hot", "absorb"]:
			applied["amount"] = float(applied.get("amount", 0.0)) * ClassKits.HYBRID_TAX


## Adds equipped items' stats (see Items for what each point does).
static func _apply_gear(unit: Dictionary, gear: Array, is_mana: bool) -> void:
	for item in gear:
		var stats: Dictionary = item.get("stats", {})
		for stat in stats:
			var points := float(stats[stat])
			match str(stat):
				"might":
					if not is_mana:
						unit["power"] = float(unit["power"]) + points
				"intellect":
					if is_mana:
						unit["power"] = float(unit["power"]) + points
						unit["max_resource"] = float(unit["max_resource"]) + points * 5.0
				"precision":
					unit["crit"] = float(unit["crit"]) + points * 0.001
				"stamina":
					unit["max_health"] = float(unit["max_health"]) + points * 10.0
				"armor":
					unit["armor"] = float(unit["armor"]) + points * 5.0
				"wits":
					unit["mana_regen"] = float(unit["mana_regen"]) + points * 0.2
		if item.has("weapon_damage") and float(unit["weapon_speed"]) > 0.0:
			unit["weapon_damage"] = float(unit["weapon_damage"]) + float(item["weapon_damage"])


## One talent or gear mod (see Tricks for the kinds): a stat, one skill, a
## group of skills, or a unit flag the sim reads. "grant" mods are handled
## when skills are slotted.
static func _apply_mod(unit: Dictionary, abilities: Array, mod: Dictionary) -> void:
	if mod.has("flag"):
		unit[str(mod["flag"])] = mod["value"]
	elif mod.has("stat"):
		_modify(unit, str(mod["stat"]), mod)
	elif mod.has("ability"):
		for ability in abilities:
			if ability["id"] == mod["ability"]:
				_modify(ability, str(mod["field"]), mod)
	elif mod.has("abilities"):
		for ability in abilities:
			if _matches(ability, str(mod["abilities"])):
				if mod.has("opening_mul"):
					ability["opens_for"] = Openings.duration(str(ability["opens"])) * float(mod["opening_mul"])
				else:
					_modify(ability, str(mod["field"]), mod)


## Which abilities a trick's "abilities" mod reaches.
static func _matches(ability: Dictionary, which: String) -> bool:
	match which:
		"timed":
			return float(ability.get("every", 0.0)) > 0.0
		"exploits":
			return str(ability.get("exploits", "")) != ""
		"setups":
			return str(ability.get("opens", "")) != "" and Openings.exists(str(ability["opens"]))
	return false


## Adds to or multiplies a number in a dictionary; "apply.amount" reaches into
## the ability's applied effect.
static func _modify(target: Dictionary, path: String, mod: Dictionary) -> void:
	var holder := target
	var key := path
	if path.contains("."):
		var parts := path.split(".")
		if not target.has(parts[0]):
			return
		holder = target[parts[0]]
		key = parts[1]
	if mod.has("set"):
		var value = mod["set"]
		holder[key] = (value as Dictionary).duplicate(true) if value is Dictionary else value
		return
	var value := float(holder.get(key, 0.0))
	if mod.has("add"):
		value += float(mod["add"])
	if mod.has("mul"):
		value *= float(mod["mul"])
	holder[key] = value
