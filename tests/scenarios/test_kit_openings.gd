extends GutTest
## Spec 003, ticket 03: every class sets up and exploits openings, roles
## cover each other's holes, and effects are big and short.


func _skills(class_id: String) -> Dictionary:
	return ClassKits.kit(class_id)["skills"]


func _setups_of(opening: String) -> Array:
	var found: Array = []
	for class_id in ClassKits.ALL:
		for s in _skills(class_id).values():
			if str(s.get("opens", "")) == opening and not found.has(class_id):
				found.append(class_id)
	return found


func _exploits_of(opening: String) -> Array:
	var found: Array = []
	for class_id in ClassKits.ALL:
		for s in _skills(class_id).values():
			if str(s.get("exploits", "")) == opening and not found.has(class_id):
				found.append(class_id)
	return found


func test_every_opening_is_set_up_by_two_classes_in_two_roles() -> void:
	for opening in Openings.IDS:
		var classes := _setups_of(opening)
		var roles := {}
		for class_id in classes:
			roles[str(ClassKits.kit(class_id)["default_role"])] = true
		assert_gte(classes.size(), 2, "%s setups: %s" % [opening, classes])
		assert_gte(roles.size(), 2, "%s setups cover roles %s" % [opening, roles.keys()])


func test_every_opening_is_exploited_by_two_classes() -> void:
	for opening in Openings.IDS:
		assert_gte(_exploits_of(opening).size(), 2, "%s exploits: %s" % [opening, _exploits_of(opening)])


func test_every_class_has_a_setup_and_an_exploit() -> void:
	for class_id in ClassKits.ALL:
		var opens := false
		var exploits := false
		for s in _skills(class_id).values():
			opens = opens or str(s.get("opens", "")) != ""
			exploits = exploits or str(s.get("exploits", "")) != ""
		assert_true(opens, class_id + " sets up an opening")
		assert_true(exploits, class_id + " exploits an opening")


func test_openings_named_in_kits_exist() -> void:
	for class_id in ClassKits.ALL:
		for id in _skills(class_id):
			var s: Dictionary = _skills(class_id)[id]
			for key in ["opens", "exploits"]:
				if s.has(key):
					assert_true(Openings.exists(str(s[key])), "%s.%s: %s" % [class_id, id, s[key]])
			if s.has("exploits"):
				assert_gt(float(s.get("exploit", {}).get("damage", 1.0)), 1.0, "%s.%s pays off" % [class_id, id])


func test_no_buff_or_debuff_of_15_percent_or_less_remains() -> void:
	for class_id in ClassKits.ALL:
		for id in _skills(class_id):
			var apply: Dictionary = _skills(class_id)[id].get("apply", {})
			if str(apply.get("kind", "")) in ["damage_taken", "damage_done", "healing_taken"]:
				assert_gt(absf(float(apply["amount"]) - 1.0), 0.15, "%s.%s is %s" % [class_id, id, apply["amount"]])


func test_every_healer_has_a_big_single_heal() -> void:
	for class_id in ClassKits.ALL:
		if not ClassKits.roles(class_id).has("healer"):
			continue
		var big := false
		for s in _skills(class_id).values():
			var single: bool = str(s.get("effect", "")) == "heal" and float(s.get("radius", 0.0)) == 0.0 \
				and str(s.get("target", "ally")) == "ally"
			if single and (float(s.get("amount", 0.0)) >= 700.0 or float(s.get("of_max", 0.0)) >= 0.4):
				big = true
		assert_true(big, class_id + " has a big single heal")


func test_skill_descriptions_name_the_openings() -> void:
	for class_id in ClassKits.ALL:
		for s in _skills(class_id).values():
			for key in ["opens", "exploits"]:
				if s.has(key):
					assert_string_contains(str(s["description"]), Openings.name_of(str(s[key])))


func test_a_tank_sets_up_a_damage_dealers_take_down() -> void:
	var dummy := {"id": "E", "name": "Dummy", "team": "enemies", "max_health": 1000000.0, "x": 2.0}
	var enc := Encounter.new({"units": [
		AgentBuilder.build({"class": "enforcer", "id": "T", "role": "tank", "skills": ["thunderclap"], "x": 1.0,
			"rules": [{"when": "always", "use": "thunderclap", "label": "Thunderclap"},
				{"when": "always", "use": "hammer_fist", "label": "Hammer Fist"}]}),
		AgentBuilder.build({"class": "infiltrator", "id": "I", "role": "dps", "x": 1.5}), dummy]}, 1)
	enc.step_seconds(40.0)
	var across := enc.events_of_type("combo").filter(func(e): return e["setup"] == "T" and e["source"] == "I")
	assert_gt(across.size(), 0, "the Enforcer knocks it off balance, the Infiltrator takes it down")
