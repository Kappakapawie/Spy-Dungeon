extends GutTest
## Spec 003, ticket 05: timed skills fire on their own every few seconds,
## Opening move fires them at the start of a fight, and rules can wait for
## the start of a fight or for a combo.


func _dummy(extra: Dictionary = {}) -> Dictionary:
	var d := {"id": "E", "name": "Dummy", "team": "enemies", "max_health": 1000000.0, "x": 1.0}
	d.merge(extra, true)
	return d


func _agent(id: String, abilities: Array, extra: Dictionary = {}) -> Dictionary:
	var d := {"id": id, "name": id, "team": "agents", "max_health": 5000.0, "abilities": abilities}
	d.merge(extra, true)
	return d


func _timed(every: float = 5.0) -> Dictionary:
	return {"id": "rage", "name": "Rage", "amount": 50.0, "every": every, "reach": 30.0}


func _times(enc: Encounter, ability: String) -> Array:
	var found: Array = []
	for e in enc.events_of_type("ability_used"):
		if e["ability"] == ability:
			found.append(float(e["tick"]) * Encounter.TICK)
	return found


func test_a_timed_skill_fires_on_its_own_every_n_seconds() -> void:
	# A long cast keeps the agent busy; the timed skill fires through it.
	var chant := {"id": "chant", "name": "Chant", "amount": 1.0, "cast": 30.0, "reach": 30.0}
	var enc := Encounter.new({"units": [_agent("A", [_timed(), chant]), _dummy()]}, 1)
	enc.step_seconds(16.0)
	var times := _times(enc, "rage")
	assert_eq(times.size(), 3, "at 5, 10 and 15 s: %s" % [times])
	if times.size() == 3:
		assert_almost_eq(float(times[0]), 5.0, 0.2)
		assert_almost_eq(float(times[1]) - float(times[0]), 5.0, 0.2)
	assert_not_null(enc.unit("A").casting, "still casting: timed skills are off the global cooldown")
	assert_eq(enc.events_of_type("damage").filter(func(e): return e["ability"] == "rage").size(), 3)


func test_a_rule_cannot_fire_a_timed_skill() -> void:
	var enc := Encounter.new({"units": [_agent("A", [_timed()], {"rules_only": true,
		"rules": [{"when": "always", "use": "rage", "label": "Rage"}]}), _dummy()]}, 1)
	enc.step_seconds(4.0)
	assert_eq(_times(enc, "rage").size(), 0, "it keeps its own rhythm")


func test_opening_move_fires_every_timed_skill_at_the_start() -> void:
	var other := {"id": "drip", "name": "Drip", "effect": "none", "every": 8.0, "reach": 30.0, "opens": "doused"}
	var enc := Encounter.new({"units": [_agent("A", [_timed(), other], {"opening_move": true}), _dummy()]}, 1)
	enc.step_seconds(6.0)
	var rage := _times(enc, "rage")
	var drip := _times(enc, "drip")
	assert_eq(rage.size(), 2, "at the start, then 5 s later")
	assert_lt(float(rage[0]), 0.2)
	assert_eq(drip.size(), 1)
	assert_lt(float(drip[0]), 0.2)


func test_at_the_start_of_a_fight_fires_once_early() -> void:
	var jab := {"id": "jab", "name": "Jab", "amount": 10.0, "reach": 30.0}
	var enc := Encounter.new({"units": [_agent("A", [jab], {"rules_only": true,
		"rules": [{"when": "fight_start", "use": "jab", "label": "Open with a jab"}]}), _dummy()]}, 1)
	enc.step_seconds(20.0)
	var times := _times(enc, "jab")
	assert_eq(times.size(), 1, "once")
	assert_lt(float(times[0]), 1.0)


func test_an_opening_just_landed_fires_after_a_teammates_setup() -> void:
	var setup := {"id": "douse", "name": "Douse", "effect": "none", "cooldown": 30.0, "reach": 30.0,
		"opens": "doused", "cast": 3.0}
	var jab := {"id": "jab", "name": "Jab", "amount": 10.0, "reach": 30.0, "cooldown": 1.0}
	var enc := Encounter.new({"units": [_agent("S", [setup]), _agent("X", [jab], {"rules_only": true, "x": 0.5,
		"rules": [{"when": "opening_landed", "use": "jab", "label": "Pounce on an opening"}]}), _dummy()]}, 1)
	enc.step_seconds(2.5)
	assert_eq(_times(enc, "jab").size(), 0, "no opening yet")
	enc.step_seconds(1.5)
	assert_eq(_times(enc, "jab").size(), 1, "right after Douse lands")
	enc.step_seconds(5.0)
	assert_eq(_times(enc, "jab").size(), 1, "and not again: the opening is no longer fresh")


