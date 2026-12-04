class_name Rewards
extends RefCounted
## Reward offers after a Mission or Elite (spec 002, tickets 03 and 04): one
## gear piece, one way to grow the plan (a skill or a behaviour) and one supply
## (a consumable or credits), each with a one-line reason; Elites add a second
## gear piece and never offer standard gear. Seeded, and weighted toward
## what suits the agent (see ticket 002/03's comments for the maths).

## Credits on offer: about the price of a standard Fence item, so taking the
## money is a real alternative to the gear.
const CREDITS := 40
const ELITE_CREDITS := 70
## Gear offers are the best of this many rolls for the agent's class.
const GEAR_CANDIDATES := 3
## Rarity weights (standard, field, classified, top secret) after an Elite:
## never standard, and rarer far more often (Slay the Spire's rare card
## chance goes from 3% after a normal fight to 10% after an elite).
const ELITE_RARITY_WEIGHTS: Array[int] = [0, 65, 30, 5]
## How much more likely a skill is to be offered when it fits the role, when
## it stops casts or stuns, and when one of the agent's rules already uses it.
const ROLE_FIT := 3.0
const CONTROL_FIT := 1.5
const RULE_FIT := 2.0
const ROLE_NAMES := {"tank": "tank", "healer": "healer", "dps": "damage"}
## Chance the plan offer is a behaviour rather than a skill, when both are left.
const BEHAVIOUR_SHARE := 0.5
## Chance the supply offer is a consumable rather than credits, when a slot is
## free (Slay the Spire drops a potion after 40% of fights).
const CONSUMABLE_SHARE := 0.4
## Chance a skill reward is a signature skill, once the agent can learn one
## (Slay the Spire's rare card: 3% after a fight, 10% after an elite; ours is
## a little higher because a run sees fewer skill rewards than card rewards).
const SIGNATURE_CHANCE := 0.08
const ELITE_SIGNATURE_CHANCE := 0.2


