class_name SimAbility
extends RefCounted
## One skill a unit can use: what it does, to whom, and what it costs.

enum Effect { DAMAGE, HEAL, TAUNT, INTERRUPT, DISPEL, REVIVE, THREAT_DROP, SUMMON, TAP, NONE, RESTORE, FOCUS }
enum Target { ENEMY, ALLY, SELF, TANK }
## Which enemy an ENEMY ability picks by default: the team's focus target, or
## one the team is not focusing (for crowd control), or (for enemies) the
## opposing damage dealer with the most threat. FOCUS tactics pick the enemy
## healer, or whoever attacks the team's healer.
enum Pick { PRIMARY, SECONDARY, STRONGEST, HEALER, HEALER_ATTACKER }

const _EFFECTS := {
	"damage": Effect.DAMAGE, "heal": Effect.HEAL, "taunt": Effect.TAUNT,
	"interrupt": Effect.INTERRUPT, "dispel": Effect.DISPEL, "revive": Effect.REVIVE,
	"threat_drop": Effect.THREAT_DROP, "summon": Effect.SUMMON, "tap": Effect.TAP, "none": Effect.NONE,
	"restore": Effect.RESTORE, "focus": Effect.FOCUS,
}
const _TARGETS := {"enemy": Target.ENEMY, "ally": Target.ALLY, "self": Target.SELF, "tank": Target.TANK}
const _PICKS := {"primary": Pick.PRIMARY, "secondary": Pick.SECONDARY, "strongest": Pick.STRONGEST,
	"healer": Pick.HEALER, "healer_attacker": Pick.HEALER_ATTACKER}

var id: String = ""
var display_name: String = ""
var description: String = ""
var effect: Effect = Effect.DAMAGE
var target: Target = Target.ENEMY
var pick: Pick = Pick.PRIMARY
## Damage or healing; for THREAT_DROP the fraction of threat removed.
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
## A signature skill (spec 003): the class's big moment, for readers of the fight.
var signature: bool = false
## Area: also hits every other enemy (or heals every ally) within this many
## metres of the target. 0 means single target.
var radius: float = 0.0
## Optional timed effect (see SimEffect.from_dict) put on the target or on self.
var apply: Dictionary = {}
var apply_to_self: bool = false
## Setups (combo points) gained on the target, and finishers that spend them.
var combo_gain: int = 0
var finisher: bool = false
var per_point: float = 0.0
## Interrupts: seconds the interrupted ability stays locked.
var lockout: float = 4.0
## Revives: whether it works during a fight.
var in_combat: bool = false
## Ground zone left at the target's feet: {name, radius, dps, duration}.
var zone: Dictionary = {}
## Summons: unit dictionaries to bring into the fight.
var summons: Array = []
## Consumables (ticket 002/04): used only through rules, spent when used.
var consumable: bool = false
## Uses left; -1 means unlimited.
var charges: int = -1
## Heals (or RESTORE resource) by this share of the target's maximum instead
## of a flat amount plus power. 0 means a flat amount.
var of_max: float = 0.0
## Setups (spec 003): the opening this skill leaves on the enemies it hits,
## and for how long (0 = the opening's own duration).
var opens: String = ""
var opens_for: float = 0.0
## Exploits: the opening this skill cashes in, and what it gains on it:
## {damage (a multiplier), apply (an extra effect), refund (cost back),
## keep (leave the opening up)}.
## Timed skills (spec 003): fire on their own every this many seconds, off
## the global cooldown and outside the rules (0 = an ordinary skill).
var every: float = 0.0
var exploits: String = ""
var exploit: Dictionary = {}


static func from_dict(d: Dictionary) -> SimAbility:
	var a := SimAbility.new()
	a.id = str(d.get("id", ""))
	a.display_name = str(d.get("name", a.id))
	a.description = str(d.get("description", ""))
	a.signature = bool(d.get("signature", false))
	a.effect = _EFFECTS[str(d.get("effect", "damage"))]
	a.target = _TARGETS[str(d.get("target", _default_target(a.effect)))]
	a.pick = _PICKS[str(d.get("pick", "primary"))]
	a.amount = float(d.get("amount", 0.0))
	a.cost = float(d.get("cost", 0.0))
	a.cooldown = float(d.get("cooldown", 0.0))
	a.cast_time = float(d.get("cast", 0.0))
	a.reach = float(d.get("reach", 5.0))
	a.on_global_cooldown = bool(d.get("gcd", true))
	a.threat_multiplier = float(d.get("threat", 1.0))
	a.physical = bool(d.get("physical", true))
	a.radius = float(d.get("radius", 0.0))
	a.apply = d.get("apply", {})
	a.apply_to_self = bool(d.get("apply_to_self", a.target == Target.SELF))
	a.combo_gain = int(d.get("combo_gain", 0))
	a.finisher = bool(d.get("finisher", false))
	a.per_point = float(d.get("per_point", 0.0))
	a.lockout = float(d.get("lockout", 4.0))
	a.in_combat = bool(d.get("in_combat", false))
	a.zone = d.get("zone", {})
	a.summons = d.get("summons", [])
	a.consumable = bool(d.get("consumable", false))
	a.charges = int(d.get("charges", -1))
	a.of_max = float(d.get("of_max", 0.0))
	a.opens = str(d.get("opens", ""))
	a.opens_for = float(d.get("opens_for", 0.0))
	a.exploits = str(d.get("exploits", ""))
	a.every = float(d.get("every", 0.0))
	a.exploit = d.get("exploit", {})
	return a


static func _default_target(effect_kind: Effect) -> String:
	match effect_kind:
		Effect.HEAL, Effect.DISPEL, Effect.REVIVE:
			return "ally"
		Effect.THREAT_DROP, Effect.SUMMON, Effect.TAP, Effect.RESTORE:
			return "self"
	return "enemy"
