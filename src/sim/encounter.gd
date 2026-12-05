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
## The lair's walls: nobody leaves this floor. Fights drift (agents take their
## spots on one side of their target and enemies follow), so without walls the
## crowd walked out of the room in about one fight in ten. The view builds its
## room just outside it.
const ARENA := Rect2(-65.0, -33.0, 102.0, 66.0)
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
const MAX_SETUPS := 5
const REVIVE_HEALTH := 0.3
## Enemies only heal allies below this health fraction.
const ENEMY_HEAL_BELOW := 0.8
## "At the start of a fight" holds for this long; "an opening just landed" and
## "I just exploited an opening" for this long after it happened (longer than
## the global cooldown, so a skill waiting on it still gets its turn).
const FIGHT_START_TICKS := 50
const COMBO_WINDOW_TICKS := 20
## Last stand (a gear trick) triggers below this health fraction.
const LAST_STAND_BELOW := 0.3

var units: Array[SimUnit] = []
var tick: int = 0
var outcome: Outcome = Outcome.ONGOING
var events: Array[Dictionary] = []
## Burning ground and other hazards: {name, position, radius, dps, ticks_left,
## harms (team), source}.
var zones: Array[Dictionary] = []
var _summon_count := 0
## Combo sense (spec 003): exploits without a rule wait for an opening a
## teammate can leave. Off only to measure what it adds.
static var combo_sense := true
## Cache for _team_can_open: "team:opening" -> bool (abilities don't change).
var _can_open := {}
## The opening an exploit is cashing in right now (Asleep doesn't wake to it).
var _exploiting := ""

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


func tank_of(team: SimUnit.Team) -> SimUnit:
	for u in _alive(team):
		if u.is_tank:
			return u
	return null


# --- Running -----------------------------------------------------------------

func step() -> void:
	if outcome != Outcome.ONGOING:
		return
	# Iterate over a snapshot: summons can join the fight mid-tick.
	var acting := units.duplicate()
	for u in acting:
		if u.is_alive():
			_update_timers(u)
	_update_zones()
	_check_enrage()
	_check_outcome()
	for u in acting:
		if not u.is_alive() or outcome != Outcome.ONGOING:
			continue
		if not u.is_disabled():
			if not u.is_charmed():
				_fire_timed(u)
				if not u.is_alive() or outcome != Outcome.ONGOING:
					continue
			if u.team == SimUnit.Team.AGENTS and _escape_zone(u):
				pass
			elif u.is_charmed():
				_act_charmed(u)
			elif u.team == SimUnit.Team.AGENTS:
				_act_agent(u)
			else:
				_act_enemy(u)
		_check_outcome()
	for u in units:
		u.position = inside_arena(u.position)
	tick += 1


## A point kept inside the walls.
static func inside_arena(p: Vector2) -> Vector2:
	return Vector2(clampf(p.x, ARENA.position.x, ARENA.end.x - 0.01), clampf(p.y, ARENA.position.y, ARENA.end.y - 0.01))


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


# --- Zones, phases, enrage ----------------------------------------------------

func _update_zones() -> void:
	for z in zones.duplicate():
		z["ticks_left"] = int(z["ticks_left"]) - 1
		if int(z["ticks_left"]) % TICKS_PER_SECOND == 0:
			for u in _alive(z["harms"]):
				if u.position.distance_to(z["position"]) <= float(z["radius"]):
					_deal_damage(unit(str(z["source"])), u, float(z["dps"]), false, str(z["id"]), 1.0, true)
		if int(z["ticks_left"]) <= 0:
			zones.erase(z)


## Agents standing in a hazard step out before doing anything else.
func _escape_zone(u: SimUnit) -> bool:
	for z in zones:
		if z["harms"] != u.team:
			continue
		var center: Vector2 = z["position"]
		var radius := float(z["radius"])
		var offset := u.position - center
		if offset.length() > radius:
			continue
		u.casting = null
		u.cast_target = null
		var away := offset.normalized() if offset.length() > 0.01 else Vector2.LEFT
		u.position += away * minf(u.move_speed * TICK, radius + 0.5 - offset.length())
		return true
	return false


func _in_zone(point: Vector2, team: SimUnit.Team) -> Dictionary:
	for z in zones:
		if z["harms"] == team and point.distance_to(z["position"]) <= float(z["radius"]):
			return z
	return {}


func _check_phase(u: SimUnit) -> void:
	while u.phase_index < u.phases.size() and u.health_fraction() < float(u.phases[u.phase_index]["below"]):
		var phase: Dictionary = u.phases[u.phase_index]
		u.phase_index += 1
		u.display_name = str(phase.get("name", u.display_name))
		u.abilities.clear()
		for a in phase.get("abilities", []):
			u.abilities.append(SimAbility.from_dict(a))
		u.casting = null
		u.cast_target = null
		u.cooldown_ticks.clear()
		_emit("phase_change", {"target": u.id, "name": u.display_name})


func _check_enrage() -> void:
	for u in _alive(SimUnit.Team.ENEMIES):
		if u.enrage_after > 0.0 and tick == roundi(u.enrage_after * TICKS_PER_SECOND):
			_apply_effect(u, SimEffect.from_dict({"id": "enraged", "name": "Enraged", "kind": "damage_done",
				"amount": 3.0, "duration": 9999.0}, u.id))
			_emit("enraged", {"target": u.id})


