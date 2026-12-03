class_name Bosses
extends RefCounted
## Boss fights and their loot tables. Each boss teaches one idea and rewards
## some answers over others (decision 0009; docs/RESEARCH.md section 5).
## Numbers are tuned at the demo team's level (FirstPlayable.TEAM_LEVEL) and
## scale with the team like trash does.

const IDS: Array[String] = ["dancer", "gentleman_traitor"]
const DROPS_PER_KILL := 2


static func names() -> Dictionary:
	return {"dancer": "The Dancer", "gentleman_traitor": "The Gentleman Traitor"}


## A full boss fight with the demo team. The boss's adds come first in the
## list, so the team kills them first.
static func fight(boss_id: String, level: int = FirstPlayable.TEAM_LEVEL, player: AgentProgress = null) -> Dictionary:
	var units := FirstPlayable.team(level, player)
	var enemies := enemies_of(boss_id, level)
	units.append_array(enemies)
	var threat := {}
	var targets := {}
	for e in enemies:
		threat[e["id"]] = {"bulwark": 300.0}
		targets[e["id"]] = "bulwark"
	return {"units": units, "threat": threat, "targets": targets}


static func enemies_of(boss_id: String, level: int = FirstPlayable.TEAM_LEVEL) -> Array:
	var scale := (1.0 + AgentBuilder.LEVEL_GROWTH * (level - 1)) / (1.0 + AgentBuilder.LEVEL_GROWTH * (FirstPlayable.TEAM_LEVEL - 1))
	var enemies: Array = []
	match boss_id:
		"dancer":
			enemies = [_dancer()]
		"gentleman_traitor":
			enemies = _old_boys()
			enemies.append(_gentleman_traitor())
	for e in enemies:
		e["max_health"] = float(e["max_health"]) * scale
		for ability in e["abilities"]:
			if ability.get("effect", "damage") == "damage":
				ability["amount"] = float(ability["amount"]) * scale
	return enemies


## Inspired by Mata Hari. Charms the team's strongest damage dealer for 8
## seconds; a purge ends it. Fan Dance punishes melee standing close.
static func _dancer() -> Dictionary:
	return {"id": "dancer", "name": "The Dancer", "team": "enemies", "boss": true,
		"max_health": 9000.0, "armor": 200.0, "x": 0.0, "y": 0.0,
		"abilities": [
			{"id": "charm", "name": "Charm", "effect": "none", "pick": "strongest",
				"cooldown": 20.0, "reach": 30.0,
				"apply": {"id": "charm", "name": "Charmed", "kind": "charm", "duration": 8.0, "dispellable": true}},
			{"id": "fan_dance", "name": "Fan Dance", "target": "self", "amount": 150.0, "radius": 8.0,
				"cooldown": 12.0, "physical": false},
			{"id": "dancers_kiss", "name": "Dancer's Kiss", "amount": 300.0},
		]}


## Inspired by Kim Philby. Poisoned Toast stacks on his target, cutting
## healing received by 25% a stack (up to 75%); it can't be purged.
static func _gentleman_traitor() -> Dictionary:
	return {"id": "gentleman_traitor", "name": "The Gentleman Traitor", "team": "enemies", "boss": true,
		"max_health": 7000.0, "armor": 250.0, "x": 2.0, "y": 0.0,
		"abilities": [
			{"id": "poisoned_toast", "name": "Poisoned Toast", "effect": "none", "cooldown": 6.0, "reach": 10.0,
				"apply": {"id": "poisoned_toast", "name": "Poisoned Toast", "kind": "healing_taken",
					"amount": 0.75, "max_stacks": 3, "duration": 20.0, "dispellable": false}},
			{"id": "cane_strike", "name": "Cane Strike", "amount": 250.0},
		]}


## The Cambridge circle: each Old Boy alive makes every enemy near him deal
## 15% more damage. Crowd control and area damage take them apart.
static func _old_boys() -> Array:
	var boys: Array = []
	var names := ["Old Boy Burgess", "Old Boy Maclean", "Old Boy Blunt", "Old Boy Cairncross"]
	for i in names.size():
		boys.append({"id": "old_boy_%d" % (i + 1), "name": names[i], "team": "enemies",
			"max_health": 1800.0, "armor": 100.0, "x": 5.0, "y": -6.0 + i * 4.0,
			"abilities": [
				{"id": "old_boys_network", "name": "Old Boys' Network", "effect": "none", "target": "self",
					"radius": 20.0, "apply_to_self": false, "cooldown": 5.0, "gcd": false,
					"apply": {"id": "old_boys_{source}", "name": "Old Boys' Network", "kind": "damage_done",
						"amount": 1.15, "duration": 6.0}},
				{"id": "jab", "name": "Jab", "amount": 90.0},
			]})
	return boys


