class_name CinematicDirector
extends RefCounted
## Turns fight events into short cinematic beats (spec 003, ticket 09): combo
## kills, signature hits, clutch saves and boss kills. At most one ordinary
## beat per ORDINARY_GAP seconds of fight time; special beats (a combo kill
## using two agents' pieces, a signature kill, a boss kill) break through but
## never come closer than SPECIAL_GAP to the last beat. Reads events only and
## changes nothing; the fight view shows the beats and the harness times them.
## Kill cams get trimmed and rationed by players (Fallout and Sniper Elite
## mods and options shorten them and add cooldowns), hence short beats.

const ORDINARY_GAP := 8.0
const SPECIAL_GAP := 3.0
## Real seconds a beat lasts.
const ORDINARY_SECONDS := 1.2
const SPECIAL_SECONDS := 1.8
## The fight's speed during a beat, as a share of the chosen speed.
const SLOW := 0.2
## A heal or shield on someone below this share of health is a clutch save.
const CLUTCH_BELOW := 0.1
## A kill this soon after a combo or signature hit on the target is that kill;
## a later beat this close to the last one upgrades it instead of waiting.
const SAME_MOMENT_TICKS := 5

const PRIORITY := {"signature": 1, "save": 2, "combo_kill": 2, "signature_kill": 3, "boss_kill": 4}

## unit id -> {team, max_health, boss, signatures}
var units: Dictionary
## The beats played so far, in order.
var beats: Array = []
var _combos: Dictionary = {}  # target -> {tick, source, setup}
var _kills: Dictionary = {}  # target -> {tick, source}
var _signature_hits: Dictionary = {}  # target -> {tick, source}


func _init(unit_info: Dictionary = {}) -> void:
	units = unit_info


static func from_encounter(enc: Encounter) -> CinematicDirector:
	var info := {}
	for u in enc.units:
		var signatures: Array = []
		if u.class_id != "":
			var skills: Dictionary = ClassKits.kit(u.class_id).get("skills", {})
			for id in skills:
				if bool(skills[id].get("signature", false)):
					signatures.append(id)
		info[u.id] = {"team": "agents" if u.team == SimUnit.Team.AGENTS else "enemies",
			"max_health": u.max_health, "boss": Bosses.IDS.has(u.id), "signatures": signatures}
	return CinematicDirector.new(info)


## Every beat a list of events plays.
static func beats_for(events: Array, unit_info: Dictionary) -> Array:
	var d := CinematicDirector.new(unit_info)
	for e in events:
		d.feed(e)
	return d.beats


## Real watching time for a fight of `game_seconds` at `speed` with these
## beats: during a beat the fight runs at SLOW of the speed, so each beat adds
## its length times (1 - SLOW). {beat_seconds, real_seconds, share}.
static func watch(played: Array, game_seconds: float, speed: float) -> Dictionary:
	var beat_seconds := 0.0
	for b in played:
		beat_seconds += float(b["seconds"])
	var real := game_seconds / speed + beat_seconds * (1.0 - SLOW)
	return {"beat_seconds": beat_seconds, "real_seconds": real, "share": beat_seconds / maxf(real, 0.001)}


## Reads one event; returns the beat that plays now ({} for none). A beat with
## "replaces" true upgrades the beat that started a moment ago.
func feed(e: Dictionary) -> Dictionary:
	var tick := int(e.get("tick", 0))
	var source := str(e.get("source", ""))
	var target := str(e.get("target", ""))
	match str(e.get("type", "")):
		"combo":
			if not _is_agent(source):
				return {}
			_combos[target] = {"tick": tick, "source": source, "setup": str(e.get("setup", source))}
			if _recent(_kills, target, tick):
				return _combo_kill(target, tick)
		"defeated":
			if _is_agent(target):
				return {}
			_kills[target] = {"tick": tick, "source": source}
			if bool(units.get(target, {}).get("boss", false)):
				var agents := [source] if _is_agent(source) else []
				if _recent(_combos, target, tick):
					agents = _pair(str(_combos[target]["source"]), str(_combos[target]["setup"]))
				return _offer("boss_kill", tick, agents, target)
			if _recent(_combos, target, tick):
				return _combo_kill(target, tick)
			if _recent(_signature_hits, target, tick):
				return _offer("signature_kill", tick, [str(_signature_hits[target]["source"])], target)
		"damage":
			if _is_signature(source, str(e.get("ability", ""))):
				_signature_hits[target] = {"tick": tick, "source": source}
		"ability_used":
			if _is_signature(source, str(e.get("ability", ""))):
				return _offer("signature", tick, [source], target)
		"heal":
			var max_health := float(units.get(target, {}).get("max_health", 0.0))
			if _is_agent(target) and float(e.get("amount", 0.0)) > 0.0 and max_health > 0.0 \
					and float(e.get("before", max_health)) < max_health * CLUTCH_BELOW:
				return _offer("save", tick, _pair(source, target), target)
		"effect_applied":
			if bool(e.get("absorb", false)) and _is_agent(target) and float(e.get("health", 1.0)) < CLUTCH_BELOW:
				return _offer("save", tick, _pair(source, target), target)
	return {}


func _combo_kill(target: String, tick: int) -> Dictionary:
	var combo: Dictionary = _combos[target]
	return _offer("combo_kill", tick, _pair(str(combo["source"]), str(combo["setup"])), target)


## Plays a beat if the cooldown allows it, or upgrades one from a moment ago.
func _offer(kind: String, tick: int, agents: Array, target: String) -> Dictionary:
	var special := kind in ["signature_kill", "boss_kill"] or (kind == "combo_kill" and agents.size() > 1)
	var beat := {"kind": kind, "special": special, "tick": tick, "agents": agents, "target": target,
		"seconds": SPECIAL_SECONDS if special else ORDINARY_SECONDS, "priority": int(PRIORITY[kind]) + (2 if special else 0)}
	if not beats.is_empty():
		var last: Dictionary = beats[-1]
		if tick - int(last["tick"]) <= SAME_MOMENT_TICKS:
			if int(beat["priority"]) <= int(last["priority"]):
				return {}
			beat["tick"] = int(last["tick"])
			beat["replaces"] = true
			beats[-1] = beat
			return beat
		var gap := float(tick - int(last["tick"])) / Encounter.TICKS_PER_SECOND
		if gap < (SPECIAL_GAP if special else ORDINARY_GAP):
			return {}
	beats.append(beat)
	return beat


func _recent(table: Dictionary, target: String, tick: int) -> bool:
	return table.has(target) and tick - int(table[target]["tick"]) <= SAME_MOMENT_TICKS


func _is_agent(id: String) -> bool:
	return str(units.get(id, {}).get("team", "")) == "agents"


func _is_signature(source: String, ability: String) -> bool:
	return _is_agent(source) and (units[source].get("signatures", []) as Array).has(ability)


## One agent, or two when they differ (payoff first).
static func _pair(a: String, b: String) -> Array:
	return [a] if a == b or b == "" else [a, b]