func _summon(u: SimUnit, ab: SimAbility) -> void:
	var at := units.find(u)
	for i in ab.summons.size():
		var d: Dictionary = (ab.summons[i] as Dictionary).duplicate(true)
		_summon_count += 1
		d["id"] = "%s_%d" % [str(d.get("id", "summon")), _summon_count]
		d["team"] = "enemies" if u.team == SimUnit.Team.ENEMIES else "agents"
		var angle := TAU * float(i) / float(maxi(ab.summons.size(), 1))
		d["x"] = u.position.x + cos(angle) * 3.0
		d["y"] = u.position.y + sin(angle) * 3.0
		var summoned := SimUnit.from_dict(d)
		summoned.current_target = u.current_target
		# Summons go in front of their summoner so the team deals with them first.
		units.insert(at, summoned)
		at += 1
		_threat[summoned.id] = {}
		_emit("summoned", {"source": u.id, "target": summoned.id, "name": summoned.display_name})


# --- Timers, resources and effects -------------------------------------------

func _update_timers(u: SimUnit) -> void:
	u.gcd_ticks = maxi(u.gcd_ticks - 1, 0)
	u.swing_ticks = maxi(u.swing_ticks - 1, 0)
	for ability_id in u.cooldown_ticks:
		u.cooldown_ticks[ability_id] = maxi(int(u.cooldown_ticks[ability_id]) - 1, 0)
	u.taunt_ticks = maxi(u.taunt_ticks - 1, 0)
	match u.resource_kind:
		SimUnit.ResourceKind.FOCUS:
			u.resource = minf(u.resource + FOCUS_PER_TICK, u.max_resource)
		SimUnit.ResourceKind.MANA:
			if tick - u.last_mana_spend_tick >= MANA_REGEN_DELAY_TICKS:
				u.resource = minf(u.resource + u.mana_regen * TICK, u.max_resource)
	_tick_effects(u)


func _tick_effects(u: SimUnit) -> void:
	var ended: Array[SimEffect] = []
	for e in u.effects.duplicate():
		if not u.is_alive():
			break
		e.ticks_left -= 1
		if e.ticks_left >= 0 and e.ticks_left % TICKS_PER_SECOND == 0:
			if e.kind == SimEffect.Kind.DOT:
				_deal_damage(unit(e.source_id), u, e.amount, false, e.id, 1.0, true)
			elif e.kind == SimEffect.Kind.HOT:
				_heal(unit(e.source_id), u, e.amount, e.id, true)
		if e.ticks_left <= 0:
			ended.append(e)
	for e in ended:
		_remove_effect(u, e)


func _apply_effect(target: SimUnit, effect: SimEffect) -> void:
	# An agent's effects are their own (spec 003): a teammate's copy of the
	# same effect stays, and only the caster's own copy is refreshed.
	var source := unit(effect.source_id)
	# Openings are the exception: one of each per enemy, whoever left it.
	var per_caster := source != null and source.team == SimUnit.Team.AGENTS and effect.kind != SimEffect.Kind.OPENING
	for existing in target.effects.duplicate():
		if existing.id == effect.id and (not per_caster or existing.source_id == effect.source_id):
			if effect.max_stacks > 1:
				effect.stacks = mini(existing.stacks + 1, effect.max_stacks)
			target.effects.erase(existing)
	target.effects.append(effect)
	if effect.kind == SimEffect.Kind.OPENING:
		target.opening_tick = tick
	if effect.disables() and target.casting != null:
		target.casting = null
		target.cast_target = null
	_emit("effect_applied", {"source": effect.source_id, "target": target.id, "effect": effect.id,
		"name": effect.display_name, "harmful": effect.harmful, "stacks": effect.stacks,
		"absorb": effect.kind == SimEffect.Kind.ABSORB, "disables": effect.disables(),
		"health": target.health / maxf(target.max_health, 1.0)})


func _remove_effect(u: SimUnit, effect: SimEffect) -> void:
	if u.effects.has(effect):
		u.effects.erase(effect)
		_emit("effect_ended", {"target": u.id, "effect": effect.id, "name": effect.display_name})


# --- Timed skills ------------------------------------------------------------

## Fires each timed skill whose time has come (spec 003): on its own, off the
## global cooldown, even mid-cast. A skill with nobody in reach (or nothing
## to do) waits and fires as soon as it can.
func _fire_timed(u: SimUnit) -> void:
	for ab in u.abilities:
		if ab.every <= 0.0:
			continue
		if not u.timed_ticks.has(ab.id):
			u.timed_ticks[ab.id] = 0 if u.opening_move else roundi(ab.every * TICKS_PER_SECOND)
		u.timed_ticks[ab.id] = int(u.timed_ticks[ab.id]) - 1
		if int(u.timed_ticks[ab.id]) > 0:
			continue
		var target := _default_target(u, ab)
		if target == null or not target.is_alive():
			continue
		if ab.target != SimAbility.Target.SELF and u.distance_to(target) > ab.reach:
			continue
		if u.team == SimUnit.Team.AGENTS and not _would_do_something(u, ab, target):
			continue
		u.timed_ticks[ab.id] = roundi(ab.every * TICKS_PER_SECOND)
		_emit("ability_used", {"source": u.id, "ability": ab.id, "target": target.id, "timed": true})
		_resolve(u, ab, target)
		if outcome != Outcome.ONGOING:
			return


# --- Agents ------------------------------------------------------------------

