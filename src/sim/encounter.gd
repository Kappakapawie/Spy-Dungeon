class_name Encounter
extends RefCounted
## One fight, simulated in fixed 0.1-second ticks with a seeded random
## generator: the same setup and seed always give the same event log.
##
## Setup dictionary:
##   units:   Array of unit dictionaries (see SimUnit.from_dict)
##   threat:  optional {enemy_id: {unit_id: threat}} already built before the pull
##   targets: optional {enemy_id: unit_id} the enemy is already attacking

enum Outcome { ONGOING, VICTORY, WIPE, TIMEOUT }

const TICK := 0.1
const TICKS_PER_SECOND := 10
const GCD_TICKS := 15
const MELEE_RANGE := 5.0
const MELEE_SWITCH := 1.1
const RANGED_SWITCH := 1.3
const MANA_REGEN_DELAY_TICKS := 50
const FOCUS_PER_TICK := 1.0
const TAUNT_TICKS := 30
const HEAL_THREAT := 0.5
const ADRENALINE_FROM_DEALT := 0.15
const ADRENALINE_FROM_TAKEN := 0.25
const ARMOR_CONSTANT := 500.0
const REACH_MARGIN := 0.1
## Radians between neighbouring agents' spots around a target.
const SLOT_SPREAD := 0.6
const SPOT_TOLERANCE := 0.3

var units: Array[SimUnit] = []
var tick: int = 0
var outcome: Outcome = Outcome.ONGOING
var events: Array[Dictionary] = []

var _rng := RandomNumberGenerator.new()
var _threat: Dictionary = {}  # enemy id -> {unit id: float}, insertion-ordered


func _init(setup: Dictionary, rng_seed: int) -> void:
	_rng.seed = rng_seed
	for d in setup.get("units", []):
		units.append(SimUnit.from_dict(d))
	for u in units:
		if u.team == SimUnit.Team.ENEMIES:
			_threat[u.id] = {}
	var pre_threat: Dictionary = setup.get("threat", {})
	for enemy_id in pre_threat:
		var table: Dictionary = pre_threat[enemy_id]
		for unit_id in table:
			_threat[enemy_id][unit_id] = float(table[unit_id])
	var pre_targets: Dictionary = setup.get("targets", {})
	for enemy_id in pre_targets:
		unit(enemy_id).current_target = unit(str(pre_targets[enemy_id]))


# --- Reading state -----------------------------------------------------------

func time() -> float:
	return tick * TICK


func unit(unit_id: String) -> SimUnit:
	for u in units:
		if u.id == unit_id:
			return u
	return null


func threat_of(enemy_id: String, unit_id: String) -> float:
	return float(_threat.get(enemy_id, {}).get(unit_id, 0.0))


