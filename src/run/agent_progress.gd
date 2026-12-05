class_name AgentProgress
extends RefCounted
## The player's agent between fights: level, experience, talents, learned
## skills and which skills are slotted. Choices are only made here, between
## fights (decision 0006).

const MAX_LEVEL := 10
## Levels at which the agent is offered a choice of two new skills.
const SKILL_LEVELS: Array[int] = [2, 4, 6, 8, 10]
const OFFER_SIZE := 2
## From this level a level-up offer carries one of the class's signature
## skills (spec 003, ticket 04), like an ultimate unlocked at mid levels.
const SIGNATURE_LEVEL := 6
const DEFAULT_RULE_SLOTS := 4
const MAX_RULE_SLOTS := 6
## Consumables carried at once (Slay the Spire's three potion slots).
const CONSUMABLE_SLOTS := 3

var class_id: String = ""
var role: String = ""
var level: int = 1
var xp: int = 0
var talents: Array[String] = []
var learned: Array[String] = []
var slotted: Array[String] = []
var talent_points: int = 0
## Pending skill choices, oldest first; each is the ids on offer.
var skill_offers: Array = []
## Slot id -> item dictionary (see Items).
var equipped: Dictionary = {}
## Items picked up but not worn.
var bag: Array = []
## Behaviour rules in priority order: {when, below|at_least, use, label}.
var rules: Array = []
## How many behaviour rules the agent can have (legacy upgrades raise it to 6).
var rule_slots: int = DEFAULT_RULE_SLOTS
## Stat bonuses from legacy upgrades, as talent-style mods.
var legacy_mods: Array = []
## Consumables carried, one id per use (see Behaviours.CONSUMABLES).
var consumables: Array = []
## How many consumables the agent can carry (legacy unlocks add slots).
var consumable_slots: int = CONSUMABLE_SLOTS
## Conditions and tactics earned this run (see Behaviours).
var behaviours: Array = []

var _rng_seed: int = 1


func _init(class_name_id: String = "infiltrator", role_name: String = "", rng_seed: int = 1) -> void:
	class_id = class_name_id
	var kit := ClassKits.kit(class_id)
	role = role_name if role_name != "" else str(kit.get("default_role", "dps"))
	_rng_seed = rng_seed
	_reset_for_role()


## Experience needed to go from this level to the next.
static func xp_for_next(from_level: int) -> int:
	return 300 + 50 * (from_level - 1)


## Adds experience and returns how many levels were gained. Each level gives
## a talent point; levels 2, 4, 6, 8 and 10 also give a skill offer.
func gain_xp(amount: int) -> int:
	if level >= MAX_LEVEL:
		return 0
	xp += amount
	var gained := 0
	while level < MAX_LEVEL and xp >= xp_for_next(level):
		xp -= xp_for_next(level)
		level += 1
		gained += 1
		talent_points += 1
		if SKILL_LEVELS.has(level):
			var offer := _make_offer()
			if not offer.is_empty():
				skill_offers.append(offer)
	if level >= MAX_LEVEL:
		xp = 0
	return gained


func has_pending_choices() -> bool:
	return talent_points > 0 or not skill_offers.is_empty()


func can_take_talent(talent_id: String) -> bool:
	return talent_points > 0 and ClassKits.can_take_talent(class_id, talents, talent_id)


func take_talent(talent_id: String) -> bool:
	if not can_take_talent(talent_id):
		return false
	talents.append(talent_id)
	talent_points -= 1
	return true


func current_offer() -> Array:
	return skill_offers[0] if not skill_offers.is_empty() else []


## Learns one of the skills on the current offer; slots it if there is room.
func choose_skill(skill_id: String) -> bool:
	if not current_offer().has(skill_id):
		return false
	learned.append(skill_id)
	skill_offers.pop_front()
	if slotted.size() < AgentBuilder.MAX_SLOTTED:
		slotted.append(skill_id)
	return true


## Learns a skill outside the level-up offers (a reward); slots it if there
## is room. False if it can't be learned or is already known.
func learn_skill(skill_id: String) -> bool:
	if learned.has(skill_id) or not _allowed().has(skill_id):
		return false
	learned.append(skill_id)
	for offer in skill_offers:
		(offer as Array).erase(skill_id)
	# An offer whose skills were all learned another way is no choice left.
	skill_offers = skill_offers.filter(func(offer): return not (offer as Array).is_empty())
	if slotted.size() < AgentBuilder.MAX_SLOTTED:
		slotted.append(skill_id)
	return true