func _act_agent(u: SimUnit) -> void:
	if u.casting != null:
		_progress_cast(u)
		return
	_try_swing(u, _primary_enemy(u))
	var tried_unruled := false
	for i in u.rules.size():
		var rule := u.rules[i]
		var ab := u.ability(rule.ability_id)
		if ab == null:
			continue
		# Skills without a rule that wait on a cooldown go before an "always"
		# filler (a skill with no cooldown), or they would never be used (spec 003).
		if rule.condition == SimRule.Condition.ALWAYS and ab.cooldown <= 0.0 and not tried_unruled and not u.rules_only:
			tried_unruled = true
			if _try_unruled(u, true):
				return
		var target := _rule_target(u, rule, ab)
		if target != null and _can_use(u, ab, target):
			rule.fired = true
			rule.fired_tick = tick
			_emit("rule_fired", {"source": u.id, "rule": i, "label": rule.label, "ability": ab.id, "target": target.id})
			_start(u, ab, target)
			return
	if not u.rules_only:
		# Skills named in a rule are used only when their rule says so; the
		# rest are used whenever they are ready, those with a cooldown first.
		if _try_unruled(u, true) or _try_unruled(u, false):
			return
	_move_agent(u)


## Uses the first ready skill that has no rule; `with_cooldown` limits it to
## skills that have a cooldown. True if one started.
func _try_unruled(u: SimUnit, with_cooldown: bool) -> bool:
	for ab in u.abilities:
		if _ruled(u, ab.id) or ab.consumable or ab.effect == SimAbility.Effect.FOCUS or ab.every > 0.0:
			continue
		if (ab.cooldown > 0.0) != with_cooldown:
			continue
		# Cheap checks first: this runs every tick for every agent.
		if int(u.cooldown_ticks.get(ab.id, 0)) > 0 or (ab.on_global_cooldown and u.gcd_ticks > 0) 				or (ab.cost > 0.0 and u.resource < ab.cost) or ab.charges == 0:
			continue
		# Trading health for mana only makes sense when mana is low and health isn't.
		if ab.effect == SimAbility.Effect.TAP and (u.resource > u.max_resource * 0.3 or u.health_fraction() < 0.5):
			continue
		var target := _default_target(u, ab)
		if ab.exploits != "" and combo_sense and (target == null or not target.has_opening(ab.exploits)) \
				and _team_can_open(u, ab.exploits):
			# Combo sense: a teammate can leave this opening, so wait for it.
			continue
		if target != null and _can_use(u, ab, target):
			_start(u, ab, target)
			return true
	return false


## Whether anyone on u's side can leave that opening.
func _team_can_open(u: SimUnit, opening_id: String) -> bool:
	var key := "%d:%s" % [u.team, opening_id]
	if not _can_open.has(key):
		var found := false
		for a in units:
			if a.team == u.team:
				for ab in a.abilities:
					found = found or ab.opens == opening_id
		_can_open[key] = found
	return bool(_can_open[key])


