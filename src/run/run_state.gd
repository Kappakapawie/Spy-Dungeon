class_name RunState
extends RefCounted
## One agent's run, from recruitment to death. Holds everything between fights
## and turns each finished fight into its consequences: experience, loot,
## rests, deaths, missions and operations (ticket 08).
##
## Flow: start() -> BRIEFING -> begin_mission() -> MISSION: next_fight_setup(),
## play it, resolve_fight() ... until the mission ends -> BRIEFING for the next
## mission, or DEAD when the player's agent dies.

enum Phase { BRIEFING, MISSION, DEAD }

const PLAYER_ID := "player"
const TRASH_XP := 100
const BOSS_XP := 500
const DROP_CHANCE := 0.4
const MISSIONS_PER_OPERATION := 3
const TEAM_ROLES: Array[String] = ["tank", "healer", "dps", "dps", "dps"]
## Classes AI teammates are drawn from for each role (any of the nine, story 8).
const ROLE_CLASSES := {
	"tank": ["enforcer", "diplomat", "chameleon"],
	"healer": ["confessor", "diplomat", "quartermaster", "chameleon"],
	"dps": ["infiltrator", "tracker", "chemist", "blackmailer"],
}
const CODENAMES: Array[String] = [
	"Magpie", "Sparrow", "Cobra", "Nightjar", "Lynx", "Raven", "Heron", "Jackal",
	"Viper", "Falcon", "Otter", "Wren", "Mink", "Badger", "Kestrel", "Marten",
]
## Where each role stands when a fight starts (the enemy waits to the east).
const ROLE_SPOTS := {
	"tank": [Vector2(-20.0, 0.0)],
	"healer": [Vector2(-30.0, 0.0)],
	"dps": [Vector2(-21.0, 3.0), Vector2(-27.0, -4.0), Vector2(-27.0, 4.0)],
}

var rng_seed: int = 1
var codename: String = ""
var player: AgentProgress
## AI teammates: [{id, name, class, role}]
var teammates: Array = []
## Carried between fights in a mission: id -> {health_fraction, resource, downed}
var team_state: Dictionary = {}
var phase: Phase = Phase.BRIEFING
var operation: int = 1
var heat: int = 0
var mission_index: int = 0
var fight_index: int = 0
var fights_won: int = 0
var missions_won: int = 0
var kills: int = 0
var game_seconds: float = 0.0
var fallen_teammates: Array = []
## Set when the run ends: {cause, where, recap}
var death: Dictionary = {}

var _recruits: int = 0
var _player_recap: Dictionary = {}


static func start(class_id: String, role: String = "", run_seed: int = 1, legacy: Legacy = null) -> RunState:
	var r := RunState.new()
	r.rng_seed = run_seed
	r.player = AgentProgress.new(class_id, role, run_seed)
	if legacy != null:
		legacy.apply_to(r.player, run_seed)
	r.codename = CODENAMES[absi(hash([run_seed, "player"])) % CODENAMES.size()]
	r._fill_team()
	return r


# --- Where we are -------------------------------------------------------------

func mission_name() -> String:
	return str(Missions.lair(mission_index)["name"])


func fights_in_mission() -> int:
	return Missions.fight_count(mission_index)


func is_boss_fight() -> bool:
	return Missions.is_boss_fight(mission_index, fight_index)


func boss_id() -> String:
	if not is_boss_fight():
		return ""
	return str(Missions.lair(mission_index)["bosses"][fight_index - Missions.TRASH_PER_MISSION])


## Roughly how long the run took for a person watching at 2x speed, with
## time on the screens between fights.
func estimated_minutes() -> float:
	return (game_seconds / BalanceHarness.WATCH_SPEED + fights_won * BalanceHarness.SCREEN_SECONDS_PER_FIGHT
		+ (missions_won + 1) * BalanceHarness.SCREEN_SECONDS_PER_MISSION) / 60.0


func fight_seed() -> int:
	return absi(hash([rng_seed, operation, mission_index, fight_index]))


# --- Flow ---------------------------------------------------------------------

## Starts the current mission: everyone fresh, fallen teammates replaced.
func begin_mission() -> void:
	phase = Phase.MISSION
	fight_index = 0
	team_state.clear()
	_player_recap = {}
	_fill_team()


