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

## The burst-in before a fight in a dressed lair: the henchmen at their jobs,
## then a startled jump as the agents arrive (spec 004, ticket 06). The fight
## clock hasn't started, so it counts as screen time between fights, not
## fight watching time.
const BURST_IN_SECONDS := 1.6
## The startled jump takes the last part of it.
const STARTLE_SECONDS := 0.5

const ORDINARY_GAP := 8.0
const SPECIAL_GAP := 3.0
## Real seconds a beat lasts.
const ORDINARY_SECONDS := 1.2
const SPECIAL_SECONDS := 1.8
## The fight's speed during a beat, as a share of the chosen speed.
const SLOW := 0.2
## A bigger moment this soon after the last beat upgrades it instead of waiting.
const SAME_MOMENT_TICKS := FightReading.SAME_MOMENT_TICKS

const PRIORITY := {"signature": 1, "save": 2, "combo_kill": 2, "signature_kill": 3, "boss_kill": 4}

## What the fight's events mean; the director only decides which become beats.
var reading: FightReading
## The beats played so far, in order.
var beats: Array = []


func _init(fight_reading: FightReading = null) -> void:
	reading = fight_reading if fight_reading != null else FightReading.new()


static func from_encounter(enc: Encounter) -> CinematicDirector:
	return CinematicDirector.new(FightReading.for_encounter(enc))


## Every beat a list of events plays, with unit info as FightReading takes it.
static func beats_for(events: Array, unit_info: Dictionary) -> Array:
	var d := CinematicDirector.new(FightReading.new(unit_info.duplicate(true)))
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
	return take(reading.feed(e))


## Decides which of these moments (from `reading`) becomes a beat.
func take(made: Array) -> Dictionary:
	var played := {}
	for m in made:
		var beat := _beat_for(m)
		if not beat.is_empty():
			played = beat
	return played


func _beat_for(m: Dictionary) -> Dictionary:
	var tick := int(m["tick"])
	var target := str(m["target"])
	match str(m["kind"]):
		"combo":
			if bool(m["kill"]):
				return _offer("combo_kill", tick, _pair(str(m["source"]), str(m["setup"])), target)
		"kill":
			var combo: Dictionary = m["combo"]
			if bool(m["boss"]):
				var agents := _pair(str(combo["source"]), str(combo["setup"])) if not combo.is_empty() else 					([str(m["source"])] if reading.is_agent(str(m["source"])) else [])
				return _offer("boss_kill", tick, agents, target)
			if not combo.is_empty():
				return _offer("combo_kill", tick, _pair(str(combo["source"]), str(combo["setup"])), target)
			if str(m["signature_by"]) != "":
				return _offer("signature_kill", tick, [str(m["signature_by"])], target)
		"signature":
			return _offer("signature", tick, [str(m["source"])], target)
		"save":
			if bool(m["clutch"]):
				return _offer("save", tick, _pair(str(m["source"]), target), target)
	return {}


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


## One agent, or two when they differ (payoff first).
static func _pair(a: String, b: String) -> Array:
	return [a] if a == b or b == "" else [a, b]