func _ruled(u: SimUnit, ability_id: String) -> bool:
	for rule in u.rules:
		if rule.ability_id == ability_id:
			return true
	return false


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
				return ally if ab.target != SimAbility.Target.ENEMY else _default_target(u, ab)
		SimRule.Condition.TANK_HEALTH_BELOW:
			var tank := tank_of(u.team)
			if tank != null and tank.health_fraction() < rule.threshold:
				return tank if ab.target != SimAbility.Target.ENEMY else _default_target(u, ab)
		SimRule.Condition.TARGET_HEALTH_BELOW:
			var focus := _primary_enemy(u)
			if focus != null and focus.health_fraction() < rule.threshold:
				return focus
		SimRule.Condition.ENEMY_TARGET_NOT_ME:
			for e in _alive(_other_team(u.team)):
				if e.current_target != null and e.current_target != u and not e.is_disabled():
					return e
		SimRule.Condition.ENEMY_CASTING:
			for e in _alive(_other_team(u.team)):
				if e.casting != null and u.distance_to(e) <= ab.reach:
					return e
		SimRule.Condition.ALLY_HAS_DISPELLABLE:
			for a in _alive(u.team):
				if a.dispellable_harm() != null:
					return a
		SimRule.Condition.ALLY_DOWNED:
			for a in units:
				if a.team == u.team and a.downed:
					return a
		SimRule.Condition.SETUPS_AT_LEAST:
			if u.setups >= int(rule.threshold) and u.setup_target != null and u.setup_target.is_alive():
				return u.setup_target if ab.target == SimAbility.Target.ENEMY else _default_target(u, ab)
		SimRule.Condition.RESOURCE_AT_LEAST:
			if u.resource >= rule.threshold:
				return _default_target(u, ab)
		SimRule.Condition.ENEMIES_AT_LEAST:
			if _alive(_other_team(u.team)).size() >= int(rule.threshold):
				return _default_target(u, ab)
		SimRule.Condition.ENEMY_BUFFED:
			for e in _alive(_other_team(u.team)):
				if e.beneficial_effect() != null and u.distance_to(e) <= ab.reach:
					return e
		SimRule.Condition.RESOURCE_BELOW:
			if u.max_resource > 0.0 and u.resource / u.max_resource < rule.threshold:
				return _default_target(u, ab)
		SimRule.Condition.BOSS_HEALTH_BELOW:
			for e in _alive(_other_team(u.team)):
				if e.is_boss and e.health_fraction() < rule.threshold:
					return e if ab.target == SimAbility.Target.ENEMY and ab.effect != SimAbility.Effect.FOCUS else _default_target(u, ab)
		SimRule.Condition.TARGET_HAS_OPENING:
			if ab.target == SimAbility.Target.ENEMY:
				var wanted := rule.effect_id if rule.effect_id != "" else ab.exploits
				return _enemy_with_opening(u, wanted, ab.reach)
		SimRule.Condition.FIGHT_START:
			if not rule.fired and tick < FIGHT_START_TICKS:
				return _default_target(u, ab)
		SimRule.Condition.OPENING_LANDED:
			var fresh: SimUnit = null
			for e in _alive(_other_team(u.team)):
				if tick - e.opening_tick <= COMBO_WINDOW_TICKS and e.opening_tick > rule.fired_tick and e.opening() != null 						and (fresh == null or e.opening_tick > fresh.opening_tick):
					fresh = e
			if fresh != null:
				return fresh if ab.target == SimAbility.Target.ENEMY and ab.effect != SimAbility.Effect.FOCUS else _default_target(u, ab)
		SimRule.Condition.JUST_EXPLOITED:
			if tick - u.exploit_tick <= COMBO_WINDOW_TICKS and u.exploit_tick > rule.fired_tick:
				var victim := u.exploit_target
				if ab.target == SimAbility.Target.ENEMY and ab.effect != SimAbility.Effect.FOCUS and victim != null and victim.is_alive():
					return victim
				return _default_target(u, ab)
		SimRule.Condition.ENEMY_TARGETS_ME:
			for e in _alive(_other_team(u.team)):
				if e.current_target == u and not e.is_disabled():
					return e if ab.target == SimAbility.Target.ENEMY and ab.effect != SimAbility.Effect.FOCUS else _default_target(u, ab)
		SimRule.Condition.ALLY_TARGETED_BY_CASTER:
			for e in _alive(_other_team(u.team)):
				if e.casting != null and e.cast_target != null and e.cast_target.team == u.team and e.cast_target != u:
					if ab.target == SimAbility.Target.ENEMY and ab.effect != SimAbility.Effect.FOCUS:
						return e
					return e.cast_target if ab.target == SimAbility.Target.ALLY else _default_target(u, ab)
		SimRule.Condition.MISSING_EFFECT:
			var candidate := _default_target(u, ab)
			if ab.target == SimAbility.Target.ALLY:
				candidate = tank_of(u.team) if tank_of(u.team) != null else _lowest_ally(u)
			var has_it := candidate.has_effect_from(rule.effect_id, u.id) if candidate != null and u.team == SimUnit.Team.AGENTS 				else candidate != null and candidate.has_effect(rule.effect_id)
			if candidate != null and not has_it:
				return candidate
	return null


func _default_target(u: SimUnit, ab: SimAbility) -> SimUnit:
	if ab.effect == SimAbility.Effect.FOCUS:
		return _focus_pick(u, ab)
	match ab.target:
		SimAbility.Target.SELF:
			return u
		SimAbility.Target.TANK:
			return tank_of(u.team)
		SimAbility.Target.ALLY:
			match ab.effect:
				SimAbility.Effect.DISPEL:
					for a in _alive(u.team):
						if a.dispellable_harm() != null:
							return a
					return null
				SimAbility.Effect.REVIVE:
					for a in units:
						if a.team == u.team and a.downed:
							return a
					return null
			if ab.effect == SimAbility.Effect.NONE and not ab.apply.is_empty() and not SimEffect.from_dict(ab.apply, u.id).harmful \
					and SimEffect.from_dict(ab.apply, u.id).kind != SimEffect.Kind.ABSORB and SimEffect.from_dict(ab.apply, u.id).kind != SimEffect.Kind.HOT:
				# Buffs go to the tank, or the agent itself when there is none.
				var tank := tank_of(u.team)
				return tank if tank != null else u
			var ally := _lowest_ally(u)
			var limit := ENEMY_HEAL_BELOW if u.team == SimUnit.Team.ENEMIES else 1.0
			if ally != null and ally.health_fraction() < limit:
				return ally
			return null
		_:
			if u.team == SimUnit.Team.ENEMIES:
				if ab.effect == SimAbility.Effect.INTERRUPT:
					# Enemy interrupts shoot down whatever cast is in reach.
					for a in _alive(_other_team(u.team)):
						if a.casting != null and u.distance_to(a) <= ab.reach:
							return a
					return null
				if ab.pick == SimAbility.Pick.STRONGEST:
					return _strongest_damage_dealer(u)
				return u.current_target
			if ab.exploits != "":
				var opened := _enemy_with_opening(u, ab.exploits, ab.reach)
				if opened != null:
					return opened
			if ab.pick == SimAbility.Pick.SECONDARY:
				return _secondary_enemy(u)
			return _primary_enemy(u)


## An enemy in reach with that opening ("" = any), the team's focus first.
func _enemy_with_opening(u: SimUnit, opening_id: String, reach: float) -> SimUnit:
	var focus := _primary_enemy(u)
	if focus != null and focus.has_opening(opening_id) and u.distance_to(focus) <= reach:
		return focus
	for e in _alive(_other_team(u.team)):
		if e.has_opening(opening_id) and u.distance_to(e) <= reach:
			return e
	return null