func test_i_just_exploited_fires_after_my_combo() -> void:
	var setup := {"id": "mark", "name": "Mark", "effect": "none", "cooldown": 30.0, "reach": 30.0, "opens": "marked"}
	var cash := {"id": "cash", "name": "Cash", "amount": 100.0, "reach": 30.0, "cooldown": 30.0,
		"exploits": "marked", "exploit": {"damage": 2.0}}
	var follow := {"id": "follow", "name": "Follow", "amount": 10.0, "reach": 30.0, "cooldown": 1.0}
	var enc := Encounter.new({"units": [_agent("S", [setup]), _agent("X", [cash, follow], {"rules_only": true, "x": 0.5,
		"rules": [{"when": "target_has_opening", "use": "cash", "label": "Cash in"},
			{"when": "just_exploited", "use": "follow", "label": "Follow through"}]}), _dummy()]}, 1)
	enc.step_seconds(8.0)
	var combo: Array = enc.events_of_type("combo")
	assert_eq(combo.size(), 1)
	var follows := _times(enc, "follow")
	assert_eq(follows.size(), 1, "one follow-through after the combo")
	if follows.size() == 1 and combo.size() == 1:
		assert_gt(float(follows[0]), float(combo[0]["tick"]) * Encounter.TICK)
		assert_lt(float(follows[0]) - float(combo[0]["tick"]) * Encounter.TICK, float(Encounter.COMBO_WINDOW_TICKS) / Encounter.TICKS_PER_SECOND + 0.05)


func test_the_rule_editor_offers_the_timing_conditions() -> void:
	var whens: Array = Behaviours.conditions_for(AgentProgress.new("enforcer", "tank", 1)).map(func(c): return c["when"])
	for when in ["fight_start", "opening_landed", "just_exploited"]:
		assert_has(whens, when)


func _timed_skills(class_id: String) -> Array:
	var found: Array = []
	for role in ClassKits.roles(class_id):
		for id in ClassKits.learnable(class_id, role):
			if float(ClassKits.kit(class_id)["skills"][id].get("every", 0.0)) > 0.0 and not found.has(id):
				found.append(id)
	return found


func test_at_least_three_classes_have_a_timed_skill_that_fires_in_a_fight() -> void:
	var classes := 0
	for class_id in ClassKits.ALL:
		var timed := _timed_skills(class_id)
		if timed.is_empty():
			continue
		classes += 1
		for id in timed:
			var s: Dictionary = ClassKits.kit(class_id)["skills"][id]
			assert_string_contains(str(s["description"]), "every %d seconds" % int(s["every"]), id)
			var role := str(ClassKits.roles(class_id)[0])
			var enc := Encounter.new({"units": [AgentBuilder.build({"class": class_id, "id": "A", "role": role,
				"skills": [id], "x": 1.0}), _dummy({"x": 2.0}),
				{"id": "B", "team": "agents", "max_health": 20000.0, "health": 1000.0, "x": 1.5}]}, 1)
			enc.step_seconds(float(s["every"]) * 2.0 + 1.0)
			assert_gte(_times(enc, id).size(), 2, "%s.%s fires on its own" % [class_id, id])
	assert_gte(classes, 3)


func test_opening_move_is_a_reward_for_agents_with_a_timed_skill_and_on_the_unlock_track() -> void:
	var plain := AgentProgress.new("enforcer", "tank", 1)
	var timed := AgentProgress.new("enforcer", "tank", 1)
	timed.learn_skill(str(_timed_skills("enforcer")[0]))
	var plain_seen := 0
	var timed_seen := 0
	for s in 200:
		for offer in Rewards.offers(plain, s, false, 1):
			if offer["kind"] == "behaviour" and offer["behaviour"] == "opening_move":
				plain_seen += 1
		for offer in Rewards.offers(timed, s, false, 1):
			if offer["kind"] == "behaviour" and offer["behaviour"] == "opening_move":
				timed_seen += 1
	assert_eq(plain_seen, 0, "no use without a timed skill")
	assert_gt(timed_seen, 0)
	var grants: Array = Legacy.track().map(func(e): return str(e["grant"]))
	assert_has(grants, "behaviour_opening_move")


func test_a_learned_opening_move_reaches_the_fight() -> void:
	var p := AgentProgress.new("enforcer", "tank", 1)
	var id := str(_timed_skills("enforcer")[0])
	p.learn_skill(id)
	p.learn_behaviour("opening_move")
	var enc := Encounter.new({"units": [AgentBuilder.build(p.build_spec({"id": "A", "x": 1.0})), _dummy({"x": 2.0})]}, 1)
	enc.step_seconds(1.0)
	assert_eq(_times(enc, id).size(), 1, "fired at the start")
