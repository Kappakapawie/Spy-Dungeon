extends GutTest
## The counter for a single carry (decision 0053): Elite hunters come with a
## file on the team's top damage dealer so far and take less damage from that
## agent, so the rest of the team has to carry the fight.


func _run_at_elite() -> RunState:
	var run := RunState.start("infiltrator", "dps", 1)
	run.begin_operation()
	var id := str(run.choices()[0]["id"])
	run.op_map.node(id)["type"] = "elite"
	run.enter_node(id)
	return run


func test_elite_hunters_have_a_file_on_the_top_damage_dealer() -> void:
	var run := _run_at_elite()
	var mate := str(run.teammates[0]["id"])
	run.damage_by_agent = {RunState.PLAYER_ID: 500.0, mate: 900.0}
	assert_eq(run.hunters_file(), mate)
	var setup := run.next_fight_setup()
	var enemies: Array = (setup["units"] as Array).filter(func(u): return str(u.get("team", "")) == "enemies")
	assert_gt(enemies.size(), 0)
	for e in enemies:
		assert_eq(str(e.get("dossier_on", "")), mate)


func test_no_file_before_anyone_has_dealt_damage_and_none_outside_elites() -> void:
	var run := _run_at_elite()
	assert_eq(run.hunters_file(), "")
	var plain := RunState.start("infiltrator", "dps", 1)
	plain.begin_operation()
	var id := str(plain.choices()[0]["id"])
	plain.op_map.node(id)["type"] = "mission"
	plain.enter_node(id)
	plain.damage_by_agent = {RunState.PLAYER_ID: 500.0}
	for u in plain.next_fight_setup()["units"]:
		assert_eq(str(u.get("dossier_on", "")), "", "trash packs have no file")


func test_a_fallen_agent_is_not_on_file() -> void:
	var run := _run_at_elite()
	run.damage_by_agent = {"gone": 5000.0, RunState.PLAYER_ID: 100.0}
	assert_eq(run.hunters_file(), RunState.PLAYER_ID)


func test_fights_add_up_damage_by_agent() -> void:
	var run := RunState.start("infiltrator", "dps", 2)
	run.begin_operation()
	while run.phase == RunState.Phase.MAP:
		Autopilot.travel(run)
	var enc := Encounter.new(run.next_fight_setup(), run.fight_seed())
	enc.run(200.0)
	run.resolve_fight(enc)
	assert_gt(float(run.damage_by_agent.get(RunState.PLAYER_ID, 0.0)), 0.0)
	assert_ne(run.hunters_file(), "")


func test_the_file_takes_a_bite_out_of_that_agents_damage() -> void:
	var jab := {"id": "jab", "name": "Jab", "amount": 100.0, "reach": 30.0, "cooldown": 1.0, "physical": false}
	var enc := Encounter.new({"units": [{"id": "A", "team": "agents", "max_health": 5000.0, "abilities": [jab]},
		{"id": "E", "team": "enemies", "max_health": 100000.0, "x": 1.0, "dossier_on": "A"}]}, 1)
	enc.step_seconds(0.5)
	var hit := enc.events_of_type("damage").filter(func(e): return e["ability"] == "jab")
	assert_almost_eq(float(hit[0]["amount"]), 100.0 * SimUnit.DOSSIER_DAMAGE, 0.01)


func test_the_file_survives_a_save_and_load() -> void:
	var run := _run_at_elite()
	run.damage_by_agent = {RunState.PLAYER_ID: 321.0}
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())))
	assert_eq(back.hunters_file(), RunState.PLAYER_ID)