## The enemy a focus tactic points at: their healer, or whoever attacks ours.
func _focus_pick(u: SimUnit, ab: SimAbility) -> SimUnit:
	for e in _alive(_other_team(u.team)):
		match ab.pick:
			SimAbility.Pick.HEALER:
				if e.can_heal():
					return e
			SimAbility.Pick.HEALER_ATTACKER:
				if e.current_target != null and e.current_target.team == u.team and e.current_target.role == "healer":
					return e
	return null


## The opposing non-tank with the most threat on this enemy (who hurts it most).
func _strongest_damage_dealer(e: SimUnit) -> SimUnit:
	var best: SimUnit = null
	var best_threat := -1.0
	for a in _alive(_other_team(e.team)):
		if a.is_tank or a.is_charmed():
			continue
		var t := threat_of(e.id, a.id)
		if t > best_threat:
			best = a
			best_threat = t
	return best


## The enemy the team focuses: the first one not taken out by crowd control.
func _primary_enemy(u: SimUnit) -> SimUnit:
	if u.focus != null and u.focus.is_alive() and not _is_incapacitated(u.focus):
		return u.focus
	var foes := _alive(_other_team(u.team))
	for e in foes:
		if not _is_incapacitated(e):
			return e
	return foes[0] if not foes.is_empty() else null


## An enemy the team is not focusing and that is not already controlled.
func _secondary_enemy(u: SimUnit) -> SimUnit:
	var primary := _primary_enemy(u)
	for e in _alive(_other_team(u.team)):
		if e != primary and not e.is_disabled():
			return e
	return null


func _is_incapacitated(u: SimUnit) -> bool:
	for e in u.effects:
		if e.kind == SimEffect.Kind.INCAPACITATE or (e.kind == SimEffect.Kind.OPENING and e.id == "asleep"):
			return true
	return false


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
	if u.weapon_speed > 0.0:
		reach = minf(reach, MELEE_RANGE)
	if reach == INF:
		return
	var target := _primary_enemy(u)
	if target == null:
		return
	# Each agent heads for its own spot around the target so the team spreads out.
	var slot := _alive(SimUnit.Team.AGENTS).find(u)
	var angle := PI + (slot - 2) * SLOT_SPREAD
	var spot := target.position + Vector2.from_angle(angle) * (reach * 0.8)
	var fire := _in_zone(spot, u.team)
	if not fire.is_empty():
		# Pick the edge of the fire on the agent's side instead.
		var center: Vector2 = fire["position"]
		var side := (u.position - center).normalized() if u.position.distance_to(center) > 0.01 else Vector2.LEFT
		spot = center + side * (float(fire["radius"]) + 0.8)
	_move_toward_spot(u, target, spot, reach)


## A charmed unit turns on its own side: it attacks the nearest ally with its
## weapon and its first damage skill until the charm ends.
func _act_charmed(u: SimUnit) -> void:
	u.casting = null
	var victim: SimUnit = null
	for a in _alive(u.team):
		if a != u and (victim == null or u.distance_to(a) < u.distance_to(victim)):
			victim = a
	if victim == null:
		return
	_try_swing(u, victim)
	for ab in u.abilities:
		if ab.effect == SimAbility.Effect.DAMAGE and ab.cast_time == 0.0 and _can_use(u, ab, victim):
			_start(u, ab, victim)
			return
	_move_toward(u, victim, MELEE_RANGE)


# --- Enemies -----------------------------------------------------------------

func _act_enemy(e: SimUnit) -> void:
	if e.casting != null:
		_progress_cast(e)
		return
	_choose_enemy_target(e)
	var target := e.current_target
	if target == null:
		return
	_try_swing(e, target)
	for ab in e.abilities:
		var ability_target := _default_target(e, ab)
		if ability_target != null and _can_use(e, ab, ability_target):
			_start(e, ab, ability_target)
			return
	var reach := INF
	for ab in e.abilities:
		if ab.target == SimAbility.Target.ENEMY:
			reach = minf(reach, ab.reach)
	if e.weapon_speed > 0.0:
		reach = minf(reach, MELEE_RANGE)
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

func _try_swing(u: SimUnit, target: SimUnit) -> void:
	if u.weapon_speed <= 0.0 or target == null or not target.is_alive() or u.swing_ticks > 0:
		return
	if u.distance_to(target) > MELEE_RANGE:
		return
	u.swing_ticks = roundi(u.weapon_speed * TICKS_PER_SECOND)
	var amount := u.weapon_damage + u.power * 0.5
	var crit := false
	if u.crit_chance > 0.0 and _rng.randf() < u.crit_chance:
		crit = true
		amount *= 2.0
	amount *= 1.0 - target.armor / (target.armor + ARMOR_CONSTANT)
	_deal_damage(u, target, amount, crit, "attack", 1.0)


