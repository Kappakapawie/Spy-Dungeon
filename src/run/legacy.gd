class_name Legacy
extends RefCounted
## What carries over from one agent to the next (decisions 0010, 0011, 0013):
## unlocked classes, permanent upgrades picked after each death, and the run
## history. Kept in its own file, apart from the current run's save.
##
## Upgrades are mostly variety, plus stat bonuses capped at +15% in total.

const PATH := "user://deaddrop_legacy.json"
const OFFER_SIZE := 3
const STAT_BONUS_STEP := 0.03
const STAT_BONUS_CAP := 0.15
const MAX_HISTORY := 50
## Classes that can be unlocked, in order of how they're offered.
const LOCKED_CLASSES: Array[String] = ["diplomat", "tracker", "quartermaster", "chemist", "blackmailer", "chameleon"]

## Where the legacy is kept; tests point this elsewhere.
static var current_path := PATH

var unlocked: Array[String] = []
## upgrade id -> times taken
var upgrades: Dictionary = {}
## Newest last: {codename, class, level, operation, heat, missions, fights, minutes, cause, where}
var history: Array = []


func _init() -> void:
	unlocked.assign(ClassKits.STARTING)


# --- The upgrade pool -------------------------------------------------------------

## Every upgrade: {id, name, description, max (times it can be taken), min_heat}.
## Class unlocks only appear once that class's kit exists in the game.
func pool() -> Array:
	var all: Array = [
		{"id": "starting_kit", "name": "Starting kit",
			"description": "Every new agent starts with a Field-grade item.", "max": 3, "min_heat": 0},
		{"id": "extra_talent", "name": "Field experience",
			"description": "Every new agent starts with one extra talent point.", "max": 3, "min_heat": 1},
		{"id": "free_skill", "name": "Old tricks",
			"description": "Every new agent starts with a choice of one extra skill.", "max": 2, "min_heat": 0},
		{"id": "extra_rule", "name": "Standing orders",
			"description": "One more behaviour rule slot (up to 6).", "max": 2, "min_heat": 0},
		{"id": "health_bonus", "name": "Conditioning",
			"description": "+3% maximum health for every agent (stat bonuses cap at +15% in total).", "max": 5, "min_heat": 0},
		{"id": "power_bonus", "name": "Sharper training",
			"description": "+3% power for every agent (stat bonuses cap at +15% in total).", "max": 5, "min_heat": 0},
		{"id": "armor_bonus", "name": "Better tailoring",
			"description": "+3% armor for every agent (stat bonuses cap at +15% in total).", "max": 5, "min_heat": 0},
	]
	for class_id in LOCKED_CLASSES:
		if unlocked.has(class_id) or not _kit_exists(class_id):
			continue
		var kit := ClassKits.kit(class_id)
		all.append({"id": "unlock_" + class_id, "name": "Recruit: " + str(kit.get("name", class_id)),
			"description": "Unlocks the %s class: %s" % [str(kit.get("name", class_id)), str(kit.get("fantasy", ""))],
			"max": 1, "min_heat": 0})
	return all


## Three different upgrades to choose from after a death. Reaching higher Heat
## opens the better upgrades and makes unlocks and talent points likelier.
func offers(heat_reached: int, rng_seed: int) -> Array:
	var candidates: Array = []
	var weights: Array[float] = []
	for u in pool():
		if times_taken(str(u["id"])) >= int(u["max"]) or heat_reached < int(u["min_heat"]):
			continue
		if str(u["id"]).ends_with("_bonus") and stat_bonus_total() >= STAT_BONUS_CAP - 0.0001:
			continue
		candidates.append(u)
		var weight := 1.0
		if str(u["id"]).begins_with("unlock_") or u["id"] == "extra_talent":
			weight += 0.5 * heat_reached
		weights.append(weight)
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var picked: Array = []
	while picked.size() < OFFER_SIZE and not candidates.is_empty():
		var total := 0.0
		for w in weights:
			total += w
		var roll := rng.randf() * total
		var index := 0
		while index < weights.size() - 1 and roll >= weights[index]:
			roll -= weights[index]
			index += 1
		picked.append(candidates[index])
		candidates.remove_at(index)
		weights.remove_at(index)
	return picked


