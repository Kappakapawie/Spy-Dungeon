class_name Behaviours
extends RefCounted
## The rule vocabulary an agent can use (spec 002, ticket 04): the conditions
## every agent knows, the conditions and tactics earned as rewards during a
## run, and the consumables carried in a few slots and used through rules.
## See ticket 002/04's comments for where the numbers come from.

## Conditions every agent knows. "kind" says what the number means.
const BASE_CONDITIONS: Array[Dictionary] = [
	{"when": "always", "label": "Always", "kind": "none"},
	{"when": "self_health_below", "label": "My health below", "kind": "percent"},
	{"when": "ally_health_below", "label": "An ally's health below", "kind": "percent"},
	{"when": "tank_health_below", "label": "The tank's health below", "kind": "percent"},
	{"when": "target_health_below", "label": "Target's health below", "kind": "percent"},
	{"when": "resource_below", "label": "My mana or energy below", "kind": "percent"},
	{"when": "enemy_target_not_me", "label": "An enemy attacks a teammate", "kind": "none"},
	{"when": "enemy_casting", "label": "An enemy is casting", "kind": "none"},
	{"when": "ally_has_dispellable", "label": "An ally has a poison or curse", "kind": "none"},
	{"when": "ally_downed", "label": "An ally is down", "kind": "none"},
	{"when": "setups_at_least", "label": "Setups at least", "kind": "count"},
	{"when": "resource_at_least", "label": "My resource at least", "kind": "count"},
	{"when": "enemies_at_least", "label": "Enemies at least", "kind": "count"},
	{"when": "target_has_opening", "label": "The target has an opening my skill exploits", "kind": "none"},
	{"when": "fight_start", "label": "At the start of a fight (once)", "kind": "none"},
	{"when": "opening_landed", "label": "An opening just landed on an enemy", "kind": "none"},
	{"when": "just_exploited", "label": "I just cashed in an opening", "kind": "none"},
]

## Conditions earned as rewards. "fits" are the roles they suit best.
const CONDITIONS := {
	"boss_health_below": {"label": "The boss's health below", "kind": "percent", "fits": ["dps", "tank"],
		"description": "Fires when the boss drops below a share of its health: save a big hit for the finish."},
	"enemy_targets_me": {"label": "An enemy is attacking me", "kind": "none", "fits": ["dps", "healer"],
		"description": "Fires while an enemy has picked you: shake it off before it hurts."},
	"ally_targeted_by_caster": {"label": "An enemy is casting at an ally", "kind": "none", "fits": ["healer", "tank", "dps"],
		"description": "Fires while an enemy casts at a teammate: stop the caster or shield the target."},
}

## Tactics earned as rewards: things to do rather than skills, off the
## global cooldown. "pick" says which enemy becomes the agent's focus.
const TACTICS := {
	"focus_healer": {"name": "Switch to their healer", "pick": "healer", "fits": ["dps"],
		"description": "Makes the enemy healer your target until it falls."},
	"protect_healer": {"name": "Guard our healer", "pick": "healer_attacker", "fits": ["dps", "tank"],
		"description": "Makes whoever attacks your healer your target."},
}

## Habits earned as rewards: they change when things happen, with no rule.
## "needs" says what the agent must have for the habit to do anything.
const HABITS := {
	"opening_move": {"name": "Opening move", "fits": ["dps", "tank", "healer"], "needs": "timed",
		"description": "Every skill that fires on its own fires at the start of a fight, then keeps its rhythm."},
}

## Carried in slots, used through rules, spent when used. Prices follow Slay
## the Spire's potions (50/75 gold next to 50-gold common cards), scaled to
## our 40-credit standard item.
const CONSUMABLES := {
	"health_potion": {"name": "Health Potion", "price": 40, "weight": 2.0,
		"description": "Heals you for 35% of your health.",
		"rule": {"when": "self_health_below", "below": 0.3}, "rule_text": "drinks it below 30% health",
		"ability": {"effect": "heal", "target": "self", "of_max": 0.35}},
	"mana_tonic": {"name": "Mana Tonic", "price": 40, "weight": 1.0, "needs": "mana",
		"description": "Restores 40% of your mana.",
		"rule": {"when": "resource_below", "below": 0.2}, "rule_text": "drinks it below 20% mana",
		"ability": {"effect": "restore", "target": "self", "of_max": 0.4}},
	"smoke_pellet": {"name": "Smoke Pellet", "price": 60, "weight": 1.0, "not_role": "tank",
		"description": "Drops 90% of your threat so enemies turn back to the tank.",
		"rule": {"when": "self_health_below", "below": 0.5}, "rule_text": "throws it below 50% health",
		"ability": {"effect": "threat_drop", "target": "self", "amount": 0.9}},
}
## Each kind of consumable can be used once every this many seconds (World of
## Warcraft shares a potion cooldown; ours is per kind and short, since fights
## last 10-90 seconds).
const CONSUMABLE_COOLDOWN := 10.0


static func is_condition(id: String) -> bool:
	return CONDITIONS.has(id)