## The Encounter setup for the next fight, with health and mana carried over.
func next_fight_setup() -> Dictionary:
	var level := player.level
	var used := {"tank": 0, "healer": 0, "dps": 0}
	var units: Array = []
	var player_spot := _take_spot(player.role, used)
	units.append(AgentBuilder.build(player.build_spec({"id": PLAYER_ID, "name": codename,
		"x": player_spot.x, "y": player_spot.y})))
	for mate in teammates:
		var spot := _take_spot(str(mate["role"]), used)
		units.append(_build_teammate(mate, level, spot))
	for u in units:
		_apply_carried_state(u)
	var tank_id := PLAYER_ID if player.role == "tank" else ""
	for mate in teammates:
		if mate["role"] == "tank":
			tank_id = str(mate["id"])
	var enemies := Missions.enemies(mission_index, fight_index, level, heat)
	var threat := {}
	var targets := {}
	if tank_id != "" and not bool(team_state.get(tank_id, {}).get("downed", false)):
		for e in enemies:
			threat[e["id"]] = {tank_id: 300.0}
			targets[e["id"]] = tank_id
	units.append_array(enemies)
	return {"units": units, "threat": threat, "targets": targets}


## Applies a finished fight. Returns a report for the screens:
## {outcome, summary, xp, levels, loot, revived, fallen, mission_complete,
##  operation_complete, run_over}
func resolve_fight(enc: Encounter) -> Dictionary:
	var report := {"outcome": enc.outcome, "summary": FightReport.summarize(enc, PLAYER_ID),
		"xp": 0, "levels": 0, "loot": [], "revived": [], "fallen": [],
		"mission_complete": false, "operation_complete": false, "run_over": false,
		"boss": boss_id(), "mission": mission_name(), "fight": fight_index + 1, "fights": fights_in_mission(),
		"notable": false}
	var was_boss := is_boss_fight()
	game_seconds += enc.time()
	var recap := FightReport.death_recap(enc, PLAYER_ID)
	if not recap.is_empty():
		_player_recap = recap
	if enc.outcome != Encounter.Outcome.VICTORY:
		_die("The team was wiped out" if enc.outcome == Encounter.Outcome.WIPE else "The fight dragged on until the team fell")
		report["run_over"] = true
		report["notable"] = true
		return report
	fights_won += 1
	var defeated := enc.events_of_type("defeated").size()
	kills += defeated
	var xp := defeated * TRASH_XP + (BOSS_XP if is_boss_fight() else 0)
	report["xp"] = xp
	report["levels"] = player.gain_xp(xp)
	report["loot"] = _roll_loot(defeated)
	var revived := Rest.apply(enc.units)
	report["revived"] = revived
	for u in enc.units:
		if u.team == SimUnit.Team.AGENTS and not u.is_pet:
			team_state[u.id] = {"health_fraction": u.health_fraction(), "resource": u.resource, "downed": u.downed}
	fight_index += 1
	if fight_index >= fights_in_mission():
		_end_mission(report)
	report["notable"] = _is_notable(enc, report, was_boss)
	return report


## Whether a fight deserves the full after-action report rather than the short
## card (spec 002): someone went down or came back, a rare drop, a boss kill,
## or the end of the mission or run. Level-ups open their own panel anyway.
func _is_notable(enc: Encounter, report: Dictionary, was_boss: bool) -> bool:
	if was_boss or bool(report["run_over"]) or bool(report["mission_complete"]):
		return true
	if not enc.events_of_type("downed").is_empty() or not enc.events_of_type("revived").is_empty():
		return true
	if not (report["revived"] as Array).is_empty():
		return true
	for item in report["loot"]:
		if Items.RARITIES.find(str(item.get("rarity", "standard"))) >= 2:
			return true
	return false


func _end_mission(report: Dictionary) -> void:
	report["mission_complete"] = true
	# Anyone still down when the mission ends is gone for good (decision 0004).
	if bool(team_state.get(PLAYER_ID, {}).get("downed", false)):
		_die("Left behind at the end of the mission")
		report["run_over"] = true
		return
	for mate in teammates.duplicate():
		if bool(team_state.get(str(mate["id"]), {}).get("downed", false)):
			teammates.erase(mate)
			fallen_teammates.append(mate["name"])
			report["fallen"].append(mate["name"])
	missions_won += 1
	mission_index += 1
	if mission_index >= MISSIONS_PER_OPERATION:
		mission_index = 0
		operation += 1
		heat += 1
		report["operation_complete"] = true
	phase = Phase.BRIEFING
	team_state.clear()


func _die(cause: String) -> void:
	phase = Phase.DEAD
	var fight_number := mini(fight_index + 1, fights_in_mission())
	death = {"cause": cause, "where": "%s, fight %d of %d" % [mission_name(), fight_number, fights_in_mission()],
		"recap": _player_recap, "operation": operation, "heat": heat, "level": player.level}


# --- Team ---------------------------------------------------------------------

## Fills every open role (1 tank, 1 healer, 3 damage) with fresh recruits.
func _fill_team() -> void:
	var open: Array = TEAM_ROLES.duplicate()
	open.erase(player.role)
	for mate in teammates:
		open.erase(mate["role"])
	for role in open:
		_recruits += 1
		teammates.append({"id": "mate_%d" % _recruits, "name": _recruit_name(), "class": _pick_class(str(role)), "role": role})