func known_skills() -> Array[String]:
	var known: Array[String] = []
	for skill_id in ClassKits.core(class_id, role):
		known.append(str(skill_id))
	var allowed := _allowed()
	for skill_id in learned:
		if allowed.has(skill_id):
			known.append(skill_id)
	return known


## Hybrids can switch role between missions: the role's core skills and
## default rules replace the old ones; learned skills of that role are kept.
func set_role(new_role: String) -> bool:
	if new_role == role or not ClassKits.roles(class_id).has(new_role):
		return false
	role = new_role
	_reset_for_role()
	return true


func _reset_for_role() -> void:
	slotted.clear()
	for skill_id in known_skills():
		if slotted.size() < AgentBuilder.MAX_SLOTTED:
			slotted.append(skill_id)
	rules.clear()
	for rule in ClassKits.default_rules(class_id, role).slice(0, rule_slots):
		rules.append((rule as Dictionary).duplicate())


## Slots or unslots a known skill. At most six slotted, at least one.
func set_slotted(skill_id: String, on: bool) -> bool:
	if not known_skills().has(skill_id):
		return false
	if on:
		if slotted.has(skill_id) or slotted.size() >= AgentBuilder.MAX_SLOTTED:
			return false
		slotted.append(skill_id)
		return true
	if not slotted.has(skill_id) or slotted.size() <= 1:
		return false
	slotted.erase(skill_id)
	return true


## Puts a known skill in a place on the bar (spec 005): on a full bar it
## replaces the skill there; with room it goes in there and the rest move up;
## a skill already slotted moves there. Index past the end means last.
func slot_at(skill_id: String, index: int) -> bool:
	if not known_skills().has(skill_id):
		return false
	index = clampi(index, 0, slotted.size())
	if slotted.has(skill_id):
		slotted.erase(skill_id)
		slotted.insert(mini(index, slotted.size()), skill_id)
		return true
	if slotted.size() >= AgentBuilder.MAX_SLOTTED:
		slotted[mini(index, slotted.size() - 1)] = skill_id
		return true
	slotted.insert(index, skill_id)
	return true


# --- Gear --------------------------------------------------------------------

func pick_up(item: Dictionary) -> void:
	bag.append(item)


## Wears an item from the bag; whatever was in that slot goes back in the bag.
func equip(item_id: String) -> bool:
	for item in bag:
		if str(item["id"]) == item_id:
			bag.erase(item)
			var slot := str(item["slot"])
			if equipped.has(slot):
				bag.append(equipped[slot])
			equipped[slot] = item
			return true
	return false


## How much better (positive) or worse an item is than what is worn in its slot.
func upgrade_score(item: Dictionary) -> float:
	var worn: Dictionary = equipped.get(str(item["slot"]), {})
	return Items.score(item, class_id) - Items.score(worn, class_id)


# --- Behaviour rules ---------------------------------------------------------

## Carries one more consumable. False if every slot is full.
func add_consumable(consumable_id: String) -> bool:
	if consumables.size() >= consumable_slots or not Behaviours.CONSUMABLES.has(consumable_id):
		return false
	consumables.append(consumable_id)
	return true


## Learns a condition or tactic for the rest of the run. False if known.
func learn_behaviour(behaviour_id: String) -> bool:
	if behaviours.has(behaviour_id) or not Behaviours.exists(behaviour_id):
		return false
	behaviours.append(behaviour_id)
	return true


## Puts a rule at the top unless one already uses the same thing. With no
## free slot it replaces the lowest plain "always" rule (a skill not named in
## a rule is still used whenever it's ready, so little is lost); if there is
## none, nothing changes. True if the rule is in place.
func add_ready_rule(rule: Dictionary) -> bool:
	for r in rules:
		if str(r.get("use", "")) == str(rule.get("use", "")):
			return true
	if rules.size() >= rule_slots:
		var spare := -1
		for i in rules.size():
			if str(rules[i].get("when", "")) == "always" and not Behaviours.exists(str(rules[i].get("use", ""))):
				spare = i
		if spare < 0:
			return false
		rules.remove_at(spare)
	rules.push_front(rule)
	return true


func add_rule(rule: Dictionary) -> bool:
	if rules.size() >= rule_slots:
		return false
	rules.append(rule)
	return true


func remove_rule(index: int) -> bool:
	if index < 0 or index >= rules.size():
		return false
	rules.remove_at(index)
	return true


## Moves a rule up (-1) or down (+1) in priority.
func move_rule(index: int, direction: int) -> bool:
	var target := index + direction
	if index < 0 or index >= rules.size() or target < 0 or target >= rules.size():
		return false
	var rule = rules[index]
	rules[index] = rules[target]
	rules[target] = rule
	return true