func _can_use(u: SimUnit, ab: SimAbility, target: SimUnit) -> bool:
	if ab.every > 0.0:
		return false
	if ab.effect == SimAbility.Effect.REVIVE:
		if target.is_alive() or (not ab.in_combat):
			return false
	elif not target.is_alive():
		return false
	if int(u.cooldown_ticks.get(ab.id, 0)) > 0:
		return false
	if ab.charges == 0:
		return false
	if ab.effect == SimAbility.Effect.FOCUS and u.focus == target:
		return false
	if ab.on_global_cooldown and u.gcd_ticks > 0:
		return false
	if ab.cost > 0.0 and u.resource < ab.cost:
		return false
	match ab.effect:
		SimAbility.Effect.INTERRUPT:
			if target.casting == null:
				return false
		SimAbility.Effect.DISPEL:
			if target.team == u.team and target.dispellable_harm() == null:
				return false
			if target.team != u.team and target.beneficial_effect() == null:
				return false
	if ab.finisher and (u.setups <= 0 or u.setup_target != target):
		return false
	if not ab.apply.is_empty() and ab.effect == SimAbility.Effect.NONE:
		# Don't waste a skill re-applying an effect that is already up, unless
		# it stacks: stacking effects add a stack and refresh their duration.
		var recipient := u if ab.apply_to_self else target
		var effect_id := str(ab.apply.get("id", ""))
		var up := recipient.has_effect_from(effect_id.replace("{source}", u.id), u.id) if u.team == SimUnit.Team.AGENTS 			else recipient.has_effect(effect_id)
		if int(ab.apply.get("max_stacks", 1)) <= 1 and up:
			return false
	if u.team == SimUnit.Team.AGENTS and not _would_do_something(u, ab, target):
		return false
	if ab.target != SimAbility.Target.SELF and u.distance_to(target) > ab.reach:
		return false
	return true


## Agents never fire a skill that would do nothing (spec 003): a heal on a
## full-health team, a mana restore at full mana, a threat drop with no
## threat, a blast around the caster with nobody in it.
func _would_do_something(u: SimUnit, ab: SimAbility, target: SimUnit) -> bool:
	var extra := not ab.apply.is_empty() or not ab.zone.is_empty() or ab.combo_gain > 0
	match ab.effect:
		SimAbility.Effect.HEAL:
			if extra:
				return true
			for patient in _area(target, ab.radius, target.team):
				if patient.health < patient.max_health:
					return true
			return false
		SimAbility.Effect.RESTORE:
			return target.resource < target.max_resource
		SimAbility.Effect.THREAT_DROP:
			for enemy_id in _threat:
				if float((_threat[enemy_id] as Dictionary).get(u.id, 0.0)) > 0.0:
					return true
			return false
		SimAbility.Effect.TAP:
			return u.resource < u.max_resource and u.health > 1.0
		SimAbility.Effect.NONE:
			# A setup whose opening is already up, with nothing else to do.
			if ab.opens != "" and ab.apply.is_empty() and ab.zone.is_empty() and target.has_opening(ab.opens):
				return false
		SimAbility.Effect.DAMAGE:
			if ab.target == SimAbility.Target.SELF and not extra:
				return not _within(u, ab.radius, _other_team(u.team)).is_empty()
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
	if ab.charges > 0:
		ab.charges -= 1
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
	if target != null and not target.is_alive() and ab.effect != SimAbility.Effect.REVIVE 			and u.team == SimUnit.Team.AGENTS and ab.target != SimAbility.Target.SELF:
		# The target fell mid-cast: an agent turns the cast on the next one in reach.
		var next := _default_target(u, ab)
		target = next if next != null and next.is_alive() and u.distance_to(next) <= ab.reach else null
	if target != null and (target.is_alive() or ab.effect == SimAbility.Effect.REVIVE):
		_resolve(u, ab, target)
	elif u.team == SimUnit.Team.AGENTS:
		# Nobody left to hit: the agent stops the cast and keeps its cost and cooldown.
		u.resource = minf(u.resource + ab.cost, u.max_resource)
		u.cooldown_ticks.erase(ab.id)
		_emit("cast_cancelled", {"source": u.id, "ability": ab.id})


func _resolve(u: SimUnit, ab: SimAbility, target: SimUnit) -> void:
	var first_event := events.size()
	var setups_before := u.setups
	_resolve_effects(u, ab, target)
	# Double tap (a gear trick): the first skill of the fight fires twice.
	if u.echo_first and not u.echo_used and not ab.consumable and ab.effect != SimAbility.Effect.FOCUS:
		u.echo_used = true
		if target.is_alive() and outcome == Outcome.ONGOING:
			_emit("trick", {"source": u.id, "trick": "double_tap", "ability": ab.id})
			_resolve_effects(u, ab, target)
	if u.team == SimUnit.Team.AGENTS and not _did_something(first_event) and u.setups == setups_before:
		_emit("no_effect", {"source": u.id, "ability": ab.id})


## Whether any event since `first_event` changed the fight.
func _did_something(first_event: int) -> bool:
	for i in range(first_event, events.size()):
		var e: Dictionary = events[i]
		match str(e["type"]):
			"heal", "restored", "damage", "absorbed":
				if float(e.get("amount", 0.0)) > 0.0:
					return true
			"ability_used", "rule_fired":
				pass
			_:
				return true
	return false


func _resolve_effects(u: SimUnit, ab: SimAbility, target: SimUnit) -> void:
	# An exploit on its opening (spec 003): a bigger hit, maybe an extra
	# effect or the cost back, and the opening is used up unless kept.
	var opening: SimEffect = target.opening(ab.exploits) if ab.exploits != "" and target.team != u.team else null
	var bonus := float(ab.exploit.get("damage", 1.0)) if opening != null else 1.0
	if opening != null:
		_exploiting = opening.id
	_resolve_main(u, ab, target, bonus)
	_exploiting = ""
	if opening != null:
		if not bool(ab.exploit.get("keep", false)):
			_remove_effect(target, opening)
		if ab.exploit.has("apply") and target.is_alive():
			_apply_effect(target, SimEffect.from_dict(ab.exploit["apply"], u.id))
		if bool(ab.exploit.get("refund", false)):
			u.resource = minf(u.resource + ab.cost, u.max_resource)
		u.exploit_tick = tick
		u.exploit_target = target
		if u.combo_heal > 0.0 and u.is_alive():
			_heal(u, u, u.max_health * u.combo_heal, "combo_heal")
		_emit("combo", {"source": u.id, "setup": opening.source_id, "target": target.id, "opening": opening.id,
			"ability": ab.id, "bonus": bonus})
	if ab.opens != "" and Openings.exists(ab.opens):
		for victim in _area(target, ab.radius, target.team):
			if victim.is_alive() and victim.team != u.team:
				_apply_effect(victim, Openings.effect(ab.opens, ab.opens_for, u.id))


