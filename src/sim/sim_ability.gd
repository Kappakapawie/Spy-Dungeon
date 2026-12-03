class_name SimAbility
extends RefCounted
## One skill a unit can use: what it does, to whom, and what it costs.

enum Effect { DAMAGE, HEAL, TAUNT }
enum Target { ENEMY, ALLY, SELF }

const _EFFECTS := {"damage": Effect.DAMAGE, "heal": Effect.HEAL, "taunt": Effect.TAUNT}
const _TARGETS := {"enemy": Target.ENEMY, "ally": Target.ALLY, "self": Target.SELF}

var id: String = ""
var display_name: String = ""
var effect: Effect = Effect.DAMAGE
var target: Target = Target.ENEMY
var amount: float = 0.0
var cost: float = 0.0
## Seconds; stored on the unit as ticks while running.
var cooldown: float = 0.0
var cast_time: float = 0.0
## Maximum distance to the target in metres.
var reach: float = 5.0
var on_global_cooldown: bool = true
var threat_multiplier: float = 1.0
var physical: bool = true


static func from_dict(d: Dictionary) -> SimAbility:
	var a := SimAbility.new()
	a.id = str(d.get("id", ""))
	a.display_name = str(d.get("name", a.id))
	a.effect = _EFFECTS[str(d.get("effect", "damage"))]
	var default_target := "enemy" if a.effect != Effect.HEAL else "ally"
	a.target = _TARGETS[str(d.get("target", default_target))]
	a.amount = float(d.get("amount", 0.0))
	a.cost = float(d.get("cost", 0.0))
	a.cooldown = float(d.get("cooldown", 0.0))
	a.cast_time = float(d.get("cast", 0.0))
	a.reach = float(d.get("reach", 5.0))
	a.on_global_cooldown = bool(d.get("gcd", true))
	a.threat_multiplier = float(d.get("threat", 1.0))
	a.physical = bool(d.get("physical", true))
	return a
