class_name Rest
extends RefCounted
## The short pause between fights in a mission. Agents only partly recover,
## so damage and spent mana carry from fight to fight and a mission wears the
## team down (decision 0027). If anyone on the team can revive while resting,
## downed agents get back up, weakened.

## Share of maximum health recovered while resting.
const HEALTH_RECOVERY := 0.4
## Share of maximum mana recovered while resting.
const MANA_RECOVERY := 0.5
## Revived agents come back at this share of maximum health.
const REVIVE_HEALTH := 0.3


## Returns the ids of agents revived. Downed agents with no reviver stay down.
static func apply(units: Array[SimUnit]) -> Array[String]:
	var revived: Array[String] = []
	var can_revive := false
	for u in units:
		if u.team == SimUnit.Team.AGENTS and u.is_alive() and u.rest_revive:
			can_revive = true
	for u in units:
		# Pets don't carry over between fights; they are called again.
		if u.team != SimUnit.Team.AGENTS or u.is_pet:
			continue
		if u.downed:
			if not can_revive:
				continue
			u.downed = false
			u.health = u.max_health * REVIVE_HEALTH
			revived.append(u.id)
		else:
			u.health = minf(u.health + u.max_health * HEALTH_RECOVERY, u.max_health)
		u.effects.clear()
		u.casting = null
		u.cast_target = null
		u.setups = 0
		u.setup_target = null
		match u.resource_kind:
			SimUnit.ResourceKind.ADRENALINE:
				u.resource = 0.0
			SimUnit.ResourceKind.MANA:
				u.resource = minf(u.resource + u.max_resource * MANA_RECOVERY, u.max_resource)
			_:
				u.resource = u.max_resource
	return revived