func _resolve_main(u: SimUnit, ab: SimAbility, target: SimUnit, bonus: float) -> void:
	var affected: Array[SimUnit] = [target]
	match ab.effect:
		SimAbility.Effect.DAMAGE:
			var amount := ab.amount + u.power
			if ab.finisher:
				amount += ab.per_point * u.setups
			amount *= bonus
			var crit := false
			if u.crit_chance > 0.0 and _rng.randf() < u.crit_chance:
				crit = true
				amount *= 2.0
			if ab.target == SimAbility.Target.SELF:
				# A self-centred blast hits the other side around the caster.
				affected = _within(u, ab.radius, _other_team(u.team))
			else:
				affected = _area(target, ab.radius, target.team)
			for victim in affected:
				var hit := amount
				if ab.physical:
					hit *= 1.0 - victim.armor / (victim.armor + ARMOR_CONSTANT)
				_deal_damage(u, victim, hit, crit, ab.id, ab.threat_multiplier)
		SimAbility.Effect.HEAL:
			affected = _area(target, ab.radius, target.team)
			for patient in affected:
				var healing := patient.max_health * ab.of_max if ab.of_max > 0.0 else ab.amount + u.power
				_heal(u, patient, healing, ab.id)
		SimAbility.Effect.RESTORE:
			var restored := minf(target.max_resource * ab.of_max, target.max_resource - target.resource)
			target.resource += restored
			_emit("restored", {"source": u.id, "target": target.id, "ability": ab.id, "amount": restored})
		SimAbility.Effect.FOCUS:
			u.focus = target
			_emit("focused", {"source": u.id, "target": target.id, "ability": ab.id})
		SimAbility.Effect.NONE:
			affected = _area(target, ab.radius, target.team)
		SimAbility.Effect.TAUNT:
			_taunt(u, target)
		SimAbility.Effect.INTERRUPT:
			if target.casting != null:
				var stopped := target.casting
				target.casting = null
				target.cast_target = null
				var lock := roundi(ab.lockout * TICKS_PER_SECOND)
				target.cooldown_ticks[stopped.id] = maxi(int(target.cooldown_ticks.get(stopped.id, 0)), lock)
				_emit("interrupted", {"source": u.id, "target": target.id, "ability": stopped.id})
				if u.team == SimUnit.Team.AGENTS and target.team == SimUnit.Team.ENEMIES:
					_add_threat(target, u, ab.threat_multiplier * u.threat_multiplier * 50.0)
		SimAbility.Effect.DISPEL:
			# On an ally: remove a poison, curse or charm. On an enemy: strip a buff.
			for cleaned in _area(target, ab.radius, target.team):
				var removed := cleaned.dispellable_harm() if cleaned.team == u.team else cleaned.beneficial_effect()
				if removed != null:
					cleaned.effects.erase(removed)
					_emit("dispelled", {"source": u.id, "target": cleaned.id, "effect": removed.id, "name": removed.display_name})
		SimAbility.Effect.TAP:
			var cost := minf(ab.amount, u.health - 1.0)
			u.health -= cost
			u.resource = minf(u.resource + cost, u.max_resource)
			_emit("tapped", {"source": u.id, "amount": cost})
		SimAbility.Effect.REVIVE:
			_revive(target, u.id)
		SimAbility.Effect.SUMMON:
			_summon(u, ab)
		SimAbility.Effect.THREAT_DROP:
			for enemy_id in _threat:
				var table: Dictionary = _threat[enemy_id]
				if table.has(u.id):
					table[u.id] = float(table[u.id]) * (1.0 - ab.amount)
			_emit("threat_dropped", {"source": u.id, "amount": ab.amount})
	if not ab.apply.is_empty():
		if ab.apply_to_self:
			_apply_effect(u, SimEffect.from_dict(ab.apply, u.id))
		else:
			for victim in affected:
				if victim.is_alive():
					_apply_effect(victim, SimEffect.from_dict(ab.apply, u.id))
	if not ab.zone.is_empty():
		zones.append({"id": str(ab.zone.get("id", ab.id)), "name": str(ab.zone.get("name", ab.display_name)),
			"position": target.position, "radius": float(ab.zone.get("radius", 4.0)),
			"dps": float(ab.zone.get("dps", 50.0)), "ticks_left": roundi(float(ab.zone.get("duration", 8.0)) * TICKS_PER_SECOND),
			"harms": _other_team(u.team), "source": u.id})
		_emit("zone_created", {"source": u.id, "name": str(ab.zone.get("name", ab.display_name))})
	if ab.combo_gain > 0:
		if u.setup_target != target:
			u.setups = 0
			u.setup_target = target
		u.setups = mini(u.setups + ab.combo_gain, MAX_SETUPS)
	if ab.finisher:
		u.setups = 0


