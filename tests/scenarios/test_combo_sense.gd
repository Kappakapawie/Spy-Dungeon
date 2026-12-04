extends GutTest
## Spec 003, ticket 08: agents use what they learn, wait to cash in a
## teammate's opening, and AI picks favour pieces that fit the team.


func _dummy(extra: Dictionary = {}) -> Dictionary:
	var d := {"id": "E", "name": "Dummy", "team": "enemies", "max_health": 1000000.0, "x": 2.0}
	d.merge(extra, true)
	return d


func _used(enc: Encounter, source: String, ability: String) -> int:
	return enc.events_of_type("ability_used").filter(func(e): return e["source"] == source and e["ability"] == ability).size()


func test_a_learned_skill_without_a_rule_is_used() -> void:
	var enc := Encounter.new({"units": [
		AgentBuilder.build({"class": "enforcer", "id": "T", "role": "tank", "skills": ["thunderclap"], "x": 1.0}), _dummy()]}, 1)
	enc.step_seconds(20.0)
	assert_gt(_used(enc, "T", "thunderclap"), 0, "Thunderclap gets used despite the Hammer Fist filler rule")
	assert_gt(_used(enc, "T", "hammer_fist"), 0, "and the filler still fills")


func test_an_unruled_exploit_waits_for_a_teammates_opening() -> void:
	var enc := Encounter.new({"units": [
		AgentBuilder.build({"class": "tracker", "id": "R", "role": "dps", "skills": ["hunters_mark"], "x": -6.0}),
		AgentBuilder.build({"class": "infiltrator", "id": "I", "role": "dps", "skills": ["hemorrhage"], "x": 1.0}),
		_dummy()]}, 1)
	enc.step_seconds(40.0)
	var uses := _used(enc, "I", "hemorrhage")
	var combos := enc.events_of_type("combo").filter(func(e): return e["ability"] == "hemorrhage").size()
	assert_gt(uses, 0, "Hemorrhage gets used")
	assert_eq(combos, uses, "every Hemorrhage lands on the Tracker's mark")


func test_with_no_one_to_set_it_up_an_exploit_hits_normally() -> void:
	var enc := Encounter.new({"units": [
		AgentBuilder.build({"class": "infiltrator", "id": "I", "role": "dps", "skills": ["hemorrhage"], "x": 1.0}), _dummy()]}, 1)
	enc.step_seconds(20.0)
	assert_gt(_used(enc, "I", "hemorrhage"), 0, "no mark is coming, so it doesn't wait")


func test_default_rules_cash_in_a_teammates_opening() -> void:
	var enc := Encounter.new({"units": [
		AgentBuilder.build({"class": "infiltrator", "id": "I", "role": "dps", "skills": ["expose_weakness"], "x": 1.0}),
		AgentBuilder.build({"class": "tracker", "id": "R", "role": "dps", "x": -6.0}), _dummy()]}, 1)
	enc.step_seconds(40.0)
	var aimed := enc.events_of_type("combo").filter(func(e): return e["ability"] == "aimed_shot" and e["setup"] == "I")
	assert_gt(aimed.size(), 0, "the Tracker's Aimed Shot rule cashes in the Infiltrator's mark")


func test_ai_skill_picks_favour_what_fits_the_team() -> void:
	var alone := AgentProgress.new("infiltrator", "dps", 1)
	alone.skill_offers = [["sap", "hemorrhage"]]
	Autopilot.choose(alone)
	assert_has(alone.learned, "sap", "with nothing to combine with, the first offer as before")
	var teamed := AgentProgress.new("infiltrator", "dps", 1)
	teamed.skill_offers = [["sap", "hemorrhage"]]
	Autopilot.choose(teamed, ["tracker"])
	assert_has(teamed.learned, "hemorrhage", "a Tracker on the team marks targets for Hemorrhage")


func test_ai_rewards_favour_a_skill_that_fits_the_team_over_gear() -> void:
	var p := AgentProgress.new("infiltrator", "dps", 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var gear := {}
	for i in 50:
		var item := Items.generate(rng, 5, "classified")
		if p.upgrade_score(item) > 0.0:
			gear = item
			break
	assert_false(gear.is_empty())
	var offers := [{"kind": "gear", "item": gear}, {"kind": "skill", "skill": "hemorrhage"}]
	assert_eq(Autopilot.pick_reward(p, offers), 0, "alone: the gear upgrade, as before")
	assert_eq(Autopilot.pick_reward(p, offers, true, ["tracker"]), 1, "with a Tracker: the skill that combines")


func test_runs_land_more_combos_with_combo_sense() -> void:
	var seeds := [1, 2]
	Autopilot.combo_sense = false
	Encounter.combo_sense = false
	var without := BalanceHarness.run_report(seeds)
	Autopilot.combo_sense = true
	Encounter.combo_sense = true
	var with_sense := BalanceHarness.run_report(seeds)
	gut.p("COMBOS %.2f a fight with combo sense, %.2f without" % [with_sense["combos_per_fight"], without["combos_per_fight"]])
	assert_gt(float(with_sense["combos_per_fight"]), float(without["combos_per_fight"]))
