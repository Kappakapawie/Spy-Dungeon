class_name FightEffects
extends RefCounted
## Comic hit effects for the 2.5D room (spec 004, ticket 05): a shot from
## range leaves a tracer, a hit an impact star (bigger on a big hit or a
## crit), a heal rising pluses, a shield a pop. Ticks of damage or healing
## over time make none, so a poisoned enemy doesn't look shot every second.
## Reads events only; the fight view draws what's live at the room's screen
## points, and ages them with animation time (slow in beats, still on pause).
##
## Each effect: {kind, from, to, size, life, age, t} where t runs 0 to 1.

const MAX_EFFECTS := 40
const LIFE := {"tracer": 0.12, "impact": 0.25, "heal": 0.7, "shield": 0.35}
## A big hit or crit's star is this much bigger.
const BIG := 1.8

var _effects: Array = []


## Adds the effects one event makes; made is the fight reading's moments.
func add_event(e: Dictionary, made: Array, enc: Encounter) -> void:
	var src := enc.unit(str(e.get("source", "")))
	var dst := enc.unit(str(e.get("target", "")))
	if dst == null or bool(e.get("periodic", false)):
		return
	match str(e.get("type", "")):
		"damage":
			if src != null and src != dst and src.team != dst.team \
					and src.distance_to(dst) > Encounter.MELEE_RANGE + 0.5:
				_add("tracer", src.id, dst.id, 1.0)
			var big := bool(e.get("crit", false)) or made.any(func(m): return str(m["kind"]) == "big_hit" and str(m["target"]) == dst.id)
			_add("impact", str(e.get("source", "")), dst.id, BIG if big else 1.0)
		"heal":
			if float(e.get("amount", 0.0)) > 0.0:
				_add("heal", str(e.get("source", "")), dst.id, 1.0)
		"effect_applied":
			if bool(e.get("absorb", false)):
				_add("shield", str(e.get("source", "")), dst.id, 1.0)


func advance(dt: float) -> void:
	for f in _effects:
		f["age"] = float(f["age"]) + dt
		f["t"] = clampf(float(f["age"]) / float(f["life"]), 0.0, 1.0)
	_effects = _effects.filter(func(f): return float(f["age"]) < float(f["life"]))


## The effects showing now, oldest first.
func live() -> Array:
	return _effects


func clear() -> void:
	_effects.clear()


func _add(kind: String, from: String, to: String, size: float) -> void:
	_effects.append({"kind": kind, "from": from, "to": to, "size": size, "life": float(LIFE[kind]), "age": 0.0, "t": 0.0})
	while _effects.size() > MAX_EFFECTS:
		_effects.pop_front()
