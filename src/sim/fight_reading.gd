class_name FightReading
extends RefCounted
## What happened in a fight, read once from its events: saves, kills, combo
## kills, signature hits, big hits, crits, interrupts and crowd control, with
## pets counting for their owner. Key moments, cinematic beats, the fight
## report, the harness and the hunters' file all ask it, so a "save" or a
## "kill" means the same thing on every screen. Reads events only.
##
## Feed events in order (the fight view streams them) or read a finished
## fight whole. Each moment is a dictionary with kind, tick, source (the
## owner, so a pet's work is its agent's), actor (who did it), target and
## kind-specific fields:
##   save: ability or effect, amount, before (health share), clutch, self, shield
##   big_hit / crit: ability, amount, crit
##   kill: boss, combo ({} or {source, setup, opening, ability}), signature_by
##   combo: setup, opening, ability, kill
##   signature: ability (the skill was used); signature_hit: ability, amount
##   interrupt: ability; control: effect, name; dispel: name
##   downed, revived

## A heal or shield on an agent below this share of health is a save...
const SAVE_BELOW := 0.25
## ...and below this a clutch save.
const CLUTCH_BELOW := 0.1
## A hit for this share of the target's health is a big hit.
const BIG_HIT := 0.2
## Events this close belong to the same moment (a kill and its combo).
const SAME_MOMENT_TICKS := 5

## unit id -> {team, max_health, boss, signatures}
var units: Dictionary
## Every moment so far, in order.
var moments: Array = []
var _enc: Encounter
var _owners: Dictionary = {}
var _totals: Dictionary = {}  # owner -> {damage: {ability: amount}, heal: {ability: amount}}
var _biggest: Dictionary = {}  # owner -> {damage: {...}, heal: {...}}
var _combos: Dictionary = {}  # target -> {tick, source, setup, opening, ability}
var _kills: Dictionary = {}  # target -> tick
var _signature_hits: Dictionary = {}  # target -> {tick, source}


func _init(unit_info: Dictionary = {}, enc: Encounter = null) -> void:
	units = unit_info
	_enc = enc


## A finished fight, read whole.
static func read(enc: Encounter) -> FightReading:
	var r := for_encounter(enc)
	for e in enc.events:
		r.feed(e)
	return r


## An empty reading for a fight, to stream its events into.
static func for_encounter(enc: Encounter) -> FightReading:
	var r := FightReading.new({}, enc)
	for u in enc.units:
		r.units[u.id] = info_of(u)
	return r


## A reading of hand-made events (tests) with unit info.
static func from_events(events: Array, unit_info: Dictionary) -> FightReading:
	var r := FightReading.new(unit_info.duplicate(true))
	for e in events:
		r.feed(e)
	return r


static func info_of(u: SimUnit) -> Dictionary:
	var signatures: Array = []
	for ab in u.abilities:
		if ab.signature:
			signatures.append(ab.id)
	return {"team": "agents" if u.team == SimUnit.Team.AGENTS else "enemies", "max_health": u.max_health,
		"boss": u.is_boss, "pet": u.is_pet, "signatures": signatures}


## The agent who gets the credit for a unit's work: its owner for a pet.
func owner_of(id: String) -> String:
	return str(_owners.get(id, id))


func is_agent(id: String) -> bool:
	return str(_info(id).get("team", "")) == "agents"


func moments_of(kind: String) -> Array:
	return moments.filter(func(m): return str(m["kind"]) == kind)


## Damage each agent dealt to enemies, pets included: {agent: amount}.
func damage_by_agent() -> Dictionary:
	var out := {}
	for id in _totals:
		var total := 0.0
		for ability in _totals[id]["damage"]:
			total += float(_totals[id]["damage"][ability])
		if total > 0.0:
			out[id] = total
	return out


## An agent's damage and healing by ability: {damage: {ability: amount}, heal: {...}}.
func by_ability(id: String) -> Dictionary:
	return _totals.get(id, {"damage": {}, "heal": {}})


## An agent's biggest single hit or heal ("damage" or "heal"):
## {amount, target, ability, actor, tick} or {}.
func biggest(id: String, kind: String) -> Dictionary:
	return _biggest.get(id, {}).get(kind, {})