## A class for a recruit: one nobody on the team has yet, if possible.
func _pick_class(role: String) -> String:
	var taken: Array = [player.class_id]
	for mate in teammates:
		taken.append(mate["class"])
	var options: Array = []
	for class_id in ROLE_CLASSES[role]:
		if not taken.has(class_id):
			options.append(class_id)
	if options.is_empty():
		options = ROLE_CLASSES[role]
	return str(options[absi(hash([rng_seed, _recruits, role])) % options.size()])


## Hybrids can change role between missions; the team reshuffles around them.
func change_player_role(new_role: String) -> bool:
	if phase != Phase.BRIEFING or not player.set_role(new_role):
		return false
	for mate in teammates:
		if mate["role"] == new_role:
			teammates.erase(mate)
			break
	_fill_team()
	return true


func _recruit_name() -> String:
	var taken: Array = [codename]
	for mate in teammates:
		taken.append(mate["name"])
	var start := absi(hash([rng_seed, _recruits])) % CODENAMES.size()
	for i in CODENAMES.size():
		var candidate := CODENAMES[(start + i) % CODENAMES.size()]
		if not taken.has(candidate):
			return candidate
	return "Agent %d" % _recruits


## AI teammates level with the player and make the same simple choices as the
## autopilot, so they get skills and talents too.
func _build_teammate(mate: Dictionary, level: int, spot: Vector2) -> Dictionary:
	var mate_progress := AgentProgress.new(str(mate["class"]), str(mate["role"]), absi(hash([rng_seed, mate["id"]])))
	while mate_progress.level < level:
		mate_progress.gain_xp(AgentProgress.xp_for_next(mate_progress.level))
	Autopilot.choose(mate_progress)
	return AgentBuilder.build(mate_progress.build_spec({"id": mate["id"], "name": mate["name"], "x": spot.x, "y": spot.y}))


func _take_spot(role: String, used: Dictionary) -> Vector2:
	var spots: Array = ROLE_SPOTS.get(role, ROLE_SPOTS["dps"])
	var i := int(used.get(role, 0))
	used[role] = i + 1
	return spots[mini(i, spots.size() - 1)] + Vector2(0.0, 1.5 * maxi(0, i - spots.size() + 1))


func _apply_carried_state(unit: Dictionary) -> void:
	var state: Dictionary = team_state.get(str(unit["id"]), {})
	if state.is_empty():
		return
	unit["health"] = float(unit["max_health"]) * float(state["health_fraction"])
	unit["resource_value"] = float(state["resource"])
	unit["downed"] = bool(state["downed"])


func _roll_loot(defeated: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = fight_seed()
	var item_level := player.level + heat
	var loot: Array = []
	for i in defeated:
		if rng.randf() < DROP_CHANCE:
			loot.append(Items.generate(rng, item_level))
	if is_boss_fight():
		loot.append_array(Bosses.drop(boss_id(), rng, item_level))
	for item in loot:
		player.pick_up(item)
	return loot


# --- Saving ---------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {
		"version": 1, "seed": rng_seed, "codename": codename, "player": player.to_dict(),
		"teammates": teammates.duplicate(true), "team_state": team_state.duplicate(true),
		"phase": phase, "operation": operation, "heat": heat, "mission_index": mission_index,
		"fight_index": fight_index, "fights_won": fights_won, "missions_won": missions_won,
		"kills": kills, "game_seconds": game_seconds, "fallen": fallen_teammates.duplicate(),
		"death": death.duplicate(true), "recruits": _recruits,
	}


static func from_dict(d: Dictionary) -> RunState:
	var r := RunState.new()
	r.rng_seed = int(d["seed"])
	r.codename = str(d["codename"])
	r.player = AgentProgress.from_dict(d["player"])
	r.teammates = (d["teammates"] as Array).duplicate(true)
	r.team_state = (d["team_state"] as Dictionary).duplicate(true)
	var phases: Array = [Phase.BRIEFING, Phase.MISSION, Phase.DEAD]
	r.phase = phases[clampi(int(d["phase"]), 0, phases.size() - 1)]
	r.operation = int(d["operation"])
	r.heat = int(d["heat"])
	r.mission_index = int(d["mission_index"])
	r.fight_index = int(d["fight_index"])
	r.fights_won = int(d["fights_won"])
	r.missions_won = int(d["missions_won"])
	r.kills = int(d["kills"])
	r.game_seconds = float(d["game_seconds"])
	r.fallen_teammates = (d.get("fallen", []) as Array).duplicate()
	r.death = (d.get("death", {}) as Dictionary).duplicate(true)
	r._recruits = int(d.get("recruits", 0))
	return r
