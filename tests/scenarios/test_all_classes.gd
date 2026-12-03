extends GutTest
## The six classes beyond the starting three, hybrids and pets (ticket 10).


func _ids(unit: Dictionary) -> Array:
	var ids: Array = []
	for ability in unit["abilities"]:
		ids.append(ability["id"])
	return ids


func _dummy(extra: Dictionary = {}) -> Dictionary:
	var d := {"id": "D", "name": "Dummy", "team": "enemies", "max_health": 100000.0, "x": 3.0,
		"weapon_damage": 40.0, "weapon_speed": 2.0}
	d.merge(extra, true)
	return d


func test_every_class_has_a_full_kit_for_each_role() -> void:
	assert_eq(ClassKits.ALL.size(), 9)
	for class_id in ClassKits.ALL:
		var kit := ClassKits.kit(class_id)
		assert_false(kit.is_empty(), class_id + " loads")
		assert_eq((kit["trees"] as Array).size(), 3, class_id + " talent trees")
		for tree in kit["trees"]:
			assert_eq((tree["talents"] as Array).size(), 10, "%s %s talents" % [class_id, tree["id"]])
		for role in ClassKits.roles(class_id):
			assert_eq(ClassKits.core(class_id, str(role)).size(), 3, "%s %s core" % [class_id, role])
			assert_eq(ClassKits.learnable(class_id, str(role)).size(), 10, "%s %s learnable" % [class_id, role])
			var unit := AgentBuilder.build({"class": class_id, "role": role, "level": 5})
			assert_eq((unit["abilities"] as Array).size(), 3, "%s %s builds" % [class_id, role])
			assert_eq((unit["rules"] as Array).size(), 4, "%s %s default rules" % [class_id, role])


func test_every_class_can_fill_all_three_trees_in_order() -> void:
	for class_id in ClassKits.ALL:
		var p := AgentProgress.new(class_id, "", 3)
		p.gain_xp(100000)
		Autopilot.choose(p)
		assert_true(ClassKits.is_valid_build(class_id, p.talents), class_id + " build is valid")
		var unit := AgentBuilder.build(p.build_spec())
		assert_gt((unit["abilities"] as Array).size(), 3, class_id + " learned skills")


func test_hybrids_have_three_roles_and_pure_classes_one_or_two() -> void:
	assert_eq(ClassKits.roles("diplomat").size(), 3)
	assert_eq(ClassKits.roles("chameleon").size(), 3)
	assert_eq(ClassKits.roles("quartermaster").size(), 2)
	assert_eq(ClassKits.roles("tracker"), ["dps"])


func test_hybrids_pay_a_ten_percent_tax() -> void:
	var diplomat := AgentBuilder.build({"class": "diplomat", "role": "healer"})
	for ability in diplomat["abilities"]:
		if ability["id"] == "holy_word":
			assert_almost_eq(float(ability["amount"]), 216.0, 0.01, "240 x 0.9")
	var tank := AgentBuilder.build({"class": "diplomat", "role": "tank"})
	assert_almost_eq(float(tank["armor"]), 432.0, 0.01, "400 x 1.2 for tanking x 0.9 tax")


func test_a_chameleon_changes_kit_with_its_role() -> void:
	var p := AgentProgress.new("chameleon", "healer", 1)
	assert_has(p.slotted, "rejuvenation")
	assert_true(p.set_role("tank"))
	assert_has(p.slotted, "maul")
	assert_does_not_have(p.slotted, "rejuvenation")
	var bear := AgentBuilder.build(p.build_spec())
	assert_eq(str(bear["resource"]), "adrenaline", "tank cover runs on adrenaline")
	assert_false(p.set_role("pilot"), "unknown roles are refused")


func test_a_hybrid_player_can_change_role_at_the_briefing() -> void:
	var run := RunState.start("diplomat", "healer", 7)
	assert_true(run.change_player_role("tank"))
	var roles := {}
	roles[run.player.role] = 1
	for mate in run.teammates:
		roles[mate["role"]] = int(roles.get(mate["role"], 0)) + 1
	assert_eq(roles, {"tank": 1, "healer": 1, "dps": 3}, "the team reshuffles around the new role")
	var pure := RunState.start("tracker", "", 7)
	assert_false(pure.change_player_role("tank"), "pure classes can't switch")


func test_teammates_come_from_all_nine_classes() -> void:
	var seen := {}
	for run_seed in 20:
		var run := RunState.start("enforcer", "", run_seed)
		for mate in run.teammates:
			seen[mate["class"]] = true
	for class_id in ["confessor", "infiltrator", "tracker", "chemist", "blackmailer"]:
		assert_true(seen.has(class_id), class_id + " shows up as a teammate")
	var run := RunState.start("chemist", "", 2)
	var enc := Encounter.new(run.next_fight_setup(), 2)
	for u in enc.units:
		if u.team == SimUnit.Team.AGENTS:
			assert_ne(u.class_id, "marksman", "no placeholders left")