func events_of_type(type: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for e in events:
		if e["type"] == type:
			found.append(e)
	return found


# --- Running -----------------------------------------------------------------

func step() -> void:
	if outcome != Outcome.ONGOING:
		return
	for u in units:
		if u.is_alive():
			_update_timers(u)
	for u in units:
		if not u.is_alive() or outcome != Outcome.ONGOING:
			continue
		if u.team == SimUnit.Team.AGENTS:
			_act_agent(u)
		else:
			_act_enemy(u)
		_check_outcome()
	tick += 1


func step_seconds(seconds: float) -> void:
	for i in roundi(seconds * TICKS_PER_SECOND):
		step()


func run(max_seconds: float = 300.0) -> Outcome:
	var last_tick := roundi(max_seconds * TICKS_PER_SECOND)
	while outcome == Outcome.ONGOING and tick < last_tick:
		step()
	if outcome == Outcome.ONGOING:
		outcome = Outcome.TIMEOUT
		_emit("timeout", {})
	return outcome


# --- Timers and resources ----------------------------------------------------

func _update_timers(u: SimUnit) -> void:
	u.gcd_ticks = maxi(u.gcd_ticks - 1, 0)
	for ability_id in u.cooldown_ticks:
		u.cooldown_ticks[ability_id] = maxi(int(u.cooldown_ticks[ability_id]) - 1, 0)
	u.taunt_ticks = maxi(u.taunt_ticks - 1, 0)
	match u.resource_kind:
		SimUnit.ResourceKind.FOCUS:
			u.resource = minf(u.resource + FOCUS_PER_TICK, u.max_resource)
		SimUnit.ResourceKind.MANA:
			if tick - u.last_mana_spend_tick >= MANA_REGEN_DELAY_TICKS:
				u.resource = minf(u.resource + u.mana_regen * TICK, u.max_resource)


# --- Agents ------------------------------------------------------------------

func _act_agent(u: SimUnit) -> void:
	if u.casting != null:
		_progress_cast(u)
		return
	for i in u.rules.size():
		var rule := u.rules[i]
		var ab := u.ability(rule.ability_id)
		if ab == null:
			continue
		var target := _rule_target(u, rule, ab)
		if target != null and _can_use(u, ab, target):
			_emit("rule_fired", {"source": u.id, "rule": i, "label": rule.label, "ability": ab.id, "target": target.id})
			_start(u, ab, target)
			return
	for ab in u.abilities:
		var target := _default_target(u, ab)
		if target != null and _can_use(u, ab, target):
			_start(u, ab, target)
			return
	_move_agent(u)


func _rule_target(u: SimUnit, rule: SimRule, ab: SimAbility) -> SimUnit:
	match rule.condition:
		SimRule.Condition.ALWAYS:
			return _default_target(u, ab)
		SimRule.Condition.SELF_HEALTH_BELOW:
			if u.health_fraction() < rule.threshold:
				return u if ab.target != SimAbility.Target.ENEMY else _default_target(u, ab)
		SimRule.Condition.ALLY_HEALTH_BELOW:
			var ally := _lowest_ally(u)
			if ally != null and ally.health_fraction() < rule.threshold:
				return ally
		SimRule.Condition.ENEMY_TARGET_NOT_ME:
			for e in _alive(SimUnit.Team.ENEMIES):
				if e.current_target != null and e.current_target != u:
					return e
	return null


func _default_target(u: SimUnit, ab: SimAbility) -> SimUnit:
	match ab.target:
		SimAbility.Target.SELF:
			return u
		SimAbility.Target.ALLY:
			var ally := _lowest_ally(u)
			if ally != null and ally.health_fraction() < 1.0:
				return ally
			return null
		_:
			var foes := _alive(_other_team(u.team))
			return foes[0] if not foes.is_empty() else null


func _lowest_ally(u: SimUnit) -> SimUnit:
	var best: SimUnit = null
	for a in _alive(u.team):
		if best == null or a.health_fraction() < best.health_fraction():
			best = a
	return best


func _move_agent(u: SimUnit) -> void:
	var reach := INF
	for ab in u.abilities:
		if ab.target == SimAbility.Target.ENEMY:
			reach = minf(reach, ab.reach)
	if reach == INF:
		return
	var foes := _alive(SimUnit.Team.ENEMIES)
	if foes.is_empty():
		return
	# Each agent heads for its own spot around the target so the team spreads out.
	var target := foes[0]
	var slot := _alive(SimUnit.Team.AGENTS).find(u)
	var angle := PI + (slot - 2) * SLOT_SPREAD
	var spot := target.position + Vector2.from_angle(angle) * (reach * 0.8)
	_move_toward_spot(u, target, spot, reach)


# --- Enemies -----------------------------------------------------------------

func _act_enemy(e: SimUnit) -> void:
	if e.casting != null:
		_progress_cast(e)
		return
	_choose_enemy_target(e)
	var target := e.current_target
	if target == null:
		return
	for ab in e.abilities:
		if ab.target == SimAbility.Target.ENEMY and _can_use(e, ab, target):
			_start(e, ab, target)
			return
	var reach := INF
	for ab in e.abilities:
		reach = minf(reach, ab.reach)
	if reach != INF:
		_move_toward(e, target, reach)


func _choose_enemy_target(e: SimUnit) -> void:
	if e.current_target != null and not e.current_target.is_alive():
		e.current_target = null
	if e.taunt_ticks > 0 and e.current_target != null:
		return
	var table: Dictionary = _threat[e.id]
	var top: SimUnit = null
	var top_threat := -1.0
	for unit_id in table:
		var candidate := unit(unit_id)
		if candidate == null or not candidate.is_alive():
			continue
		if float(table[unit_id]) > top_threat:
			top = candidate
			top_threat = float(table[unit_id])
	if top == null:
		if e.current_target == null:
			var agents := _alive(SimUnit.Team.AGENTS)
			if not agents.is_empty():
				_set_target(e, agents[0])
		return
	if e.current_target == null:
		_set_target(e, top)
		return
	if top == e.current_target:
		return
	var current_threat := threat_of(e.id, e.current_target.id)
	var factor := MELEE_SWITCH if e.distance_to(top) <= MELEE_RANGE else RANGED_SWITCH
	if top_threat > current_threat * factor:
		_set_target(e, top)


func _set_target(e: SimUnit, target: SimUnit) -> void:
	if e.current_target == target:
		return
	e.current_target = target
	_emit("target_changed", {"source": e.id, "target": target.id})


# --- Using abilities ---------------------------------------------------------

func _can_use(u: SimUnit, ab: SimAbility, target: SimUnit) -> bool:
	if not target.is_alive():
		return false
	if int(u.cooldown_ticks.get(ab.id, 0)) > 0:
		return false
	if ab.on_global_cooldown and u.gcd_ticks > 0:
		return false
	if ab.cost > 0.0 and u.resource < ab.cost:
		return false
	if ab.target != SimAbility.Target.SELF and u.distance_to(target) > ab.reach:
		return false
	return true


func _start(u: SimUnit, ab: SimAbility, target: SimUnit) -> void:
	if ab.cost > 0.0:
		u.resource -= ab.cost
		if u.resource_kind == SimUnit.ResourceKind.MANA:
			u.last_mana_spend_tick = tick
	if ab.cooldown > 0.0:
		u.cooldown_ticks[ab.id] = roundi(ab.cooldown * TICKS_PER_SECOND)
	if ab.on_global_cooldown:
		u.gcd_ticks = GCD_TICKS
	_emit("ability_used", {"source": u.id, "ability": ab.id, "target": target.id})
	if ab.cast_time > 0.0:
		u.casting = ab
		u.cast_target = target
		u.cast_ticks = roundi(ab.cast_time * TICKS_PER_SECOND)
	else:
		_resolve(u, ab, target)


func _progress_cast(u: SimUnit) -> void:
	u.cast_ticks -= 1
	if u.cast_ticks > 0:
		return
	var ab := u.casting
	var target := u.cast_target
	u.casting = null
	u.cast_target = null
	if target != null and target.is_alive():
		_resolve(u, ab, target)


func _resolve(u: SimUnit, ab: SimAbility, target: SimUnit) -> void:
	match ab.effect:
		SimAbility.Effect.DAMAGE:
			var amount := ab.amount + u.power
			var crit := false
			if u.crit_chance > 0.0 and _rng.randf() < u.crit_chance:
				crit = true
				amount *= 2.0
			if ab.physical:
				amount *= 1.0 - target.armor / (target.armor + ARMOR_CONSTANT)
			_deal_damage(u, target, amount, crit, ab)
		SimAbility.Effect.HEAL:
			var healed := minf(ab.amount + u.power, target.max_health - target.health)
			target.health += healed
			_emit("heal", {"source": u.id, "target": target.id, "ability": ab.id, "amount": healed})
			_add_heal_threat(u, healed)
		SimAbility.Effect.TAUNT:
			_taunt(u, target)


func _deal_damage(src: SimUnit, dst: SimUnit, amount: float, crit: bool, ab: SimAbility) -> void:
	dst.health -= amount
	_emit("damage", {"source": src.id, "target": dst.id, "ability": ab.id, "amount": amount, "crit": crit})
	if src.team == SimUnit.Team.AGENTS and dst.team == SimUnit.Team.ENEMIES:
		_add_threat(dst, src, amount * ab.threat_multiplier * src.threat_multiplier)
	if src.resource_kind == SimUnit.ResourceKind.ADRENALINE:
		src.resource = minf(src.resource + amount * ADRENALINE_FROM_DEALT, src.max_resource)
	if dst.resource_kind == SimUnit.ResourceKind.ADRENALINE:
		dst.resource = minf(dst.resource + amount * ADRENALINE_FROM_TAKEN, dst.max_resource)
	if dst.health <= 0.0:
		dst.health = 0.0
		dst.downed = true
		dst.casting = null
		_emit("downed" if dst.team == SimUnit.Team.AGENTS else "defeated", {"target": dst.id, "source": src.id})


func _add_threat(enemy: SimUnit, source: SimUnit, amount: float) -> void:
	var table: Dictionary = _threat[enemy.id]
	table[source.id] = float(table.get(source.id, 0.0)) + amount


func _add_heal_threat(healer: SimUnit, healed: float) -> void:
	if healer.team != SimUnit.Team.AGENTS or healed <= 0.0:
		return
	var engaged: Array[SimUnit] = []
	for e in _alive(SimUnit.Team.ENEMIES):
		if e.current_target != null or not (_threat[e.id] as Dictionary).is_empty():
			engaged.append(e)
	for e in engaged:
		_add_threat(e, healer, healed * HEAL_THREAT * healer.threat_multiplier / engaged.size())


func _taunt(u: SimUnit, enemy: SimUnit) -> void:
	var table: Dictionary = _threat[enemy.id]
	var highest := 0.0
	for unit_id in table:
		highest = maxf(highest, float(table[unit_id]))
	table[u.id] = maxf(float(table.get(u.id, 0.0)), highest)
	enemy.taunt_ticks = TAUNT_TICKS
	_set_target(enemy, u)
	_emit("taunt", {"source": u.id, "target": enemy.id})


# --- Helpers -----------------------------------------------------------------

func _move_toward(u: SimUnit, target: SimUnit, reach: float) -> void:
	var distance := u.distance_to(target)
	if distance <= reach:
		return
	# Stop a little inside the reach so rounding never leaves a unit just short.
	var travel := minf(u.move_speed * TICK, distance - (reach - REACH_MARGIN))
	u.position += (target.position - u.position).normalized() * travel


func _move_toward_spot(u: SimUnit, target: SimUnit, spot: Vector2, reach: float) -> void:
	# Agents only move when they have nothing to use, so a unit already in reach
	# shuffles to its own spot between attacks instead of crowding its neighbours.
	var to_spot := spot - u.position
	if to_spot.length() < SPOT_TOLERANCE:
		return
	if u.distance_to(target) <= reach and to_spot.length() < reach:
		u.position += to_spot.normalized() * minf(u.move_speed * TICK * 0.5, to_spot.length())
		return
	var travel := minf(u.move_speed * TICK, to_spot.length())
	if travel <= 0.0:
		return
	u.position += to_spot.normalized() * travel


func _alive(team: SimUnit.Team) -> Array[SimUnit]:
	var found: Array[SimUnit] = []
	for u in units:
		if u.team == team and u.is_alive():
			found.append(u)
	return found


func _other_team(team: SimUnit.Team) -> SimUnit.Team:
	return SimUnit.Team.ENEMIES if team == SimUnit.Team.AGENTS else SimUnit.Team.AGENTS


func _check_outcome() -> void:
	if outcome != Outcome.ONGOING:
		return
	if _alive(SimUnit.Team.ENEMIES).is_empty():
		outcome = Outcome.VICTORY
		_emit("victory", {})
	elif _alive(SimUnit.Team.AGENTS).is_empty():
		outcome = Outcome.WIPE
		_emit("wipe", {})


func _emit(type: String, data: Dictionary) -> void:
	data["type"] = type
	data["tick"] = tick
	events.append(data)
