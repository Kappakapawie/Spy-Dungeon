class_name Tricks
extends RefCounted
## Gear tricks (spec 003, ticket 07): Classified and Top Secret items, and
## every boss item, carry one trick you can see in a fight: a trigger, a
## timing change, an extra opening or a skill change. A trick is a plain
## dictionary on the item: {id, kind, text, mods}; "mods" are applied by
## AgentBuilder like talent mods, plus the kinds below:
##   {"flag": unit key, "value": v}             sets a unit flag the sim reads
##   {"abilities": "timed"|"exploits"|"setups", "field", add|mul|set}
##   {"abilities": "setups", "opening_mul": m}  openings left last m times as long
##   {"ability": id, "field", set}              changes one skill
## See ticket 003/07's comments for the research and maths.

## An item's trick counts this much of its stat score again when the AI and
## the reward screen rate it (Diablo IV: a legendary power is one part of an
## item's power, not most of it).
const SCORE_SHARE := 0.3

## The pool rolled on Classified and Top Secret gear. "slots" it can roll on;
## "needs" what the class must have for it to do anything ("timed": a skill
## that fires on its own).
const ALL := {
	"quick_timer": {"kind": "timing", "slots": ["gadget", "head", "off_hand"], "needs": "timed",
		"text": "Skills that fire on their own come round 30% faster",
		"mods": [{"abilities": "timed", "field": "every", "mul": 0.7}]},
	"double_tap": {"kind": "timing", "slots": ["weapon", "hands", "gadget"],
		"text": "The first skill you use in a fight fires twice",
		"mods": [{"flag": "echo_first", "value": true}]},
	"first_hit_off_balance": {"kind": "opening", "slots": ["weapon"],
		"text": "Your first hit on each enemy leaves it Off balance",
		"mods": [{"flag": "first_hit_opens", "value": "off_balance"}]},
	"first_hit_marked": {"kind": "opening", "slots": ["hands"],
		"text": "Your first hit on each enemy leaves it Marked",
		"mods": [{"flag": "first_hit_opens", "value": "marked"}]},
	"first_hit_doused": {"kind": "opening", "slots": ["gadget"],
		"text": "Your first hit on each enemy leaves it Doused",
		"mods": [{"flag": "first_hit_opens", "value": "doused"}]},
	"first_hit_blinded": {"kind": "opening", "slots": ["head"],
		"text": "Your first hit on each enemy leaves it Blinded",
		"mods": [{"flag": "first_hit_opens", "value": "blinded"}]},
	"long_openings": {"kind": "skill", "slots": ["chest", "legs", "off_hand"],
		"text": "Openings you leave last 50% longer",
		"mods": [{"abilities": "setups", "opening_mul": 1.5}]},
	"sharp_exploits": {"kind": "skill", "slots": ["weapon", "hands"],
		"text": "Your exploits hit 25% harder on their opening",
		"mods": [{"abilities": "exploits", "field": "exploit.damage", "mul": 1.25}]},
	"free_exploits": {"kind": "trigger", "slots": ["legs", "feet", "off_hand"],
		"text": "Cashing in an opening gives the skill's cost back",
		"mods": [{"abilities": "exploits", "field": "exploit.refund", "set": true}]},
	"combo_heal": {"kind": "trigger", "slots": ["chest", "legs", "feet"],
		"text": "Cashing in an opening heals you for 8% of your health",
		"mods": [{"flag": "combo_heal", "value": 0.08}]},
	"last_stand": {"kind": "trigger", "slots": ["chest", "head", "off_hand", "feet"],
		"text": "The first time you drop below 30% health in a fight, a shield absorbs 25% of your health",
		"mods": [{"flag": "last_stand", "value": 0.25}]},
}


## A trick ready to put on an item (slot is only used by tests to pick one).
static func make(id: String, slot: String = "") -> Dictionary:
	var t: Dictionary = ALL[id]
	var trick := {"id": id, "kind": t["kind"], "text": t["text"], "mods": (t["mods"] as Array).duplicate(true)}
	if slot != "":
		trick["slot"] = slot
	else:
		trick["slot"] = str(t["slots"][0])
	return trick


## A trick that changes one skill (boss loot): "<Skill> also leaves it X".
static func skill_opens(skill_name: String, ability_id: String, opening: String) -> Dictionary:
	return {"id": ability_id + "_opens_" + opening, "kind": "skill",
		"text": "%s also leaves its target %s" % [skill_name, Openings.name_of(opening)],
		"mods": [{"ability": ability_id, "field": "opens", "set": opening}]}


static func fits(id: String, slot: String, class_id: String) -> bool:
	var t: Dictionary = ALL.get(id, {})
	if t.is_empty() or not (t["slots"] as Array).has(slot):
		return false
	return class_id == "" or _class_has(class_id, str(t.get("needs", "")))


static func pool_for(slot: String, class_id: String) -> Array:
	var found: Array = []
	for id in ALL:
		if fits(str(id), slot, class_id):
			found.append(str(id))
	return found


static func roll(rng: RandomNumberGenerator, slot: String, class_id: String) -> Dictionary:
	var pool := pool_for(slot, class_id)
	if pool.is_empty():
		return {}
	var id := str(pool[rng.randi_range(0, pool.size() - 1)])
	var trick := make(id)
	trick.erase("slot")
	return trick


## Why a trick suits this agent, for reward and shop lines ("" if it does
## nothing for them yet).
static func reason(trick: Dictionary, p: AgentProgress) -> String:
	var known := p.known_skills()
	var skills: Dictionary = ClassKits.kit(p.class_id).get("skills", {})
	var names := func(test: Callable) -> Array:
		return known.filter(func(id): return test.call(skills.get(id, {}))).map(func(id): return str(skills[id]["name"]))
	match str(trick.get("id", "")):
		"quick_timer":
			var timed: Array = names.call(func(s): return float(s.get("every", 0.0)) > 0.0)
			return "speeds up " + ", ".join(timed) if not timed.is_empty() else ""
		"sharp_exploits", "free_exploits", "combo_heal":
			var exploits: Array = names.call(func(s): return str(s.get("exploits", "")) != "")
			return "your " + ", ".join(exploits) + " cash in openings" if not exploits.is_empty() else ""
		"long_openings":
			var setups: Array = names.call(func(s): return str(s.get("opens", "")) != "")
			return "your " + ", ".join(setups) + " leave openings" if not setups.is_empty() else ""
	return "works with any build"


## How much a trick adds to an item's score for this class.
static func score(trick: Dictionary, stat_score: float, class_id: String) -> float:
	var t: Dictionary = ALL.get(str(trick.get("id", "")), {})
	if not t.is_empty() and not _class_has(class_id, str(t.get("needs", ""))):
		return 0.0
	return maxf(stat_score, 1.0) * SCORE_SHARE


static func _class_has(class_id: String, needs: String) -> bool:
	if needs == "":
		return true
	for s in ClassKits.kit(class_id).get("skills", {}).values():
		if needs == "timed" and float(s.get("every", 0.0)) > 0.0:
			return true
	return false