func take(upgrade_id: String) -> bool:
	for u in pool():
		if u["id"] == upgrade_id and times_taken(upgrade_id) < int(u["max"]):
			if upgrade_id.begins_with("unlock_"):
				unlocked.append(upgrade_id.trim_prefix("unlock_"))
			upgrades[upgrade_id] = times_taken(upgrade_id) + 1
			return true
	return false


func times_taken(upgrade_id: String) -> int:
	return int(upgrades.get(upgrade_id, 0))


func stat_bonus_total() -> float:
	return STAT_BONUS_STEP * (times_taken("health_bonus") + times_taken("power_bonus") + times_taken("armor_bonus"))


# --- Applying it to a new agent -----------------------------------------------------

## Gives a freshly recruited agent its legacy: talent points, rule slots, a
## skill choice, starting items and the stat bonuses.
func apply_to(p: AgentProgress, rng_seed: int) -> void:
	p.talent_points += times_taken("extra_talent")
	p.rule_slots = mini(AgentProgress.DEFAULT_RULE_SLOTS + times_taken("extra_rule"), AgentProgress.MAX_RULE_SLOTS)
	for i in times_taken("free_skill"):
		p.grant_skill_offer()
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	for i in times_taken("starting_kit"):
		var item := Items.generate(rng, 1, "field")
		p.pick_up(item)
		if p.upgrade_score(item) > 0.0:
			p.equip(str(item["id"]))
	var mods: Array = []
	for pair in [["health_bonus", "max_health"], ["power_bonus", "power"], ["armor_bonus", "armor"]]:
		var n := times_taken(str(pair[0]))
		if n > 0:
			mods.append({"stat": pair[1], "mul": 1.0 + STAT_BONUS_STEP * n})
	p.legacy_mods = mods


func record(run: RunState, real_minutes: float) -> void:
	history.append({
		"codename": run.codename, "class": run.player.class_id, "level": run.player.level,
		"operation": run.operation, "heat": run.heat, "missions": run.missions_won,
		"fights": run.fights_won, "minutes": snappedf(real_minutes, 0.1),
		"cause": "Won: defeated the Syndicate's head" if run.phase == RunState.Phase.WON else str(run.death.get("cause", "")),
		"where": str(run.victory.get("where", run.death.get("where", ""))),
		"won": run.phase == RunState.Phase.WON,
	})
	while history.size() > MAX_HISTORY:
		history.pop_front()


# --- Saving -------------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"version": 1, "unlocked": unlocked.duplicate(), "upgrades": upgrades.duplicate(), "history": history.duplicate(true)}


static func from_dict(d: Dictionary) -> Legacy:
	var l := Legacy.new()
	for class_id in d.get("unlocked", []):
		if not l.unlocked.has(str(class_id)):
			l.unlocked.append(str(class_id))
	for key in d.get("upgrades", {}):
		l.upgrades[key] = int(d["upgrades"][key])
	l.history = (d.get("history", []) as Array).duplicate(true)
	return l


func save(path: String = "") -> bool:
	var file := FileAccess.open(path if path != "" else current_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(to_dict()))
	return true


## The saved legacy, or a fresh one.
static func load_or_new(path: String = "") -> Legacy:
	var p := path if path != "" else current_path
	if not FileAccess.file_exists(p):
		return Legacy.new()
	var file := FileAccess.open(p, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
	return Legacy.from_dict(parsed) if parsed is Dictionary else Legacy.new()


static func clear(path: String = "") -> void:
	var p := path if path != "" else current_path
	if FileAccess.file_exists(p):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


static func _kit_exists(class_id: String) -> bool:
	return FileAccess.file_exists("res://data/classes/%s.json" % class_id)