func test_a_tracker_calls_its_dog() -> void:
	var enc := Encounter.new({"units": [
		AgentBuilder.build({"class": "tracker", "id": "T", "x": -10.0}), _dummy()]}, 1)
	enc.step_seconds(3.0)
	assert_eq(enc.events_of_type("summoned").size(), 1, "the dog comes once")
	var dog: SimUnit = null
	for u in enc.units:
		if u.is_pet:
			dog = u
	assert_not_null(dog)
	assert_eq(dog.team, SimUnit.Team.AGENTS)


func test_a_team_with_only_a_pet_left_has_wiped() -> void:
	var enc := Encounter.new({"units": [
		AgentBuilder.build({"class": "tracker", "id": "T", "x": -10.0}), _dummy()]}, 1)
	enc.step_seconds(2.0)
	enc.unit("T").health = 0.0
	enc.unit("T").downed = true
	enc.step_seconds(0.2)
	assert_eq(enc.outcome, Encounter.Outcome.WIPE, "a dog alone doesn't keep the fight going")


func test_pets_damage_counts_for_their_owner() -> void:
	var enc := Encounter.new({"units": [
		AgentBuilder.build({"class": "tracker", "id": "T", "x": -10.0}), _dummy()]}, 1)
	enc.step_seconds(20.0)
	var summary := FightReport.summarize(enc, "T")
	assert_eq((summary["agents"] as Dictionary).size(), 1, "the dog has no row of its own")
	var bites := 0
	for e in enc.events_of_type("damage"):
		if e["ability"] == "bite":
			bites += 1
	assert_gt(bites, 0, "the dog bites")


func test_tranquilizer_dart_strips_an_enrage() -> void:
	var enc := Encounter.new({"units": [
		AgentBuilder.build({"class": "tracker", "id": "T", "x": -10.0, "skills": ["tranquilizer_dart"]}),
		_dummy()]}, 1)
	enc.step_seconds(0.5)
	enc._apply_effect(enc.unit("D"), SimEffect.from_dict({"id": "enraged", "name": "Enraged", "kind": "damage_done",
		"amount": 1.5, "duration": 60, "harmful": false}, "D"))
	enc.step_seconds(3.0)
	assert_false(enc.unit("D").has_effect("enraged"), "the enrage is gone")


func test_insurance_policy_brings_the_tank_back_up() -> void:
	var enc := Encounter.new({"units": [
		AgentBuilder.build({"class": "enforcer", "id": "E", "role": "tank", "x": 2.0}),
		AgentBuilder.build({"class": "blackmailer", "id": "B", "x": -10.0, "skills": ["insurance_policy"]}),
		_dummy()]}, 1)
	enc.step_seconds(3.0)
	assert_true(enc.unit("E").has_effect("insurance_policy"), "the tank is insured")
	enc.unit("E").health = 1.0
	enc.step_seconds(3.0)
	assert_false(enc.unit("E").downed, "the policy paid out")


func test_a_quartermaster_backup_plan_gets_itself_back_up() -> void:
	var enc := Encounter.new({"units": [
		AgentBuilder.build({"class": "enforcer", "id": "E", "role": "tank", "x": 2.0}),
		AgentBuilder.build({"class": "quartermaster", "id": "Q", "role": "healer", "x": -10.0}),
		_dummy()]}, 1)
	enc.step_seconds(3.0)
	assert_true(enc.unit("Q").has_effect("backup_plan"), "the plan is ready")
	enc.unit("Q").health = 1.0
	enc.step_seconds(3.0)
	assert_false(enc.unit("Q").downed, "the Quartermaster got back up")


func test_a_chameleon_rebirths_a_fallen_ally_mid_fight() -> void:
	var enc := Encounter.new({"units": [
		AgentBuilder.build({"class": "enforcer", "id": "E", "role": "tank", "x": 2.0}),
		AgentBuilder.build({"class": "chameleon", "id": "C", "role": "healer", "x": -10.0, "skills": ["rebirth"]}),
		_dummy()]}, 1)
	enc.step_seconds(1.0)
	enc.unit("E").health = 0.0
	enc.unit("E").downed = true
	enc.step_seconds(4.0)
	assert_false(enc.unit("E").downed, "Rebirth works in combat")


func test_every_class_can_play_a_fight() -> void:
	for class_id in ClassKits.ALL:
		var run := RunState.start(class_id, "", 11)
		var enc := Encounter.new(run.next_fight_setup(), 11)
		assert_ne(enc.run(300.0), Encounter.Outcome.TIMEOUT, class_id + " fight finishes")
