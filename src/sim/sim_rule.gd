class_name SimRule
extends RefCounted
## One behaviour rule: "when <condition>, use <ability>". Agents check their
## rules top to bottom every tick and the first one that can fire, fires.

enum Condition {
	ALWAYS,
	SELF_HEALTH_BELOW,
	ALLY_HEALTH_BELOW,
	TANK_HEALTH_BELOW,
	TARGET_HEALTH_BELOW,
	ENEMY_TARGET_NOT_ME,
	ENEMY_CASTING,
	ALLY_HAS_DISPELLABLE,
	ALLY_DOWNED,
	SETUPS_AT_LEAST,
	RESOURCE_AT_LEAST,
	ENEMIES_AT_LEAST,
	ENEMY_BUFFED,
	MISSING_EFFECT,
	RESOURCE_BELOW,
	BOSS_HEALTH_BELOW,
	ENEMY_TARGETS_ME,
	ALLY_TARGETED_BY_CASTER,
	TARGET_HAS_OPENING,
	FIGHT_START,
	OPENING_LANDED,
	JUST_EXPLOITED,
}

const _CONDITIONS := {
	"always": Condition.ALWAYS,
	"self_health_below": Condition.SELF_HEALTH_BELOW,
	"ally_health_below": Condition.ALLY_HEALTH_BELOW,
	"tank_health_below": Condition.TANK_HEALTH_BELOW,
	"target_health_below": Condition.TARGET_HEALTH_BELOW,
	"enemy_target_not_me": Condition.ENEMY_TARGET_NOT_ME,
	"enemy_casting": Condition.ENEMY_CASTING,
	"ally_has_dispellable": Condition.ALLY_HAS_DISPELLABLE,
	"ally_downed": Condition.ALLY_DOWNED,
	"setups_at_least": Condition.SETUPS_AT_LEAST,
	"resource_at_least": Condition.RESOURCE_AT_LEAST,
	"enemies_at_least": Condition.ENEMIES_AT_LEAST,
	"enemy_buffed": Condition.ENEMY_BUFFED,
	"missing_effect": Condition.MISSING_EFFECT,
	"resource_below": Condition.RESOURCE_BELOW,
	"boss_health_below": Condition.BOSS_HEALTH_BELOW,
	"enemy_targets_me": Condition.ENEMY_TARGETS_ME,
	"ally_targeted_by_caster": Condition.ALLY_TARGETED_BY_CASTER,
	"target_has_opening": Condition.TARGET_HAS_OPENING,
	"fight_start": Condition.FIGHT_START,
	"opening_landed": Condition.OPENING_LANDED,
	"just_exploited": Condition.JUST_EXPLOITED,
}

var condition: Condition = Condition.ALWAYS
## A health fraction (0..1) for the health conditions, or a count/amount for
## SETUPS_AT_LEAST, RESOURCE_AT_LEAST and ENEMIES_AT_LEAST.
var threshold: float = 1.0
var ability_id: String = ""
## Short text shown on screen when the rule fires.
var label: String = ""
## For MISSING_EFFECT: the effect id to look for on the skill's target. For
## TARGET_HAS_OPENING: the opening to wait for ("" = the one the skill
## exploits, or any).
var effect_id: String = ""
## Whether this rule has fired in this fight (FIGHT_START fires once).
var fired: bool = false
## The tick it last fired: the combo conditions react once to each opening
## or exploit, not again on the same one.
var fired_tick: int = -1000000


static func from_dict(d: Dictionary) -> SimRule:
	var r := SimRule.new()
	r.condition = _CONDITIONS[str(d.get("when", "always"))]
	r.threshold = float(d.get("below", d.get("at_least", 1.0)))
	r.ability_id = str(d.get("use", ""))
	r.label = str(d.get("label", ""))
	r.effect_id = str(d.get("effect", d.get("opening", "")))
	return r
