class_name Missions
extends RefCounted
## The operation: three lairs, each a mission of four trash fights and a boss.
## The Mountain Base ends with a second boss, the final one.
## Every lair has its own bruiser, gunman and specialist; the specialist is
## the one to answer (an interruptible heal, a poison to purge), so packs list
## him first and the team kills him first.

const TRASH_PER_MISSION := 4
## Enemy health and damage grow by this much per Heat level.
const HEAT_STEP := 0.15
## Trash damage multiplier. Tuned with the whole-run probe (6 autopilot runs
## each): 1.2 cleared the first mission 6/6 and ran 24+ minutes, 1.5 cleared
## it 4/6 at 17 minutes, 1.8 and above never cleared it. 1.35 aims for most
## runs clearing the first mission and lasting 15-30 minutes (goal G2).
## A static var so the balance harness can sweep it.
static var trash_difficulty := 1.35
## Trash health multiplier: packs took about 15 s of watching; spec 002 wants
## trash "fairly quick", 10-15 s, so 0.8 aims for about 12 s.
const TRASH_HEALTH := 0.8


static func lairs() -> Array:
	return [
		{"id": "casino", "name": "The Monte Carlo Casino", "bosses": ["dancer"],
			"bruiser": "Casino Heavy", "gunman": "Pit Boss", "specialist": "Card Sharp",
			"specialist_kind": "healer"},
		{"id": "embassy", "name": "The Embassy Ball", "bosses": ["gentleman_traitor"],
			"bruiser": "Embassy Guard", "gunman": "Attaché Sharpshooter", "specialist": "Poisoner",
			"specialist_kind": "poisoner"},
		{"id": "mountain", "name": "The Mountain Base", "bosses": ["ace_of_spies", "phantom_network"],
			"bruiser": "Mountain Commando", "gunman": "Ridge Sniper", "specialist": "Radio Operator",
			"specialist_kind": "healer"},
	]


static func lair(index: int) -> Dictionary:
	return lairs()[index % lairs().size()]


static func fight_count(index: int) -> int:
	return TRASH_PER_MISSION + (lair(index)["bosses"] as Array).size()


static func is_boss_fight(index: int, fight_index: int) -> bool:
	return fight_index >= TRASH_PER_MISSION


## Enemies for one fight. Level matches the team; Heat makes them tougher.
static func enemies(index: int, fight_index: int, level: int, heat: int) -> Array:
	var l := lair(index)
	var found: Array = []
	if is_boss_fight(index, fight_index):
		found = Bosses.enemies_of(str(l["bosses"][fight_index - TRASH_PER_MISSION]), level)
	else:
		found = _pack(l, fight_index, level)
	var heat_scale := 1.0 + HEAT_STEP * heat
	for e in found:
		e["max_health"] = float(e["max_health"]) * heat_scale
		_heat_abilities(e.get("abilities", []), heat_scale)
		for phase in e.get("phases", []):
			_heat_abilities(phase["abilities"], heat_scale)
	return found


static func _heat_abilities(abilities: Array, heat_scale: float) -> void:
	for ability in abilities:
		if ability.get("effect", "damage") == "damage":
			ability["amount"] = float(ability["amount"]) * heat_scale
		if ability.has("apply") and ability["apply"].get("kind", "") == "dot":
			ability["apply"]["amount"] = float(ability["apply"]["amount"]) * heat_scale
		if ability.has("zone"):
			ability["zone"]["dps"] = float(ability["zone"]["dps"]) * heat_scale
		for summon in ability.get("summons", []):
			summon["max_health"] = float(summon["max_health"]) * heat_scale
			_heat_abilities(summon.get("abilities", []), heat_scale)


## Four pack shapes per mission; the specialist (when present) leads.
static func _pack(l: Dictionary, fight_index: int, level: int) -> Array:
	var shapes := [
		["specialist", "bruiser", "gunman"],
		["bruiser", "bruiser", "gunman"],
		["specialist", "gunman", "gunman"],
		["specialist", "bruiser", "bruiser"],
	]
	var shape: Array = shapes[fight_index % shapes.size()]
	var scale := (1.0 + AgentBuilder.LEVEL_GROWTH * (level - 1)) / (1.0 + AgentBuilder.LEVEL_GROWTH * (FirstPlayable.TEAM_LEVEL - 1))
	var pack: Array = []
	for i in shape.size():
		var e := _archetype(l, str(shape[i]), i)
		e["max_health"] = float(e["max_health"]) * scale * TRASH_HEALTH
		for ability in e["abilities"]:
			if ability.get("effect", "damage") == "damage":
				ability["amount"] = float(ability["amount"]) * scale * trash_difficulty
			if ability.has("apply") and ability["apply"].get("kind", "") == "dot":
				ability["apply"]["amount"] = float(ability["apply"]["amount"]) * scale * trash_difficulty
		pack.append(e)
	return pack


static func _archetype(l: Dictionary, kind: String, slot: int) -> Dictionary:
	var spots: Array[Vector2] = [Vector2(4.0, 6.0), Vector2(0.0, 0.0), Vector2(4.0, -6.0)]
	var spot: Vector2 = spots[slot % 3]
	var base := {"team": "enemies", "x": spot.x, "y": spot.y}
	match kind:
		"bruiser":
			base.merge({"id": "bruiser_%d" % slot, "name": str(l["bruiser"]), "max_health": 3900.0, "armor": 300.0,
				"abilities": [{"id": "haymaker", "name": "Haymaker", "amount": 170.0}]})
		"gunman":
			base.merge({"id": "gunman_%d" % slot, "name": str(l["gunman"]), "max_health": 2700.0, "armor": 150.0,
				"abilities": [{"id": "pistol", "name": "Pistol Shot", "amount": 125.0, "reach": 25.0}]})
		_:
			var abilities: Array = []
			if str(l["specialist_kind"]) == "healer":
				abilities.append({"id": "patch_up", "name": "Patch Up", "effect": "heal", "amount": 500.0,
					"cast": 2.5, "cooldown": 6.0, "reach": 25.0})
			else:
				abilities.append({"id": "hemlock", "name": "Hemlock", "effect": "none", "cooldown": 8.0, "reach": 25.0,
					"apply": {"id": "hemlock", "name": "Hemlock", "kind": "dot", "amount": 40.0,
						"duration": 12.0, "dispellable": true}})
				abilities.append({"id": "sleeping_draught", "name": "Sleeping Draught", "effect": "none", "cast": 2.0,
					"cooldown": 12.0, "reach": 25.0, "pick": "strongest",
					"apply": {"id": "sleeping_draught", "name": "Asleep", "kind": "stun", "duration": 4.0}})
			abilities.append({"id": "needle", "name": "Needle", "amount": 60.0, "reach": 20.0})
			base.merge({"id": "specialist_%d" % slot, "name": str(l["specialist"]), "max_health": 2400.0,
				"abilities": abilities})
	return base
