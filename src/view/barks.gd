class_name Barks
extends RefCounted
## Voice lines in the fight (spec 004, ticket 06): the story bible's lines,
## said by the characters who own them, as speech balloons. One character
## shouts a start line when the agents burst in; an enemy who knocks an
## agent down gloats; the last henchman standing, and a boss, get last words.
##
## Never two in the same breath: one balloon at a time, and a new line waits
## until BREATH seconds of fight time after the last one. A boss's lines are
## the show, so they always play (replacing whatever is up). Reads the fight
## only; nothing here changes it.

## Fight seconds between two lines.
const BREATH := 4.0

var _last := -INF
var _spoken := 0
var _seed := 0


## seed picks which of a character's lines come first, so fights vary.
func _init(seed_: int = 0) -> void:
	_seed = absi(seed_)


## The line a character shouts as the agents burst in: the boss's if there
## is one, else the first enemy with a voice. {unit, text, kind} or {}.
func opening(enc: Encounter) -> Dictionary:
	var speaker: SimUnit = null
	for u in enc.units:
		if u.team == SimUnit.Team.ENEMIES and not voice_of(u).is_empty():
			if u.is_boss:
				speaker = u
				break
			if speaker == null:
				speaker = u
	if speaker == null:
		return {}
	return _say(speaker, "start", enc, true)


## The line one event makes someone say, or {}. made is the fight reading's
## moments for the event.
func feed(made: Array, enc: Encounter) -> Dictionary:
	var said := {}
	for m in made:
		var victim := enc.unit(str(m["target"]))
		match str(m["kind"]):
			"downed":
				var killer := enc.unit(str(m["actor"]))
				if killer == null or killer.team != SimUnit.Team.ENEMIES:
					killer = enc.unit(str(m["source"]))
				if killer != null and killer.team == SimUnit.Team.ENEMIES and killer.is_alive():
					said = _say(killer, "kill", enc, killer.is_boss)
			"kill":
				if victim == null:
					continue
				if victim.is_boss or _last_henchman(victim, enc):
					said = _say(victim, "death", enc, victim.is_boss)
		if not said.is_empty():
			return said
	return {}


## A character's voice from the bible ("Hunter" elites speak as themselves).
static func voice_of(u: SimUnit) -> Dictionary:
	return StoryBible.voice(u.display_name.trim_prefix("Hunter "))


func _last_henchman(victim: SimUnit, enc: Encounter) -> bool:
	if victim.team != SimUnit.Team.ENEMIES:
		return false
	for u in enc.units:
		if u != victim and u.team == SimUnit.Team.ENEMIES and u.is_alive():
			return false
	return true


func _say(u: SimUnit, kind: String, enc: Encounter, always: bool) -> Dictionary:
	var lines: Array = voice_of(u).get("lines", {}).get(kind, [])
	if lines.is_empty():
		return {}
	var now := enc.time()
	if not always and now - _last < BREATH:
		return {}
	_last = now
	# A different line each time, starting from the fight's seed.
	var text := str(lines[(_seed + _spoken) % lines.size()])
	_spoken += 1
	return {"unit": u.id, "text": text, "kind": kind}
