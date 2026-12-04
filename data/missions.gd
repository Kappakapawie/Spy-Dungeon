class_name Missions
extends RefCounted
## The three lairs, one per operation (spec 002): each sets the scene and the
## enemies of its operation map's nodes and has the boss at the map's end.
## The Embassy and the Mountain Base end with two bosses in a row; the
## Mountain Base's second is the Syndicate's head, whose defeat wins the run.
## Every lair has its own bruiser, gunman and specialist; the specialist is
## the one to answer (an interruptible heal, a poison to purge), so packs list
## him first and the team kills him first.

## Enemy health grows by this much per Heat level. A static var so the
## harness can sweep it: 0.3 made Ace of Spies a 110-130 s fight (ticket 003/08);
## gear tricks (003/07) took it from 0.15 to 0.2.
static var heat_step := 0.2
## Enemy damage grows by this much per Heat level, so later operations kill.
## Ticket 002/07 set 0.3 (at 0.15 half the harness runs won); combos (003/03)
## took it to 0.5; agents using every skill they learn (003/08) to 0.8: 11 of
## 18 runs lose an agent before operation 3, 5 win, deaths in all three
## operations; signature skills (003/04) to 0.9: 11 early losses, 7 win (1.0
## cut the Syndicate Head to 42 s and unlocks to 0.37 a run); with gear tricks
## (003/07) 0.9 stays and health goes to 0.2 (1.0 cut the Syndicate Head to
## 41 s); talents trading flat stats for tricks (003/06) made teams weaker
## (14 of 18 early losses, the Syndicate Head 41 s), so back to 0.8: 13 early
## losses, 6 win. A static var so
## the balance harness can sweep it.
static var heat_damage_step := 0.8
## Trash damage multiplier. Tuned with the whole-run probe (6 autopilot runs
## each): 1.2 cleared the first mission 6/6 and ran 24+ minutes, 1.5 cleared
## it 4/6 at 17 minutes, 1.8 and above never cleared it. 1.35 aims for most
## runs clearing the first mission and lasting 15-30 minutes (goal G2).
## A static var so the balance harness can sweep it.
static var trash_difficulty := 1.35
## Trash health multiplier: packs took about 15 s of watching; spec 002 wants
## trash "fairly quick", 10-15 s, so 0.8 aims for about 12 s.
const TRASH_HEALTH := 0.8
## Elite hunter teams: four enemies instead of three, each this much tougher
## and harder-hitting (about 1.6x a pack's health and 1.5x its damage).
const ELITE_HEALTH := 1.2
const ELITE_DAMAGE := 1.15


static func lairs() -> Array:
	return [
		{"id": "casino", "name": "The Monte Carlo Casino", "bosses": ["dancer"],
			"bruiser": "Casino Heavy", "gunman": "Pit Boss", "specialist": "Card Sharp",
			"specialist_kind": "healer"},
		{"id": "embassy", "name": "The Embassy Ball", "bosses": ["gentleman_traitor", "phantom_network"],
			"bruiser": "Embassy Guard", "gunman": "Attaché Sharpshooter", "specialist": "Poisoner",
			"specialist_kind": "poisoner"},
		{"id": "mountain", "name": "The Mountain Base", "bosses": ["ace_of_spies", "syndicate_head"],
			"bruiser": "Mountain Commando", "gunman": "Ridge Sniper", "specialist": "Radio Operator",
			"specialist_kind": "healer"},
	]


static func lair(index: int) -> Dictionary:
	return lairs()[index % lairs().size()]


## A trash pack for one fight of a Mission node. Level matches the team;
## Heat makes them tougher.
static func trash(index: int, pack_index: int, level: int, heat: int) -> Array:
	return _heated(_pack(lair(index), pack_index, level), heat)


## An Elite node: a hunter team of four, tougher and harder-hitting than a
## pack (ticket 002/02's comments have the maths).
static func elite(index: int, level: int, heat: int) -> Array:
	var l := lair(index)
	var team := _pack(l, 0, level, ["specialist", "bruiser", "gunman", "bruiser"], ELITE_DAMAGE)
	for e in team:
		e["max_health"] = float(e["max_health"]) * ELITE_HEALTH
		e["name"] = "Hunter " + str(e["name"])
	return _heated(team, heat)


## One of the lair's bosses (the Mountain Base has two, fought in a row).
static func boss(index: int, slot: int, level: int, heat: int) -> Array:
	return _heated(Bosses.enemies_of(str(lair(index)["bosses"][slot]), level), heat)


static func _heated(found: Array, heat: int) -> Array:
	var heat_scale := 1.0 + heat_step * heat
	var damage_scale := 1.0 + heat_damage_step * heat
	for e in found:
		e["max_health"] = float(e["max_health"]) * heat_scale
		_heat_abilities(e.get("abilities", []), heat_scale, damage_scale)
		for phase in e.get("phases", []):
			_heat_abilities(phase["abilities"], heat_scale, damage_scale)
	return found


static func _heat_abilities(abilities: Array, heat_scale: float, damage_scale: float) -> void:
	for ability in abilities:
		if ability.get("effect", "damage") == "damage":
			ability["amount"] = float(ability["amount"]) * damage_scale
		if ability.has("apply") and ability["apply"].get("kind", "") == "dot":
			ability["apply"]["amount"] = float(ability["apply"]["amount"]) * damage_scale
		if ability.has("zone"):
			ability["zone"]["dps"] = float(ability["zone"]["dps"]) * damage_scale
		for summon in ability.get("summons", []):
			summon["max_health"] = float(summon["max_health"]) * heat_scale
			_heat_abilities(summon.get("abilities", []), heat_scale, damage_scale)


## Four pack shapes per mission; the specialist (when present) leads.
static func _pack(l: Dictionary, pack_index: int, level: int, shape: Array = [], damage: float = 1.0) -> Array:
	var shapes := [
		["specialist", "bruiser", "gunman"],
		["bruiser", "bruiser", "gunman"],
		["specialist", "gunman", "gunman"],
		["specialist", "bruiser", "bruiser"],
	]
	if shape.is_empty():
		shape = shapes[pack_index % shapes.size()]
	var scale := (1.0 + AgentBuilder.LEVEL_GROWTH * (level - 1)) / (1.0 + AgentBuilder.LEVEL_GROWTH * (FirstPlayable.TEAM_LEVEL - 1))
	var pack: Array = []
	for i in shape.size():
		var e := _archetype(l, str(shape[i]), i)
		e["max_health"] = float(e["max_health"]) * scale * TRASH_HEALTH
		for ability in e["abilities"]:
			if ability.get("effect", "damage") == "damage":
				ability["amount"] = float(ability["amount"]) * scale * trash_difficulty * damage
			if ability.has("apply") and ability["apply"].get("kind", "") == "dot":
				ability["apply"]["amount"] = float(ability["apply"]["amount"]) * scale * trash_difficulty * damage
		pack.append(e)
	return pack


static func _archetype(l: Dictionary, kind: String, slot: int) -> Dictionary:
	var spots: Array[Vector2] = [Vector2(4.0, 6.0), Vector2(0.0, 0.0), Vector2(4.0, -6.0), Vector2(8.0, 0.0)]
	var spot: Vector2 = spots[slot % spots.size()]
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