# --- Loot --------------------------------------------------------------------

## Each boss has six unique items; two drop per kill. "stats" are shares of
## the item's stat budget; "mods" work like talent mods (see AgentBuilder).
static func loot_table(boss_id: String) -> Array:
	match boss_id:
		"dancer":
			return [
				{"name": "Mata's Silk Veil", "slot": "head", "stats": {"stamina": 0.4, "intellect": 0.6},
					"mods": [{"stat": "mana_regen", "mul": 1.1}], "bonus": "+10% mana regeneration"},
				{"name": "Fan of the Seventh Veil", "slot": "off_hand", "stats": {"intellect": 0.5, "wits": 0.5},
					"mods": [{"ability": "mend", "field": "amount", "mul": 1.1}], "bonus": "Mend heals 10% more"},
				{"name": "Garter Derringer", "slot": "weapon", "stats": {"might": 0.5, "precision": 0.5},
					"mods": [{"stat": "crit", "add": 0.02}], "bonus": "+2% critical chance"},
				{"name": "Ankle-Bell Slippers", "slot": "feet", "stats": {"stamina": 0.5, "might": 0.5},
					"mods": [{"ability": "kick", "field": "cooldown", "add": -2.0}], "bonus": "Kick's cooldown is 2 seconds shorter"},
				{"name": "Choker of Whispers", "slot": "gadget", "stats": {"precision": 0.6, "might": 0.4},
					"mods": [{"stat": "threat_multiplier", "mul": 0.9}], "bonus": "Cause 10% less threat"},
				{"name": "Velvet Bodyguard Jacket", "slot": "chest", "stats": {"armor": 0.5, "stamina": 0.5},
					"mods": [{"ability": "taunt", "field": "cooldown", "add": -1.0}], "bonus": "Taunt's cooldown is 1 second shorter"},
			]
		"gentleman_traitor":
			return [
				{"name": "Cambridge Scarf", "slot": "head", "stats": {"stamina": 0.5, "intellect": 0.5},
					"mods": [{"stat": "max_health", "mul": 1.03}], "bonus": "+3% maximum health"},
				{"name": "Moscow Rules Pocketbook", "slot": "off_hand", "stats": {"armor": 0.5, "stamina": 0.5},
					"mods": [{"ability": "shield_wall", "field": "cooldown", "add": -10.0}], "bonus": "Shield Wall's cooldown is 10 seconds shorter"},
				{"name": "Sword Cane of the Third Man", "slot": "weapon", "stats": {"might": 0.6, "precision": 0.4},
					"mods": [{"stat": "power", "add": 10.0}], "bonus": "+10 power"},
				{"name": "Old Boy's Tie Pin", "slot": "gadget", "stats": {"wits": 0.5, "intellect": 0.5},
					"mods": [{"ability": "field_shield", "field": "apply.amount", "mul": 1.15}], "bonus": "Field Shield absorbs 15% more"},
				{"name": "Bespoke Savile Row Suit", "slot": "chest", "stats": {"armor": 0.4, "stamina": 0.6},
					"mods": [{"stat": "armor", "mul": 1.05}], "bonus": "+5% armor"},
				{"name": "Double Agent's Gloves", "slot": "hands", "stats": {"might": 0.5, "precision": 0.5},
					"mods": [{"ability": "take_down", "field": "per_point", "mul": 1.08}], "bonus": "Take Down deals 8% more per setup"},
			]
	return []


## Two different items from the boss's table: Classified, or Top Secret one
## time in five.
static func drop(boss_id: String, rng: RandomNumberGenerator, item_level: int) -> Array:
	var table := loot_table(boss_id).duplicate(true)
	var drops: Array = []
	while drops.size() < DROPS_PER_KILL and not table.is_empty():
		var template: Dictionary = table.pop_at(rng.randi_range(0, table.size() - 1))
		var rarity := "top_secret" if rng.randf() < 0.2 else "classified"
		var budget := Items.POINTS_PER_LEVEL * item_level * float(Items.SLOT_BUDGET[template["slot"]]) * float(Items.RARITY_BUDGET[rarity])
		var stats := {}
		for stat in template["stats"]:
			stats[stat] = maxi(1, roundi(budget * float(template["stats"][stat])))
		var item := {
			"id": "item_%d" % rng.randi(),
			"name": template["name"],
			"slot": template["slot"],
			"rarity": rarity,
			"item_level": item_level,
			"stats": stats,
			"mods": template["mods"],
			"bonus": template["bonus"],
			"boss": boss_id,
		}
		if template["slot"] == "weapon":
			item["weapon_damage"] = roundi(Items.WEAPON_DAMAGE_PER_LEVEL * item_level * float(Items.RARITY_BUDGET[rarity]))
		drops.append(item)
	return drops
