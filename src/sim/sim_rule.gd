class_name SimRule
extends RefCounted
## One behaviour rule: "when <condition>, use <ability>". Agents check their
## rules top to bottom every tick and the first one that can fire, fires.

enum Condition { ALWAYS, SELF_HEALTH_BELOW, ALLY_HEALTH_BELOW, ENEMY_TARGET_NOT_ME }

const _CONDITIONS := {
	"always": Condition.ALWAYS,
	"self_health_below": Condition.SELF_HEALTH_BELOW,
	"ally_health_below": Condition.ALLY_HEALTH_BELOW,
	"enemy_target_not_me": Condition.ENEMY_TARGET_NOT_ME,
}

var condition: Condition = Condition.ALWAYS
## Health fraction (0..1) for the health conditions.
var threshold: float = 1.0
var ability_id: String = ""
## Short text shown on screen when the rule fires.
var label: String = ""


static func from_dict(d: Dictionary) -> SimRule:
	var r := SimRule.new()
	r.condition = _CONDITIONS[str(d.get("when", "always"))]
	r.threshold = float(d.get("below", 1.0))
	r.ability_id = str(d.get("use", ""))
	r.label = str(d.get("label", ""))
	return r
