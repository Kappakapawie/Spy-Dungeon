class_name Items
extends RefCounted
## Gear: eight slots, four rarities, six stats. Items are plain dictionaries:
## {id, name, slot, rarity, item_level, stats: {stat: points}, weapon_damage?}.
##
## What a stat point does (applied in AgentBuilder):
##   might      +1 power for adrenaline and focus users
##   intellect  +1 power and +5 maximum mana for mana users
##   precision  +0.1% critical chance
##   stamina    +10 maximum health
##   armor      +5 armor
##   wits       +0.2 mana per second

const SLOTS: Array[String] = ["weapon", "off_hand", "head", "chest", "hands", "legs", "feet", "gadget"]
const SLOT_NAMES := {
	"weapon": "Weapon", "off_hand": "Off-hand", "head": "Head", "chest": "Chest",
	"hands": "Hands", "legs": "Legs", "feet": "Feet", "gadget": "Gadget",
}
const RARITIES: Array[String] = ["standard", "field", "classified", "top_secret"]
const RARITY_NAMES := {"standard": "Standard", "field": "Field", "classified": "Classified", "top_secret": "Top Secret"}
const RARITY_COLORS := {
	"standard": Color("d8d8d8"), "field": Color("5fd35f"), "classified": Color("4f9bff"), "top_secret": Color("c06bff"),
}
## Chance weights for world drops, in RARITIES order.
const RARITY_WEIGHTS: Array[int] = [60, 30, 9, 1]
## Rarities that always carry a trick (spec 003, ticket 07).
const TRICK_RARITIES: Array[String] = ["classified", "top_secret"]
const RARITY_BUDGET := {"standard": 1.0, "field": 1.3, "classified": 1.7, "top_secret": 2.2}
const SLOT_BUDGET := {
	"weapon": 1.4, "chest": 1.2, "legs": 1.1, "head": 1.0,
	"off_hand": 0.8, "hands": 0.8, "feet": 0.8, "gadget": 0.9,
}
## Stat points per item level before slot and rarity.
const POINTS_PER_LEVEL := 6.0
const WEAPON_DAMAGE_PER_LEVEL := 4.0

## Which stats can roll on each slot.
const SLOT_STATS := {
	"weapon": ["might", "intellect", "precision"],
	"off_hand": ["armor", "stamina", "intellect", "wits"],
	"head": ["stamina", "intellect", "might", "precision"],
	"chest": ["armor", "stamina", "might", "intellect"],
	"hands": ["precision", "might", "wits"],
	"legs": ["armor", "stamina", "might", "intellect"],
	"feet": ["stamina", "armor", "wits"],
	"gadget": ["precision", "wits", "intellect", "might"],
}
const BASE_NAMES := {
	"weapon": ["Switchblade", "Silenced Pistol", "Sword Cane", "Brass Knuckles", "Poison Pen", "Garrote Wire"],
	"off_hand": ["Armored Briefcase", "Cigarette Case", "Field Radio", "Pocket Codebook"],
	"head": ["Fedora", "Beret", "Night-Vision Goggles", "Trilby"],
	"chest": ["Trench Coat", "Dinner Jacket", "Kevlar Vest", "Diplomat's Waistcoat"],
	"hands": ["Leather Gloves", "Lockpick Gloves", "Signet Ring"],
	"legs": ["Tailored Trousers", "Cargo Trousers", "Pinstripe Slacks"],
	"feet": ["Oxfords", "Crepe-Soled Shoes", "Climbing Boots"],
	"gadget": ["Lipstick Pistol", "Pocket Watch", "Microfilm Camera", "Cufflink Transmitter"],
}
const SUFFIXES: Array[String] = [
	"of the Night Train", "of the Orient", "of the Iron Curtain", "of the Dead Drop",
	"of the Embassy", "of Monte Carlo", "of the Cold War", "of the Double Agent",
]


