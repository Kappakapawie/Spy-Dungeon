class_name ClassKits
extends RefCounted
## Loads class kits from data/classes/<id>.json and answers questions about
## them (talent tiers, skills). Kits are plain data the creator can edit.

const STARTING: Array[String] = ["enforcer", "confessor", "infiltrator"]
const ALL: Array[String] = ["enforcer", "confessor", "infiltrator", "diplomat", "tracker",
	"quartermaster", "chemist", "blackmailer", "chameleon"]
## Hybrids do this much less in a role than a pure class (decision 0034).
const HYBRID_TAX := 0.9
## Points needed in a tree before a talent of tier N can be taken: 2 x (N - 1).
const POINTS_PER_TIER := 2

static var _cache: Dictionary = {}


static func kit(class_id: String) -> Dictionary:
	if not _cache.has(class_id):
		var path := "res://data/classes/%s.json" % class_id
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null:
			push_error("Missing class kit: " + path)
			return {}
		var parsed: Variant = JSON.parse_string(file.get_as_text())
		if not parsed is Dictionary:
			push_error("Class kit is not valid JSON: " + path)
			return {}
		_describe_openings(parsed)
		_cache[class_id] = parsed
	return _cache[class_id]


## Every skill that sets up or exploits an opening says so in its
## description, so offers and the level-up screen name it (spec 003).
static func _describe_openings(k: Dictionary) -> void:
	for skill in k.get("skills", {}).values():
		var text := str(skill.get("description", ""))
		var opens := str(skill.get("opens", ""))
		if opens != "" and not text.contains(Openings.name_of(opens)):
			text += " Leaves it %s." % Openings.name_of(opens)
		var exploits := str(skill.get("exploits", ""))
		if exploits != "" and not text.contains(Openings.name_of(exploits)):
			var damage := float(skill.get("exploit", {}).get("damage", 1.0))
			text += " On a %s enemy: %s damage." % [Openings.name_of(exploits), ("%.1fx" % damage).replace(".0x", "x")]
		skill["description"] = text.strip_edges()


## Roles the class can take, default first.
static func roles(class_id: String) -> Array:
	var k := kit(class_id)
	var found: Array = [str(k.get("default_role", "dps"))]
	for role in k.get("roles", {}):
		if not found.has(role):
			found.append(role)
	return found


## Core skills for a role (some classes, like the Chameleon, change kit with role).
static func core(class_id: String, role: String) -> Array:
	var k := kit(class_id)
	return k.get("roles", {}).get(role, {}).get("core", k.get("core", []))


static func learnable(class_id: String, role: String) -> Array:
	var k := kit(class_id)
	return k.get("roles", {}).get(role, {}).get("learnable", k.get("learnable", []))


## Signature skills (spec 003): one or two per class, three to four times its
## usual hit, offered from mid levels and as rare rewards.
static func signatures(class_id: String, role: String) -> Array:
	var k := kit(class_id)
	return k.get("roles", {}).get(role, {}).get("signatures", k.get("signatures", []))


static func default_rules(class_id: String, role: String) -> Array:
	return kit(class_id).get("roles", {}).get(role, {}).get("rules", [])


## The talent's data with its tree id added, or an empty dictionary.
static func talent(class_id: String, talent_id: String) -> Dictionary:
	for tree in kit(class_id).get("trees", []):
		for t in tree["talents"]:
			if t["id"] == talent_id:
				var found: Dictionary = (t as Dictionary).duplicate(true)
				found["tree"] = tree["id"]
				return found
	return {}


static func points_in_tree(class_id: String, chosen: Array, tree_id: String) -> int:
	var points := 0
	for talent_id in chosen:
		if str(talent(class_id, str(talent_id)).get("tree", "")) == tree_id:
			points += 1
	return points


static func can_take_talent(class_id: String, chosen: Array, talent_id: String) -> bool:
	if chosen.has(talent_id):
		return false
	var t := talent(class_id, talent_id)
	if t.is_empty():
		return false
	var needed := POINTS_PER_TIER * (int(t["tier"]) - 1)
	return points_in_tree(class_id, chosen, str(t["tree"])) >= needed


## True if the talents could have been taken one by one in this order.
static func is_valid_build(class_id: String, talents: Array) -> bool:
	var taken: Array = []
	for talent_id in talents:
		if not can_take_talent(class_id, taken, str(talent_id)):
			return false
		taken.append(talent_id)
	return true