static func offers(p: AgentProgress, offer_seed: int, elite: bool, item_level: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(hash([offer_seed, "reward"]))
	var found: Array = [_gear_offer(p, rng, elite, item_level)]
	var skill := _skill_offer(p, rng, elite)
	var behaviour := _behaviour_offer(p, rng)
	var plan := skill
	if behaviour.is_empty() == false and (skill.is_empty() or rng.randf() < BEHAVIOUR_SHARE):
		plan = behaviour
	found.append(plan if not plan.is_empty() else _gear_offer(p, rng, elite, item_level))
	var consumable := _consumable_offer(p, rng)
	if not consumable.is_empty() and rng.randf() < CONSUMABLE_SHARE:
		found.append(consumable)
	else:
		var amount := ELITE_CREDITS if elite else CREDITS
		found.append({"kind": "credits", "amount": amount,
			"reason": "Money for the Fence (a Field item costs %d)" % Fence.PRICES["field"]})
	if elite:
		found.append(_gear_offer(p, rng, elite, item_level))
	return found


## A short title for an offer, for buttons and logs.
static func title(offer: Dictionary) -> String:
	match str(offer["kind"]):
		"gear":
			return Items.describe(offer["item"])
		"skill":
			return "Skill: " + str(offer["name"])
		"behaviour":
			return Behaviours.name_of(str(offer["behaviour"]))
		"consumable":
			return "Consumable: " + str(offer["name"])
		_:
			return "%d credits" % int(offer["amount"])


# --- Gear ---------------------------------------------------------------------------

static func _gear_offer(p: AgentProgress, rng: RandomNumberGenerator, elite: bool, item_level: int) -> Dictionary:
	var rarity := _roll(rng, ELITE_RARITY_WEIGHTS) if elite else _roll(rng, Items.RARITY_WEIGHTS)
	var best: Dictionary = {}
	for i in GEAR_CANDIDATES:
		var item := Items.generate(rng, item_level, rarity, "", p.class_id)
		if best.is_empty() or p.upgrade_score(item) > p.upgrade_score(best):
			best = item
	return {"kind": "gear", "item": best, "reason": gear_reason(p, best)}


static func gear_reason(p: AgentProgress, item: Dictionary) -> String:
	var text := _gear_verdict(p, item)
	if item.has("trick"):
		var why := Tricks.reason(item["trick"], p)
		text += ". Trick: %s%s" % [str(item["trick"]["text"]), " (" + why + ")" if why != "" else ""]
	return text


static func _gear_verdict(p: AgentProgress, item: Dictionary) -> String:
	var slot_name := str(Items.SLOT_NAMES[item["slot"]])
	var worn: Dictionary = p.equipped.get(str(item["slot"]), {})
	var gain := p.upgrade_score(item)
	if gain <= 0.0:
		return "Not better than your %s; worth credits at the Fence" % str(worn.get("name", slot_name))
	if worn.is_empty():
		return "Fills your empty %s slot" % slot_name
	return "Beats your %s (+%d by your class's stats)" % [str(worn["name"]), roundi(gain)]


static func _roll(rng: RandomNumberGenerator, weights: Array) -> String:
	var total := 0
	for w in weights:
		total += int(w)
	var roll := rng.randi_range(1, total)
	for i in weights.size():
		roll -= int(weights[i])
		if roll <= 0:
			return Items.RARITIES[i]
	return Items.RARITIES[0]


# --- Behaviours and consumables --------------------------------------------------------

static func _behaviour_offer(p: AgentProgress, rng: RandomNumberGenerator) -> Dictionary:
	var pool: Array = []
	var weights: Array = []
	for id in Behaviours.CONDITIONS.keys() + Behaviours.TACTICS.keys() + Behaviours.HABITS.keys():
		if p.behaviours.has(id):
			continue
		if Behaviours.is_habit(str(id)) and not Behaviours.habit_useful(p, str(id)):
			continue
		pool.append(id)
		weights.append(ROLE_FIT if Behaviours.fits(str(id)).has(p.role) else 1.0)
	if pool.is_empty():
		return {}
	var id := str(pool[_weighted(rng, weights)])
	return {"kind": "behaviour", "behaviour": id, "name": Behaviours.name_of(id), "reason": behaviour_reason(p, id)}


static func behaviour_reason(p: AgentProgress, id: String) -> String:
	var kind := "New tactic" if Behaviours.is_tactic(id) else ("New habit" if Behaviours.is_habit(id) else "New rule condition")
	var text := "%s: %s" % [kind, Behaviours.description(id)]
	if Behaviours.is_tactic(id):
		text += " Comes with a rule to use it."
	elif Behaviours.fits(id).has(p.role):
		text += " Suits a %s." % ROLE_NAMES.get(p.role, p.role)
	return text


static func _consumable_offer(p: AgentProgress, rng: RandomNumberGenerator) -> Dictionary:
	if p.consumables.size() >= p.consumable_slots:
		return {}
	var pool := Behaviours.consumables_for(p)
	if pool.is_empty():
		return {}
	var weights: Array = []
	for id in pool:
		weights.append(float(Behaviours.CONSUMABLES[id]["weight"]))
	var id := str(pool[_weighted(rng, weights)])
	var c: Dictionary = Behaviours.CONSUMABLES[id]
	return {"kind": "consumable", "consumable": id, "name": str(c["name"]),
		"reason": "%s Its rule %s." % [str(c["description"]), str(c["rule_text"])]}


static func _weighted(rng: RandomNumberGenerator, weights: Array) -> int:
	var total := 0.0
	for w in weights:
		total += float(w)
	var roll := rng.randf() * total
	for i in weights.size():
		roll -= float(weights[i])
		if roll <= 0.0:
			return i
	return weights.size() - 1


# --- Skills -------------------------------------------------------------------------

static func _skill_offer(p: AgentProgress, rng: RandomNumberGenerator, elite: bool = false) -> Dictionary:
	var signatures := p.open_signatures()
	if not signatures.is_empty() and rng.randf() < (ELITE_SIGNATURE_CHANCE if elite else SIGNATURE_CHANCE):
		var sig := str(signatures[rng.randi_range(0, signatures.size() - 1)])
		var sig_data: Dictionary = ClassKits.kit(p.class_id)["skills"][sig]
		return {"kind": "skill", "skill": sig, "name": str(sig_data["name"]),
			"reason": "A signature skill: " + str(sig_data["description"])}
	var pending: Array = []
	for offer in p.skill_offers:
		pending.append_array(offer)
	var pool: Array = []
	var weights: Array = []
	for skill_id in ClassKits.learnable(p.class_id, p.role):
		var id := str(skill_id)
		if p.learned.has(id) or pending.has(id):
			continue
		var w := 1.0
		var fit := skill_role(p.class_id, id)
		if fit == p.role:
			w *= ROLE_FIT
		elif fit == "control":
			w *= CONTROL_FIT
		if _rule_using(p, id) != "":
			w *= RULE_FIT
		pool.append(id)
		weights.append(w)
	if pool.is_empty():
		return {}
	var total := 0.0
	for w in weights:
		total += float(w)
	var roll := rng.randf() * total
	var chosen := str(pool[pool.size() - 1])
	for i in pool.size():
		roll -= float(weights[i])
		if roll <= 0.0:
			chosen = str(pool[i])
			break
	var data: Dictionary = ClassKits.kit(p.class_id)["skills"][chosen]
	return {"kind": "skill", "skill": chosen, "name": str(data["name"]), "reason": skill_reason(p, chosen)}


## What a skill is for: "tank" (taunts, damage reduction, self-healing,
## weakening enemies), "healer" (healing others, cleansing, reviving),
## "control" (interrupts and stuns) or "dps".
static func skill_role(class_id: String, skill_id: String) -> String:
	var s: Dictionary = ClassKits.kit(class_id).get("skills", {}).get(skill_id, {})
	var effect := str(s.get("effect", "damage"))
	var target := str(s.get("target", "enemy"))
	var kind := str(s.get("apply", {}).get("kind", ""))
	if effect in ["interrupt"] or kind == "stun":
		return "control"
	if effect in ["taunt"] or kind == "damage_taken" and target == "self" or kind == "damage_done" and s.has("radius"):
		return "tank"
	if effect == "heal" and target == "self":
		return "tank"
	if effect in ["heal", "dispel", "cleanse", "revive", "shield"] or kind in ["hot", "absorb", "shield"] or target == "ally":
		return "healer"
	return "dps"


static func skill_reason(p: AgentProgress, skill_id: String) -> String:
	var data: Dictionary = ClassKits.kit(p.class_id)["skills"][skill_id]
	var rule := _rule_using(p, skill_id)
	if rule != "":
		return "Your rule \"%s\" uses it: %s" % [rule, str(data["description"])]
	var fit := skill_role(p.class_id, skill_id)
	if fit == p.role:
		return "A %s skill: %s" % [ROLE_NAMES.get(fit, fit), str(data["description"])]
	if fit == "control":
		return "Stops the enemy: %s" % str(data["description"])
	return str(data["description"])


static func _rule_using(p: AgentProgress, skill_id: String) -> String:
	for rule in p.rules:
		if str(rule.get("use", "")) == skill_id:
			return str(rule.get("label", skill_id))
	return ""