func set_rule(index: int, rule: Dictionary) -> bool:
	if index < 0 or index >= rules.size():
		return false
	rules[index] = rule
	return true


## A spec for AgentBuilder; extra keys (id, name, x, y) are merged in.
func build_spec(extra: Dictionary = {}) -> Dictionary:
	var spec := {
		"class": class_id,
		"level": level,
		"role": role,
		"talents": talents.duplicate(),
		"skills": learned.duplicate(),
		"slotted": slotted.duplicate(),
		"gear": _gear_with_legacy(),
		"rules": rules.duplicate(true),
		"consumables": consumables.duplicate(),
		"tactics": behaviours.filter(func(b): return Behaviours.is_tactic(str(b))),
		"opening_move": behaviours.has("opening_move"),
	}
	spec.merge(extra, true)
	return spec


## Adds an extra skill choice now (a legacy upgrade).
func grant_skill_offer() -> void:
	var offer := _make_offer()
	if not offer.is_empty():
		skill_offers.append(offer)


func _gear_with_legacy() -> Array:
	var gear: Array = equipped.values()
	if not legacy_mods.is_empty():
		gear.append({"id": "legacy", "slot": "legacy", "rarity": "standard", "stats": {}, "mods": legacy_mods.duplicate(true)})
	return gear


# --- Saving ------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {
		"class": class_id, "role": role, "level": level, "xp": xp,
		"talents": talents.duplicate(), "learned": learned.duplicate(), "slotted": slotted.duplicate(),
		"talent_points": talent_points, "skill_offers": skill_offers.duplicate(true),
		"equipped": equipped.duplicate(true), "bag": bag.duplicate(true),
		"rules": rules.duplicate(true), "rule_slots": rule_slots, "seed": _rng_seed,
		"legacy_mods": legacy_mods.duplicate(true),
		"consumables": consumables.duplicate(), "behaviours": behaviours.duplicate(),
		"consumable_slots": consumable_slots,
	}


static func from_dict(d: Dictionary) -> AgentProgress:
	var p := AgentProgress.new(str(d["class"]), str(d["role"]), int(d.get("seed", 1)))
	p.level = int(d["level"])
	p.xp = int(d["xp"])
	p.talents.assign(d.get("talents", []))
	p.learned.assign(d.get("learned", []))
	p.slotted.assign(d.get("slotted", []))
	p.talent_points = int(d.get("talent_points", 0))
	p.skill_offers = d.get("skill_offers", []).duplicate(true)
	p.equipped = d.get("equipped", {}).duplicate(true)
	p.bag = d.get("bag", []).duplicate(true)
	p.rules = d.get("rules", []).duplicate(true)
	p.rule_slots = int(d.get("rule_slots", DEFAULT_RULE_SLOTS))
	p.legacy_mods = (d.get("legacy_mods", []) as Array).duplicate(true)
	p.consumables = (d.get("consumables", []) as Array).duplicate()
	p.behaviours = (d.get("behaviours", []) as Array).duplicate()
	p.consumable_slots = int(d.get("consumable_slots", CONSUMABLE_SLOTS))
	return p


## Skills this agent can learn in its role: the ordinary ones and, from
## SIGNATURE_LEVEL, its signatures.
func _allowed() -> Array:
	return ClassKits.learnable(class_id, role) + ClassKits.signatures(class_id, role)


## Signatures not yet learned or on offer, once the agent is old enough.
func open_signatures() -> Array[String]:
	var open: Array[String] = []
	if level < SIGNATURE_LEVEL:
		return open
	var already_offered: Array = []
	for offer in skill_offers:
		already_offered.append_array(offer)
	for skill_id in ClassKits.signatures(class_id, role):
		var id := str(skill_id)
		if not learned.has(id) and not already_offered.has(id):
			open.append(id)
	return open


func _make_offer() -> Array[String]:
	var pool: Array[String] = []
	var already_offered: Array = []
	for offer in skill_offers:
		already_offered.append_array(offer)
	for skill_id in ClassKits.learnable(class_id, role):
		var id := str(skill_id)
		if not learned.has(id) and not already_offered.has(id):
			pool.append(id)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_rng_seed, class_id, level])
	var offer: Array[String] = []
	var signatures := open_signatures()
	if not signatures.is_empty():
		offer.append(signatures[rng.randi_range(0, signatures.size() - 1)])
	while offer.size() < OFFER_SIZE and not pool.is_empty():
		offer.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	return offer
