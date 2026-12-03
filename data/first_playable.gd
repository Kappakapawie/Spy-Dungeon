class_name FirstPlayable
extends RefCounted
## The test fight: a five-agent team against a three-enemy Syndicate pack.
## Tank, healer and the player's agent use the real starting classes; the two
## other damage dealers stay placeholders until the hybrid classes exist.
## The Fixer gives the team things to answer: an interruptible heal and a
## poison that can be purged.

const PLAYER_ID := "knife"
const TEAM_LEVEL := 3


## Multiplies enemy damage. Tuned with the balance probe: below 2.7 nobody
## ever goes down; at 2.8 someone goes down in 12 of 20 fights. 2.75 aims for
## roughly a quarter of fights with a close call, while the team still wins.
const DIFFICULTY := 2.75


## The player's agent comes from its progress when given; teammates and
## enemies match its level so the tuning holds at any level.
static func setup(difficulty: float = DIFFICULTY, player: AgentProgress = null) -> Dictionary:
	var level := TEAM_LEVEL if player == null else player.level
	var units := team(level, player)
	units.append_array(pack(difficulty, level))
	return {
		"units": units,
		# The tank opens the pull, so every enemy starts on the tank.
		"threat": {"bruiser": {"bulwark": 300.0}, "gunman": {"bulwark": 300.0}, "fixer": {"bulwark": 300.0}},
		"targets": {"bruiser": "bulwark", "gunman": "bulwark", "fixer": "bulwark"},
	}


## The five-agent demo team at a level, with the player's agent from its
## progress when given.
static func team(level: int = TEAM_LEVEL, player: AgentProgress = null) -> Array:
	var knife_place := {"id": PLAYER_ID, "name": "Knife", "x": -21.0, "y": 3.0}
	var knife: Dictionary
	if player == null:
		knife_place.merge({"class": "infiltrator", "level": level, "skills": ["backstab"]})
		knife = AgentBuilder.build(knife_place)
	else:
		knife = AgentBuilder.build(player.build_spec(knife_place))
	var units: Array = [
		AgentBuilder.build({"class": "enforcer", "id": "bulwark", "name": "Bulwark", "level": level,
			"role": "tank", "skills": ["pummel"], "x": -20.0, "y": 0.0}),
		knife,
		_placeholder_marksman(),
		_placeholder_chemist(),
		AgentBuilder.build({"class": "confessor", "id": "medic", "name": "Medic", "level": level,
			"role": "healer", "skills": ["flash_patch"], "x": -30.0, "y": 0.0}),
	]
	return units


static func pack(difficulty: float = DIFFICULTY, level: int = TEAM_LEVEL) -> Array:
	# The Fixer is listed first so the team focuses him: kill the healer first.
	var enemies: Array = [
		{"id": "fixer", "name": "Syndicate Fixer", "team": "enemies",
			"max_health": 2400.0, "x": 4.0, "y": 6.0,
			"abilities": [
				{"id": "patch_up", "name": "Patch Up", "effect": "heal", "amount": 500.0, "cast": 2.5,
					"cooldown": 6.0, "reach": 25.0},
				{"id": "nerve_toxin", "name": "Nerve Toxin", "effect": "none", "cooldown": 8.0, "reach": 25.0,
					"apply": {"id": "nerve_toxin", "name": "Nerve Toxin", "kind": "dot", "amount": 30.0,
						"duration": 12.0, "dispellable": true}},
				{"id": "needle", "name": "Needle", "amount": 60.0, "reach": 20.0},
			]},
		{"id": "bruiser", "name": "Syndicate Bruiser", "team": "enemies",
			"max_health": 3900.0, "armor": 300.0, "x": 0.0, "y": 0.0,
			"abilities": [{"id": "haymaker", "name": "Haymaker", "amount": 170.0}]},
		{"id": "gunman", "name": "Syndicate Gunman", "team": "enemies",
			"max_health": 2700.0, "armor": 150.0, "x": 4.0, "y": -6.0,
			"abilities": [{"id": "pistol", "name": "Pistol Shot", "amount": 125.0, "reach": 25.0}]},
	]
	# Enemies grow with the team, relative to the level the numbers were tuned at.
	var scale := (1.0 + AgentBuilder.LEVEL_GROWTH * (level - 1)) / (1.0 + AgentBuilder.LEVEL_GROWTH * (TEAM_LEVEL - 1))
	for enemy in enemies:
		enemy["max_health"] = float(enemy["max_health"]) * scale
		for ability in enemy["abilities"]:
			if ability.get("effect", "damage") == "damage":
				ability["amount"] = float(ability["amount"]) * difficulty * scale
			if ability.has("apply") and ability["apply"].get("kind", "") == "dot":
				ability["apply"]["amount"] = float(ability["apply"]["amount"]) * difficulty * scale
	return enemies


## The two damage dealers that stand in until the hybrid classes exist,
## grown to a level like the real classes are.
static func placeholder(kind: String, level: int, id: String, display_name: String, x: float, y: float) -> Dictionary:
	var d := _placeholder_marksman() if kind == "marksman" else _placeholder_chemist()
	var growth := 1.0 + AgentBuilder.LEVEL_GROWTH * (level - 1)
	d["id"] = id
	d["name"] = display_name
	d["class"] = kind
	d["x"] = x
	d["y"] = y
	d["max_health"] = float(d["max_health"]) * growth
	for ability in d["abilities"]:
		ability["amount"] = float(ability["amount"]) * growth
	if d.has("max_resource"):
		d["max_resource"] = float(d["max_resource"]) * growth
	return d


static func _placeholder_marksman() -> Dictionary:
	return {"id": "marksman", "name": "Marksman", "team": "agents", "role": "dps",
		"max_health": 1700.0, "armor": 100.0, "crit": 0.15, "x": -27.0, "y": -4.0,
		"abilities": [
			{"id": "aimed_shot", "name": "Aimed Shot", "amount": 140.0, "cast": 1.5, "cooldown": 6.0, "reach": 30.0},
			{"id": "quick_shot", "name": "Quick Shot", "amount": 60.0, "reach": 30.0},
		]}


static func _placeholder_chemist() -> Dictionary:
	return {"id": "chemist", "name": "Chemist", "team": "agents", "role": "dps",
		"max_health": 1500.0, "crit": 0.1, "resource": "mana", "max_resource": 1200.0,
		"mana_regen": 20.0, "x": -27.0, "y": 4.0,
		"abilities": [
			{"id": "incendiary", "name": "Incendiary", "amount": 220.0, "cast": 2.5, "cost": 80.0,
				"reach": 30.0, "physical": false},
		]}