static func is_tactic(id: String) -> bool:
	return TACTICS.has(id)


static func is_habit(id: String) -> bool:
	return HABITS.has(id)


static func exists(id: String) -> bool:
	return is_condition(id) or is_tactic(id) or is_habit(id)


## Whether a habit would do anything for this agent (Opening move needs a
## known skill that fires on its own).
static func habit_useful(p: AgentProgress, id: String) -> bool:
	if str(HABITS[id].get("needs", "")) == "timed":
		for skill_id in p.known_skills():
			if float(ClassKits.kit(p.class_id).get("skills", {}).get(skill_id, {}).get("every", 0.0)) > 0.0:
				return true
		return false
	return true


## The conditions the rule editor offers this agent: the basics plus earned ones.
static func conditions_for(p: AgentProgress) -> Array[Dictionary]:
	var found: Array[Dictionary] = BASE_CONDITIONS.duplicate()
	for id in p.behaviours:
		if is_condition(str(id)):
			var c: Dictionary = CONDITIONS[id]
			found.append({"when": str(id), "label": c["label"], "kind": c["kind"]})
	return found


## What a rule can use: slotted skills, carried consumables, known tactics.
static func uses_for(p: AgentProgress) -> Array[String]:
	var found: Array[String] = []
	for id in p.slotted:
		found.append(str(id))
	for id in p.consumables:
		if not found.has(str(id)):
			found.append(str(id))
	for id in p.behaviours:
		if is_tactic(str(id)):
			found.append(str(id))
	return found


## A readable name for something a rule uses.
static func use_name(class_id: String, id: String) -> String:
	if CONSUMABLES.has(id):
		return str(CONSUMABLES[id]["name"])
	if TACTICS.has(id):
		return str(TACTICS[id]["name"])
	return str(ClassKits.kit(class_id).get("skills", {}).get(id, {}).get("name", id))


static func name_of(id: String) -> String:
	if CONDITIONS.has(id):
		return "When: " + str(CONDITIONS[id]["label"]).to_lower()
	if TACTICS.has(id):
		return "Tactic: " + str(TACTICS[id]["name"])
	if HABITS.has(id):
		return "Habit: " + str(HABITS[id]["name"])
	return id


static func description(id: String) -> String:
	if CONDITIONS.has(id):
		return str(CONDITIONS[id]["description"])
	if TACTICS.has(id):
		return str(TACTICS[id]["description"])
	if CONSUMABLES.has(id):
		return str(CONSUMABLES[id]["description"])
	if HABITS.has(id):
		return str(HABITS[id]["description"])
	return ""


static func fits(id: String) -> Array:
	if CONDITIONS.has(id):
		return CONDITIONS[id]["fits"]
	if TACTICS.has(id):
		return TACTICS[id]["fits"]
	if HABITS.has(id):
		return HABITS[id]["fits"]
	return []


## Consumables that make sense for the agent (a Mana Tonic needs mana, a
## Smoke Pellet is no use to the tank).
static func consumables_for(p: AgentProgress) -> Array[String]:
	var found: Array[String] = []
	for id in CONSUMABLES:
		var c: Dictionary = CONSUMABLES[id]
		if c.has("needs") and resource_of(p) != str(c["needs"]):
			continue
		if str(c.get("not_role", "")) == p.role:
			continue
		found.append(str(id))
	return found


static func resource_of(p: AgentProgress) -> String:
	var kit := ClassKits.kit(p.class_id)
	var base: Dictionary = (kit.get("base", {}) as Dictionary).duplicate()
	base.merge(kit.get("roles", {}).get(p.role, {}).get("base", {}), true)
	return str(base.get("resource", "none"))


## The ready rule that comes with a consumable or tactic.
static func ready_rule(id: String) -> Dictionary:
	if CONSUMABLES.has(id):
		var rule: Dictionary = (CONSUMABLES[id]["rule"] as Dictionary).duplicate()
		rule["use"] = id
		rule["label"] = "%s: %s" % [CONSUMABLES[id]["name"], str(CONSUMABLES[id]["rule_text"])]
		return rule
	if TACTICS.has(id):
		return {"when": "always", "use": id, "label": str(TACTICS[id]["name"])}
	return {}


## The ability a carried consumable becomes in a fight.
static func consumable_ability(id: String, charges: int) -> Dictionary:
	var c: Dictionary = CONSUMABLES[id]
	var ability: Dictionary = (c["ability"] as Dictionary).duplicate(true)
	ability.merge({"id": id, "name": c["name"], "description": c["description"], "charges": charges,
		"consumable": true, "gcd": false, "cooldown": CONSUMABLE_COOLDOWN}, true)
	return ability


## The ability a known tactic becomes in a fight.
static func tactic_ability(id: String) -> Dictionary:
	var t: Dictionary = TACTICS[id]
	return {"id": id, "name": t["name"], "description": t["description"], "effect": "focus",
		"target": "enemy", "pick": t["pick"], "gcd": false, "reach": 1000.0}
