extends GutTest
## Starting class kits and the agent builder (ticket 04).


func test_each_starting_class_has_a_full_kit() -> void:
	for class_id in ClassKits.STARTING:
		var kit := ClassKits.kit(class_id)
		assert_eq((kit["core"] as Array).size(), 3, class_id + " core skills")
		assert_eq((kit["learnable"] as Array).size(), 10, class_id + " learnable skills")
		assert_eq((kit["trees"] as Array).size(), 3, class_id + " talent trees")
		for tree in kit["trees"]:
			assert_eq((tree["talents"] as Array).size(), 10, "%s %s talents" % [class_id, tree["id"]])
			for t in tree["talents"]:
				assert_ne(str(t["description"]), "", "every talent explains itself")
		for skill_id in kit["skills"]:
			assert_ne(str(kit["skills"][skill_id].get("description", "")), "", skill_id + " explains itself")


func test_deeper_talent_tiers_need_points_in_the_tree() -> void:
	assert_true(ClassKits.can_take_talent("enforcer", [], "toughness"), "tier 1 is open")
	assert_false(ClassKits.can_take_talent("enforcer", [], "opportunists_shield_slam"), "tier 2 needs 2 points")
	assert_false(ClassKits.can_take_talent("enforcer", ["toughness", "cruelty"], "opportunists_shield_slam"), "points in another tree don't count")
	assert_true(ClassKits.can_take_talent("enforcer", ["toughness", "soaking_taunt"], "opportunists_shield_slam"))
	assert_true(ClassKits.is_valid_build("enforcer", ["toughness", "soaking_taunt", "opportunists_shield_slam", "improved_taunt"]))
	assert_false(ClassKits.is_valid_build("enforcer", ["shield_slam_talent"]), "capstone needs 8 points")


func test_levels_grow_health() -> void:
	var level_1 := AgentBuilder.build({"class": "enforcer", "level": 1})
	var level_10 := AgentBuilder.build({"class": "enforcer", "level": 10})
	assert_almost_eq(float(level_1["max_health"]), 2400.0, 0.01)
	assert_almost_eq(float(level_10["max_health"]), 4128.0, 0.01, "2400 x 1.72")


func test_talents_change_stats_and_skills() -> void:
	var plain := AgentBuilder.build({"class": "enforcer", "role": "tank"})
	var tough := AgentBuilder.build({"class": "enforcer", "role": "tank", "talents": ["toughness"]})
	assert_almost_eq(float(plain["armor"]), 600.0, 0.01, "500 armor x 1.2 for tanking")
	assert_almost_eq(float(tough["armor"]), 660.0, 0.01, "Toughness adds 10%")
	var sneaky := AgentBuilder.build({"class": "infiltrator", "skills": ["garrote"], "talents": ["improved_take_down", "improved_garrote"]})
	for ability in sneaky["abilities"]:
		if ability["id"] == "garrote":
			assert_almost_eq(float(ability["apply"]["amount"]), 22.5, 0.01, "18 x 1.25")
		if ability["id"] == "take_down":
			assert_almost_eq(float(ability["per_point"]), 51.75, 0.01, "45 x 1.15")


func test_capstone_talents_grant_a_skill() -> void:
	var talents := ["toughness", "soaking_taunt", "opportunists_shield_slam", "improved_taunt",
		"improved_shield_wall", "last_stand", "improved_revenge", "lingering_second_wind", "shield_slam_talent"]
	assert_true(ClassKits.is_valid_build("enforcer", talents))
	var tank := AgentBuilder.build({"class": "enforcer", "role": "tank", "level": 10, "talents": talents})
	var ids: Array = []
	for ability in tank["abilities"]:
		ids.append(ability["id"])
	assert_has(ids, "shield_slam")


func test_at_most_six_skills_are_slotted() -> void:
	var agent := AgentBuilder.build({"class": "infiltrator",
		"skills": ["backstab", "garrote", "evasion", "vanish", "sap"]})
	assert_eq((agent["abilities"] as Array).size(), 6)