## A random item. Leave rarity or slot empty to roll them.
## Classified and Top Secret items roll a trick that fits the slot and, when
## class_id is given, the class (spec 003).
static func generate(rng: RandomNumberGenerator, item_level: int, rarity: String = "", slot: String = "", class_id: String = "") -> Dictionary:
	if slot == "":
		slot = SLOTS[rng.randi_range(0, SLOTS.size() - 1)]
	if rarity == "":
		rarity = _roll_rarity(rng)
	var budget := POINTS_PER_LEVEL * item_level * float(SLOT_BUDGET[slot]) * float(RARITY_BUDGET[rarity])
	var pool: Array = (SLOT_STATS[slot] as Array).duplicate()
	var stat_count := 2 if rarity in ["standard", "field"] else 3
	var chosen: Array = []
	while chosen.size() < stat_count and not pool.is_empty():
		chosen.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	# The first stat gets half the budget; the rest share the other half.
	var stats := {}
	for i in chosen.size():
		var share := 0.5 if i == 0 else 0.5 / float(chosen.size() - 1)
		stats[chosen[i]] = maxi(1, roundi(budget * share))
	var base_names: Array = BASE_NAMES[slot]
	var item_name := str(base_names[rng.randi_range(0, base_names.size() - 1)])
	if rarity != "standard":
		item_name += " " + SUFFIXES[rng.randi_range(0, SUFFIXES.size() - 1)]
	var item := {
		"id": "item_%d" % rng.randi(),
		"name": item_name,
		"slot": slot,
		"rarity": rarity,
		"item_level": item_level,
		"stats": stats,
	}
	if slot == "weapon":
		item["weapon_damage"] = roundi(WEAPON_DAMAGE_PER_LEVEL * item_level * float(RARITY_BUDGET[rarity]))
	if rarity in TRICK_RARITIES:
		var trick := Tricks.roll(rng, slot, class_id)
		if not trick.is_empty():
			item["trick"] = trick
	return item


## How good an item is for a class, using the class's stat weights.
static func score(item: Dictionary, class_id: String) -> float:
	if item.is_empty():
		return 0.0
	var weights: Dictionary = ClassKits.kit(class_id).get("stat_weights", {})
	var total := 0.0
	var stats: Dictionary = item.get("stats", {})
	for stat in stats:
		total += float(stats[stat]) * float(weights.get(stat, 0.0))
	total += float(item.get("weapon_damage", 0)) * float(weights.get("weapon_damage", 0.0))
	if item.has("trick"):
		total += Tricks.score(item["trick"], total, class_id)
	return total


## "Field Trench Coat of the Orient · Chest · +12 Armor, +7 Stamina"
static func describe(item: Dictionary) -> String:
	var parts: Array[String] = []
	var stats: Dictionary = item.get("stats", {})
	for stat in stats:
		parts.append("+%d %s" % [int(stats[stat]), str(stat).capitalize()])
	if item.has("weapon_damage"):
		parts.append("%d weapon damage" % int(item["weapon_damage"]))
	if item.has("bonus"):
		parts.append(str(item["bonus"]))
	if item.has("trick"):
		parts.append("Trick: " + str(item["trick"]["text"]))
	return "%s %s · %s · %s" % [RARITY_NAMES[item["rarity"]], str(item["name"]), SLOT_NAMES[item["slot"]], ", ".join(parts)]


## An item against what's worn in its slot (spec 005): {slot, empty (nothing
## worn), lines: [{stat, value, change}] in the order the stats read, with
## stats only the worn item had as losses, trick, worn_trick}. weapon_damage
## counts as a stat.
static func compare(item: Dictionary, worn: Dictionary) -> Dictionary:
	var mine := _stat_map(item)
	var theirs := _stat_map(worn)
	var lines: Array = []
	for stat in mine:
		lines.append({"stat": stat, "value": int(mine[stat]), "change": int(mine[stat]) - int(theirs.get(stat, 0))})
	for stat in theirs:
		if not mine.has(stat):
			lines.append({"stat": stat, "value": 0, "change": -int(theirs[stat])})
	return {
		"slot": str(item.get("slot", "")),
		"empty": worn.is_empty(),
		"lines": lines,
		"trick": str(item.get("trick", {}).get("text", "")),
		"worn_trick": str(worn.get("trick", {}).get("text", "")),
	}


static func _stat_map(item: Dictionary) -> Dictionary:
	var stats: Dictionary = item.get("stats", {}).duplicate()
	if item.has("weapon_damage"):
		stats["weapon_damage"] = int(item["weapon_damage"])
	return stats


## A stat's name for the screen: "Armor", "Weapon damage".
static func stat_name(stat: String) -> String:
	return "Weapon damage" if stat == "weapon_damage" else stat.capitalize()


static func _roll_rarity(rng: RandomNumberGenerator) -> String:
	var total := 0
	for w in RARITY_WEIGHTS:
		total += w
	var roll := rng.randi_range(1, total)
	for i in RARITIES.size():
		roll -= RARITY_WEIGHTS[i]
		if roll <= 0:
			return RARITIES[i]
	return RARITIES[0]