## Every living unit of a team within radius of a point unit (not including it).
func _within(center: SimUnit, radius: float, team: SimUnit.Team) -> Array[SimUnit]:
	var found: Array[SimUnit] = []
	for other in _alive(team):
		if other != center and other.distance_to(center) <= radius:
			found.append(other)
	return found


## The target plus every unit of its team within radius of it.
func _area(center: SimUnit, radius: float, team: SimUnit.Team) -> Array[SimUnit]:
	var hit: Array[SimUnit] = [center]
	if radius <= 0.0:
		return hit
	for other in _alive(team):
		if other != center and other.distance_to(center) <= radius:
			hit.append(other)
	return hit


## periodic: a tick of damage over time or burning ground, flagged on the
## event so the view doesn't draw every tick as a fresh hit.
func _deal_damage(src: SimUnit, dst: SimUnit, amount: float, crit: bool, ability_id: String, threat_multiplier: float, periodic := false) -> void:
	if not dst.is_alive():
		return
	if src != null:
		amount *= src.damage_done_multiplier()
		if dst.dossier_on != "" and src.id == dst.dossier_on:
			amount *= SimUnit.DOSSIER_DAMAGE
	amount *= dst.damage_taken_multiplier()
	var absorbed := 0.0
	for shield in dst.effects.duplicate():
		if shield.kind != SimEffect.Kind.ABSORB or amount <= 0.0:
			continue
		var soak := minf(shield.amount, amount)
		shield.amount -= soak
		amount -= soak
		absorbed += soak
		if shield.amount <= 0.0:
			_remove_effect(dst, shield)
	if absorbed > 0.0:
		_emit("absorbed", {"source": src.id if src != null else "", "target": dst.id, "amount": absorbed})
	for cc in dst.effects.duplicate():
		if cc.kind == SimEffect.Kind.INCAPACITATE:
			_remove_effect(dst, cc)
		elif cc.kind == SimEffect.Kind.OPENING and cc.id == "asleep" and _exploiting != "asleep":
			_remove_effect(dst, cc)
	if amount <= 0.0:
		return
	dst.health -= amount
	var source_id := src.id if src != null else ""
	var hit := {"source": source_id, "target": dst.id, "ability": ability_id, "amount": amount, "crit": crit}
	if periodic:
		hit["periodic"] = true
	_emit("damage", hit)
	if src != null and src.team == SimUnit.Team.AGENTS and dst.team == SimUnit.Team.ENEMIES:
		_add_threat(dst, src, amount * threat_multiplier * src.threat_multiplier)
	if src != null and src.resource_kind == SimUnit.ResourceKind.ADRENALINE:
		src.resource = minf(src.resource + amount * ADRENALINE_FROM_DEALT, src.max_resource)
	if dst.resource_kind == SimUnit.ResourceKind.ADRENALINE:
		dst.resource = minf(dst.resource + amount * ADRENALINE_FROM_TAKEN, dst.max_resource)
	if dst.health > 0.0 and not dst.phases.is_empty():
		_check_phase(dst)
	if src != null and src.first_hit_opens != "" and dst.health > 0.0 and src.team != dst.team 			and not src.first_hit_done.has(dst.id):
		src.first_hit_done[dst.id] = true
		_apply_effect(dst, Openings.effect(src.first_hit_opens, 0.0, src.id))
	if dst.last_stand > 0.0 and not dst.last_stand_used and dst.health > 0.0 			and dst.health < dst.max_health * LAST_STAND_BELOW:
		dst.last_stand_used = true
		_apply_effect(dst, SimEffect.from_dict({"id": "last_stand", "name": "Last Stand", "kind": "absorb",
			"amount": dst.max_health * dst.last_stand, "duration": 10.0}, dst.id))
	if dst.health <= 0.0:
		for e in dst.effects:
			if e.kind == SimEffect.Kind.REVIVE_ON_DOWN:
				dst.effects.erase(e)
				dst.health = dst.max_health * REVIVE_HEALTH
				_emit("revived", {"source": e.source_id, "target": dst.id, "ability": e.id})
				return
		dst.health = 0.0
		dst.downed = true
		dst.casting = null
		dst.effects.clear()
		_emit("downed" if dst.team == SimUnit.Team.AGENTS else "defeated", {"target": dst.id, "source": source_id})


func _heal(src: SimUnit, target: SimUnit, amount: float, ability_id: String, periodic := false) -> void:
	if not target.is_alive():
		return
	var healed := minf(amount * target.healing_taken_multiplier(), target.max_health - target.health)
	var before := target.health
	target.health += healed
	var source_id := src.id if src != null else ""
	var heal := {"source": source_id, "target": target.id, "ability": ability_id, "amount": healed, "before": before}
	if periodic:
		heal["periodic"] = true
	_emit("heal", heal)
	if src != null:
		_add_heal_threat(src, healed)


func _revive(target: SimUnit, source_id: String) -> void:
	target.downed = false
	target.health = target.max_health * REVIVE_HEALTH
	_emit("revived", {"source": source_id, "target": target.id})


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
	elif _alive(SimUnit.Team.AGENTS).filter(func(a): return not a.is_pet).is_empty():
		outcome = Outcome.WIPE
		_emit("wipe", {})


func _emit(type: String, data: Dictionary) -> void:
	data["type"] = type
	data["tick"] = tick
	events.append(data)
