class_name AgentProgress
extends RefCounted
## The player's agent between fights: level, experience, talents, learned
## skills and which skills are slotted. Choices are only made here, between
## fights (decision 0006).

const MAX_LEVEL := 10
## Levels at which the agent is offered a choice of two new skills.
const SKILL_LEVELS: Array[int] = [2, 4, 6, 8, 10]
const OFFER_SIZE := 2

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

var _rng_seed: int = 1


func _init(class_name_id: String = "infiltrator", role_name: String = "", rng_seed: int = 1) -> void:
	class_id = class_name_id
	var kit := ClassKits.kit(class_id)
	role = role_name if role_name != "" else str(kit.get("default_role", "dps"))
	for skill_id in kit.get("core", []):
		slotted.append(str(skill_id))
	_rng_seed = rng_seed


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


func known_skills() -> Array[String]:
	var known: Array[String] = []
	for skill_id in ClassKits.kit(class_id).get("core", []):
		known.append(str(skill_id))
	known.append_array(learned)
	return known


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


## A spec for AgentBuilder; extra keys (id, name, x, y) are merged in.
func build_spec(extra: Dictionary = {}) -> Dictionary:
	var spec := {
		"class": class_id,
		"level": level,
		"role": role,
		"talents": talents.duplicate(),
		"skills": learned.duplicate(),
		"slotted": slotted.duplicate(),
	}
	spec.merge(extra, true)
	return spec


func _make_offer() -> Array[String]:
	var pool: Array[String] = []
	var already_offered: Array = []
	for offer in skill_offers:
		already_offered.append_array(offer)
	for skill_id in ClassKits.kit(class_id).get("learnable", []):
		var id := str(skill_id)
		if not learned.has(id) and not already_offered.has(id):
			pool.append(id)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_rng_seed, class_id, level])
	var offer: Array[String] = []
	while offer.size() < OFFER_SIZE and not pool.is_empty():
		offer.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	return offer
