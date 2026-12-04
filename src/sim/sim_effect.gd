class_name SimEffect
extends RefCounted
## A timed effect on a unit: damage or healing over time, a shield, a damage
## modifier, or crowd control.

enum Kind { DOT, HOT, ABSORB, DAMAGE_TAKEN, DAMAGE_DONE, STUN, INCAPACITATE, HEALING_TAKEN, CHARM, REVIVE_ON_DOWN, OPENING }

const _KINDS := {
	"dot": Kind.DOT,
	"hot": Kind.HOT,
	"absorb": Kind.ABSORB,
	"damage_taken": Kind.DAMAGE_TAKEN,
	"damage_done": Kind.DAMAGE_DONE,
	"stun": Kind.STUN,
	"incapacitate": Kind.INCAPACITATE,
	"healing_taken": Kind.HEALING_TAKEN,
	"charm": Kind.CHARM,
	"revive_on_down": Kind.REVIVE_ON_DOWN,
	"opening": Kind.OPENING,
}
const HARMFUL_KINDS := [Kind.DOT, Kind.STUN, Kind.INCAPACITATE, Kind.CHARM]

var id: String = ""
var display_name: String = ""
var kind: Kind = Kind.DOT
## Per second for DOT/HOT, points left for ABSORB, a multiplier for the
## damage modifiers; unused for crowd control.
var amount: float = 0.0
var ticks_left: int = 0
var harmful: bool = false
var dispellable: bool = false
var source_id: String = ""
## Stacking effects: applying the same effect again adds a stack (up to
## max_stacks) and refreshes the duration.
var stacks: int = 1
var max_stacks: int = 1


static func from_dict(d: Dictionary, source: String) -> SimEffect:
	var e := SimEffect.new()
	# "{source}" in an id makes the effect unique per caster, so several casters stack it.
	e.id = str(d.get("id", "")).replace("{source}", source)
	e.display_name = str(d.get("name", e.id))
	e.kind = _KINDS[str(d.get("kind", "dot"))]
	e.amount = float(d.get("amount", 0.0))
	e.ticks_left = roundi(float(d.get("duration", 0.0)) * 10.0)
	var default_harmful := e.kind in HARMFUL_KINDS \
		or (e.kind == Kind.DAMAGE_TAKEN and e.amount > 1.0) \
		or (e.kind == Kind.DAMAGE_DONE and e.amount < 1.0) \
		or (e.kind == Kind.HEALING_TAKEN and e.amount < 1.0)
	e.harmful = bool(d.get("harmful", default_harmful))
	e.dispellable = bool(d.get("dispellable", false))
	e.source_id = source
	e.max_stacks = int(d.get("max_stacks", 1))
	return e


func disables() -> bool:
	return kind == Kind.STUN or kind == Kind.INCAPACITATE or (kind == Kind.OPENING and id == "asleep")
