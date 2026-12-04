class_name Twists
extends RefCounted
## Operation twists (spec 002, ticket 05): each operation adds one visible
## rule change on top of higher Heat, shown on the briefing and the map
## before the team goes in, and twists stack (operation 3 has three). Like
## Hades' Pact of Punishment conditions, but drawn for you, so each run asks
## for a different plan. See ticket 002/05's comments for the numbers.

const POOL := {
	"lockdown": {"name": "Lockdown", "description": "No rest between fights: wounds and spent mana stay until a Safehouse."},
	"healer_hunters": {"name": "Healer hunters", "description": "Elite teams go straight for your healer: the tank has to taunt them off."},
	"silencers": {"name": "Silencers", "description": "Every guard carries a silencer that shoots down casts, heals included."},
	"ambush": {"name": "Ambush", "description": "Enemies open on your damage dealers and healer, not on the tank."},
	"dossier": {"name": "They have your dossier", "description": "Bosses take 35% less damage from your agent: your team has to carry the fight.",
		"roles": ["dps"]},
}
## The dossier twist: damage from your agent to bosses is multiplied by this.
const DOSSIER_DAMAGE := SimUnit.DOSSIER_DAMAGE


## The twists of operations 1 to `operation`, in the order they arrive.
static func for_run(run_seed: int, operation: int, role: String) -> Array:
	var pool: Array = []
	for id in POOL:
		var roles: Array = POOL[id].get("roles", [])
		if roles.is_empty() or roles.has(role):
			pool.append(id)
	pool.sort()
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(hash([run_seed, "twists"]))
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap = pool[i]
		pool[i] = pool[j]
		pool[j] = swap
	return pool.slice(0, clampi(operation, 0, pool.size()))


static func label(ids: Array) -> String:
	var parts: PackedStringArray = []
	for id in ids:
		parts.append("%s (%s)" % [POOL[id]["name"], POOL[id]["description"]])
	return "  ·  ".join(parts)


## The silencer every guard carries under the Silencers twist.
static func silencer_ability() -> Dictionary:
	return {"id": "silencer_shot", "name": "Silencer Shot", "effect": "interrupt", "cooldown": 12.0,
		"reach": 30.0, "lockout": 3.0, "gcd": false}