## Reads one event and returns the moments it makes (often none).
func feed(e: Dictionary) -> Array:
	var made: Array = []
	var tick := int(e.get("tick", 0))
	var actor := str(e.get("source", ""))
	var source := owner_of(actor)
	var target := str(e.get("target", ""))
	var ability := str(e.get("ability", ""))
	match str(e.get("type", "")):
		"summoned":
			_owners[target] = source
			if _enc != null and _enc.unit(target) != null:
				units[target] = info_of(_enc.unit(target))
		"damage":
			var amount := float(e.get("amount", 0.0))
			var crit := bool(e.get("crit", false))
			if is_agent(source) and not is_agent(target):
				_add(source, "damage", ability, amount, target, actor, tick)
			var max_health := float(_info(target).get("max_health", 0.0))
			if max_health > 0.0 and amount >= max_health * BIG_HIT:
				made.append(_moment("big_hit", tick, source, actor, target, {"ability": ability, "amount": amount, "crit": crit}))
			elif crit:
				made.append(_moment("crit", tick, source, actor, target, {"ability": ability, "amount": amount, "crit": true}))
			if _is_signature(actor, ability):
				_signature_hits[target] = {"tick": tick, "source": source}
				made.append(_moment("signature_hit", tick, source, actor, target, {"ability": ability, "amount": amount}))
		"heal":
			var amount := float(e.get("amount", 0.0))
			if is_agent(source):
				_add(source, "heal", ability, amount, target, actor, tick)
			var max_health := float(_info(target).get("max_health", 0.0))
			if is_agent(target) and amount > 0.0 and max_health > 0.0:
				var before := float(e.get("before", max_health)) / max_health
				if before < SAVE_BELOW:
					made.append(_save(tick, source, actor, target, before, {"ability": ability, "amount": amount, "shield": false}))
			if _is_signature(actor, ability):
				made.append(_moment("signature_hit", tick, source, actor, target, {"ability": ability, "amount": amount}))
		"effect_applied":
			if bool(e.get("absorb", false)) and is_agent(source) and is_agent(target) and float(e.get("health", 1.0)) < SAVE_BELOW:
				made.append(_save(tick, source, actor, target, float(e["health"]),
					{"ability": str(e.get("effect", "")), "name": str(e.get("name", "")), "shield": true}))
			elif bool(e.get("disables", false)) and is_agent(source) and not is_agent(target) \
					and not Openings.exists(str(e.get("effect", ""))):
				made.append(_moment("control", tick, source, actor, target, {"effect": str(e.get("effect", "")), "name": str(e.get("name", ""))}))
		"ability_used":
			if _is_signature(actor, ability):
				made.append(_moment("signature", tick, source, actor, target, {"ability": ability}))
		"combo":
			if is_agent(source):
				var setup := owner_of(str(e.get("setup", actor)))
				_combos[target] = {"tick": tick, "source": source, "setup": setup, "opening": str(e.get("opening", "")), "ability": ability}
				made.append(_moment("combo", tick, source, actor, target, {"setup": setup, "opening": str(e.get("opening", "")),
					"ability": ability, "kill": _recent_kill(target, tick)}))
		"defeated":
			if not is_agent(target):
				_kills[target] = tick
				var combo: Dictionary = _combos[target] if _recent(_combos, target, tick) else {}
				var signature_by := str(_signature_hits[target]["source"]) if _recent(_signature_hits, target, tick) else ""
				made.append(_moment("kill", tick, source, actor, target, {"boss": bool(_info(target).get("boss", false)),
					"combo": combo.duplicate(), "signature_by": signature_by}))
		"downed":
			made.append(_moment("downed", tick, source, actor, target, {}))
		"revived":
			made.append(_moment("revived", tick, source, actor, target, {}))
		"interrupted":
			if is_agent(source):
				made.append(_moment("interrupt", tick, source, actor, target, {"ability": ability}))
		"dispelled":
			if is_agent(source):
				made.append(_moment("dispel", tick, source, actor, target, {"name": str(e.get("name", ""))}))
	moments.append_array(made)
	return made


func _save(tick: int, source: String, actor: String, target: String, before: float, extra: Dictionary) -> Dictionary:
	extra.merge({"before": before, "clutch": before < CLUTCH_BELOW, "self": source == target})
	return _moment("save", tick, source, actor, target, extra)


func _moment(kind: String, tick: int, source: String, actor: String, target: String, extra: Dictionary) -> Dictionary:
	var m := {"kind": kind, "tick": tick, "source": source, "actor": actor, "target": target}
	m.merge(extra)
	return m


func _add(owner: String, kind: String, ability: String, amount: float, target: String, actor: String, tick: int) -> void:
	if not _totals.has(owner):
		_totals[owner] = {"damage": {}, "heal": {}}
		_biggest[owner] = {}
	var by: Dictionary = _totals[owner][kind]
	by[ability] = float(by.get(ability, 0.0)) + amount
	if amount > float(_biggest[owner].get(kind, {}).get("amount", 0.0)):
		_biggest[owner][kind] = {"amount": amount, "target": target, "ability": ability, "actor": actor, "tick": tick}


func _info(id: String) -> Dictionary:
	if not units.has(id) and _enc != null and _enc.unit(id) != null:
		units[id] = info_of(_enc.unit(id))
	return units.get(id, {})


func _is_signature(actor: String, ability: String) -> bool:
	return (_info(actor).get("signatures", []) as Array).has(ability)


func _recent(table: Dictionary, target: String, tick: int) -> bool:
	return table.has(target) and tick - int(table[target]["tick"]) <= SAME_MOMENT_TICKS


func _recent_kill(target: String, tick: int) -> bool:
	return _kills.has(target) and absi(tick - int(_kills[target])) <= SAME_MOMENT_TICKS
