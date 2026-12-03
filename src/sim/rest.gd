class_name Rest
extends RefCounted
## The pause between fights in a mission. Agents recover fully, and if anyone
## on the team can revive while resting, downed agents get back up.


## Returns the ids of agents revived. Downed agents with no reviver stay down.
static func apply(units: Array[SimUnit]) -> Array[String]:
	var revived: Array[String] = []
	var can_revive := false
	for u in units:
		if u.team == SimUnit.Team.AGENTS and u.is_alive() and u.rest_revive:
			can_revive = true
	for u in units:
		if u.team != SimUnit.Team.AGENTS:
			continue
		if u.downed:
			if not can_revive:
				continue
			u.downed = false
			revived.append(u.id)
		u.health = u.max_health
		u.effects.clear()
		u.casting = null
		u.cast_target = null
		u.setups = 0
		u.setup_target = null
		match u.resource_kind:
			SimUnit.ResourceKind.ADRENALINE:
				u.resource = 0.0
			_:
				u.resource = u.max_resource
	return revived
