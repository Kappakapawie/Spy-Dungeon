class_name ClassKits
extends RefCounted
## Loads class kits from data/classes/<id>.json and answers questions about
## them (talent tiers, skills). Kits are plain data the creator can edit.

const STARTING: Array[String] = ["enforcer", "confessor", "infiltrator"]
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
		_cache[class_id] = parsed
	return _cache[class_id]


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
