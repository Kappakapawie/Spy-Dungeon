class_name SimUnit
extends RefCounted
## A fighter in an encounter: an agent or an enemy. Holds state only; the
## Encounter applies the rules.

enum Team { AGENTS, ENEMIES }
enum ResourceKind { NONE, ADRENALINE, FOCUS, MANA }

## Damage from the unit named in dossier_on is multiplied by this (the
## "They have your dossier" twist).
const DOSSIER_DAMAGE := 0.65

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
var is_boss: bool = false
## Takes less damage from this unit (see DOSSIER_DAMAGE); "" for nobody.
var dossier_on: String = ""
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

## Auto-attack: damage per swing and seconds between swings (0 = none).
var weapon_damage: float = 0.0
var weapon_speed: float = 0.0
## Class trait: revives downed allies while the team rests.
var rest_revive: bool = false
## Acts only through its behaviour rules, with no fallback rotation (healers).
var rules_only: bool = false
## Pets fight with the team but don't count for a wipe or in reports.
var is_pet: bool = false
var class_id: String = ""
## Bosses: health thresholds that switch name and skills,
## [{below, name, abilities}], highest threshold first.
var phases: Array = []
var phase_index: int = 0
## Bosses: seconds until the boss enrages (0 = never).
var enrage_after: float = 0.0

var downed: bool = false
var effects: Array[SimEffect] = []
var setups: int = 0
var setup_target: SimUnit = null
var swing_ticks: int = 0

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

# Agent state: an enemy a tactic told this agent to focus (null = the team's).
var focus: SimUnit = null
## Opening move (spec 003): timed skills fire at the start of the fight.
var opening_move: bool = false
## Ticks until each timed skill fires: ability id -> ticks.
var timed_ticks: Dictionary = {}
## The tick an opening last landed on this unit, and the tick this unit last
## cashed one in (and on whom), for the combo rule conditions.
var opening_tick: int = -1000000
var exploit_tick: int = -1000000
var exploit_target: SimUnit = null
## Gear tricks (spec 003, ticket 07).
## Double tap: the first skill resolved in the fight resolves twice.
var echo_first: bool = false
var echo_used: bool = false
## The first hit on each enemy leaves this opening ("" = none).
var first_hit_opens: String = ""
var first_hit_done: Dictionary = {}
## Cashing in an opening heals this share of maximum health.
var combo_heal: float = 0.0
## The first drop below 30% health brings a shield of this share of maximum health.
var last_stand: float = 0.0
var last_stand_used: bool = false


static func from_dict(d: Dictionary) -> SimUnit:
	var u := SimUnit.new()
	u.id = str(d.get("id", ""))
	u.display_name = str(d.get("name", u.id))
	u.team = _TEAMS[str(d.get("team", "agents"))]
	u.is_tank = bool(d.get("tank", false))
	u.is_boss = bool(d.get("boss", false))
	u.dossier_on = str(d.get("dossier_on", ""))
	u.role = str(d.get("role", "tank" if u.is_tank else ""))
	u.max_health = float(d.get("max_health", 100.0))
	u.health = float(d.get("health", u.max_health))
	u.downed = bool(d.get("downed", false))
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
	u.weapon_damage = float(d.get("weapon_damage", 0.0))
	u.weapon_speed = float(d.get("weapon_speed", 0.0))
	u.rest_revive = bool(d.get("rest_revive", false))
	u.rules_only = bool(d.get("rules_only", false))
	u.opening_move = bool(d.get("opening_move", false))
	u.echo_first = bool(d.get("echo_first", false))
	u.first_hit_opens = str(d.get("first_hit_opens", ""))
	u.combo_heal = float(d.get("combo_heal", 0.0))
	u.last_stand = float(d.get("last_stand", 0.0))
	u.is_pet = bool(d.get("pet", false))
	u.class_id = str(d.get("class", ""))
	u.phases = d.get("phases", [])
	u.enrage_after = float(d.get("enrage_after", 0.0))
	for a in d.get("abilities", []):
		u.abilities.append(SimAbility.from_dict(a))
	for r in d.get("rules", []):
		u.rules.append(SimRule.from_dict(r))
	return u


## Whether this unit can heal (enemy healers are what "focus their healer" looks for).
func can_heal() -> bool:
	for a in abilities:
		if a.effect == SimAbility.Effect.HEAL:
			return true
	return false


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


func is_disabled() -> bool:
	for e in effects:
		if e.disables():
			return true
	return false


func damage_taken_multiplier() -> float:
	var m := 1.0
	for e in effects:
		if e.kind == SimEffect.Kind.DAMAGE_TAKEN:
			m *= e.amount
	return m


func damage_done_multiplier() -> float:
	var m := 1.0
	for e in effects:
		if e.kind == SimEffect.Kind.DAMAGE_DONE:
			m *= e.amount
		elif e.kind == SimEffect.Kind.OPENING and e.id == "blinded":
			m *= Openings.BLINDED_DAMAGE
	return m


func dispellable_harm() -> SimEffect:
	for e in effects:
		if e.harmful and e.dispellable:
			return e
	return null


func has_effect(effect_id: String) -> bool:
	for e in effects:
		if e.id == effect_id:
			return true
	return false


func has_opening(opening_id: String) -> bool:
	return opening(opening_id) != null


## The opening of that kind on this unit, or null; "" means any opening.
func opening(opening_id: String = "") -> SimEffect:
	for e in effects:
		if e.kind == SimEffect.Kind.OPENING and (opening_id == "" or e.id == opening_id):
			return e
	return null


## Whether this unit carries `source_id`'s own copy of an effect (agents'
## effects are kept per caster, spec 003).
func has_effect_from(effect_id: String, source_id: String) -> bool:
	for e in effects:
		if e.id == effect_id and e.source_id == source_id:
			return true
	return false


## Healing received multiplier: each stack of a healing-taken effect removes
## (1 - amount) of healing, never below zero.
func healing_taken_multiplier() -> float:
	var m := 1.0
	for e in effects:
		if e.kind == SimEffect.Kind.HEALING_TAKEN:
			m -= (1.0 - e.amount) * e.stacks
	return maxf(m, 0.0)


func is_charmed() -> bool:
	for e in effects:
		if e.kind == SimEffect.Kind.CHARM:
			return true
	return false


func effect_stacks(effect_id: String) -> int:
	for e in effects:
		if e.id == effect_id:
			return e.stacks
	return 0


## A helpful effect an enemy could strip (an enrage, a damage buff).
func beneficial_effect() -> SimEffect:
	for e in effects:
		if not e.harmful and e.kind != SimEffect.Kind.REVIVE_ON_DOWN:
			return e
	return null
