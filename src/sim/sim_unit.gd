class_name SimUnit
extends RefCounted
## A fighter in an encounter: an agent or an enemy. Holds state only; the
## Encounter applies the rules.

enum Team { AGENTS, ENEMIES }
enum ResourceKind { NONE, ADRENALINE, FOCUS, MANA }

const _TEAMS := {"agents": Team.AGENTS, "enemies": Team.ENEMIES}
const _RESOURCES := {
	"none": ResourceKind.NONE,
	"adrenaline": ResourceKind.ADRENALINE,
	"focus": ResourceKind.FOCUS,
	"mana": ResourceKind.MANA,
}

var id: String = ""
var display_name: String = ""
var team: Team = Team.AGENTS
var is_tank: bool = false
## "tank", "healer" or "dps"; used by the view.
var role: String = ""

var max_health: float = 100.0
var health: float = 100.0
var armor: float = 0.0
var power: float = 0.0
var crit_chance: float = 0.0
## Multiplies all threat this unit causes (tanks have more).
var threat_multiplier: float = 1.0

var resource_kind: ResourceKind = ResourceKind.NONE
var resource: float = 0.0
var max_resource: float = 100.0
## Mana per second, only after 5 seconds without spending.
var mana_regen: float = 0.0

var position: Vector2 = Vector2.ZERO
var move_speed: float = 7.0

var abilities: Array[SimAbility] = []
var rules: Array[SimRule] = []

var downed: bool = false

# Running state, in ticks.
var gcd_ticks: int = 0
var cooldown_ticks: Dictionary = {}  # ability id -> ticks left
var casting: SimAbility = null
var cast_target: SimUnit = null
var cast_ticks: int = 0
var last_mana_spend_tick: int = -1000000

# Enemy state.
var current_target: SimUnit = null
var taunt_ticks: int = 0


static func from_dict(d: Dictionary) -> SimUnit:
	var u := SimUnit.new()
	u.id = str(d.get("id", ""))
	u.display_name = str(d.get("name", u.id))
	u.team = _TEAMS[str(d.get("team", "agents"))]
	u.is_tank = bool(d.get("tank", false))
	u.role = str(d.get("role", "tank" if u.is_tank else ""))
	u.max_health = float(d.get("max_health", 100.0))
	u.health = float(d.get("health", u.max_health))
	u.armor = float(d.get("armor", 0.0))
	u.power = float(d.get("power", 0.0))
	u.crit_chance = float(d.get("crit", 0.0))
	u.threat_multiplier = float(d.get("threat_multiplier", 1.0))
	u.resource_kind = _RESOURCES[str(d.get("resource", "none"))]
	u.max_resource = float(d.get("max_resource", 100.0))
	u.resource = float(d.get("resource_value", u.max_resource if u.resource_kind != ResourceKind.ADRENALINE else 0.0))
	u.mana_regen = float(d.get("mana_regen", 0.0))
	u.position = Vector2(float(d.get("x", 0.0)), float(d.get("y", 0.0)))
	u.move_speed = float(d.get("speed", 7.0))
	for a in d.get("abilities", []):
		u.abilities.append(SimAbility.from_dict(a))
	for r in d.get("rules", []):
		u.rules.append(SimRule.from_dict(r))
	return u


func is_alive() -> bool:
	return not downed


func health_fraction() -> float:
	return health / max_health if max_health > 0.0 else 0.0


func ability(ability_id: String) -> SimAbility:
	for a in abilities:
		if a.id == ability_id:
			return a
	return null


func distance_to(other: SimUnit) -> float:
	return position.distance_to(other.position)
