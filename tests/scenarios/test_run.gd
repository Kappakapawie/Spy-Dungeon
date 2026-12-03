extends GutTest
## The run state machine (ticket 08, seam 2): teams, missions, rests,
## experience, loot, permadeath, operations and Heat, saving.


## Plays the run's next fight with every enemy at 1 health: a guaranteed win
## that still goes through the real team, rules and events.
func _easy_fight(run: RunState) -> Encounter:
	var setup := run.next_fight_setup()
	for u in setup["units"]:
		if u["team"] == "enemies":
			u["max_health"] = 1.0
			u.erase("phases")
			u["abilities"] = []
	var enc := Encounter.new(setup, run.fight_seed())
	enc.run(60.0)
	return enc


## Plays the next fight against enemies that can't be beaten.
func _hopeless_fight(run: RunState) -> Encounter:
	var setup := run.next_fight_setup()
	for u in setup["units"]:
		if u["team"] == "enemies":
			u["max_health"] = 1000000.0
			u["abilities"] = [{"id": "obliterate", "name": "Obliterate", "amount": 5000.0, "reach": 40.0}]
	var enc := Encounter.new(setup, run.fight_seed())
	enc.run(120.0)
	return enc


func _roles(run: RunState) -> Array:
	var roles: Array = [run.player.role]
	for mate in run.teammates:
		roles.append(mate["role"])
	roles.sort()
	return roles


func test_a_new_run_fills_one_tank_one_healer_and_three_damage_dealers() -> void:
	for start in [["infiltrator", "dps"], ["enforcer", "tank"], ["confessor", "healer"]]:
		var run := RunState.start(start[0], start[1], 3)
		assert_eq(_roles(run), ["dps", "dps", "dps", "healer", "tank"], str(start))
		var names: Array = [run.codename]
		for mate in run.teammates:
			assert_false(names.has(mate["name"]), "codenames are unique")
			names.append(mate["name"])


func test_missions_are_four_trash_fights_and_a_boss() -> void:
	var run := RunState.start("infiltrator", "dps", 1)
	run.begin_mission()
	assert_eq(run.phase, RunState.Phase.MISSION)
	assert_eq(run.fights_in_mission(), 5)
	assert_false(run.is_boss_fight())
	assert_eq(Missions.fight_count(2), 6, "the Mountain Base has two bosses")
	run.fight_index = 4
	assert_eq(run.boss_id(), "dancer")
	var ids: Array = []
	for u in run.next_fight_setup()["units"]:
		ids.append(u["id"])
	assert_has(ids, "dancer")
	assert_has(ids, RunState.PLAYER_ID)


func test_wounds_carry_over_and_resting_recovers_part_of_them() -> void:
	var run := RunState.start("infiltrator", "dps", 1)
	run.begin_mission()
	var enc := _easy_fight(run)
	var me := enc.unit(RunState.PLAYER_ID)
	me.health = me.max_health * 0.5
	run.resolve_fight(enc)
	assert_almost_eq(float(run.team_state[RunState.PLAYER_ID]["health_fraction"]), 0.9, 0.001, "50% + 40% rest")
	var next_me: Dictionary = run.next_fight_setup()["units"][0]
	assert_almost_eq(float(next_me["health"]) / float(next_me["max_health"]), 0.9, 0.001, "the next fight starts wounded")


func test_kills_give_experience_and_bosses_give_more() -> void:
	var run := RunState.start("infiltrator", "dps", 1)
	run.begin_mission()
	var report := run.resolve_fight(_easy_fight(run))
	assert_eq(report["xp"], 300, "three trash kills")
	assert_eq(run.player.level, 2)
	run.fight_index = 4
	report = run.resolve_fight(_easy_fight(run))
	assert_eq(report["xp"], 600, "the Dancer: 100 + 500")
	assert_eq((report["loot"] as Array).filter(func(i): return i.has("boss")).size(), 2, "two boss drops")


func test_clearing_a_mission_moves_on_to_the_next_lair() -> void:
	var run := RunState.start("infiltrator", "dps", 1)
	run.begin_mission()
	var report := {}
	for i in 5:
		report = run.resolve_fight(_easy_fight(run))
	assert_true(report["mission_complete"])
	assert_eq(run.phase, RunState.Phase.BRIEFING)
	assert_eq(run.mission_index, 1)
	assert_eq(run.mission_name(), "The Embassy Ball")


func test_three_missions_make_an_operation_and_raise_heat() -> void:
	var run := RunState.start("enforcer", "tank", 2)
	var report := {}
	for m in 3:
		run.begin_mission()
		while run.phase == RunState.Phase.MISSION:
			report = run.resolve_fight(_easy_fight(run))
	assert_true(report["operation_complete"])
	assert_eq(run.operation, 2)
	assert_eq(run.heat, 1)
	assert_eq(run.mission_index, 0)


func test_heat_makes_enemies_tougher() -> void:
	var calm: Dictionary = Missions.enemies(0, 1, 3, 0)[0]
	var hot: Dictionary = Missions.enemies(0, 1, 3, 1)[0]
	assert_almost_eq(float(hot["max_health"]) / float(calm["max_health"]), 1.15, 0.0001)


func test_a_downed_teammate_left_at_mission_end_is_replaced() -> void:
	var run := RunState.start("infiltrator", "dps", 1)
	run.begin_mission()
	for i in 4:
		run.resolve_fight(_easy_fight(run))
	var enc := _easy_fight(run)
	var healer_id := ""
	var tank_id := ""
	for mate in run.teammates:
		if mate["role"] == "healer":
			healer_id = mate["id"]
		if mate["role"] == "tank":
			tank_id = mate["id"]
	# Nobody left who revives while resting: both stay down.
	enc.unit(healer_id).downed = true
	enc.unit(tank_id).downed = true
	for u in enc.units:
		if u.team == SimUnit.Team.AGENTS and u.rest_revive:
			u.downed = true
	var downed_mates := 0
	for mate in run.teammates:
		if enc.unit(str(mate["id"])).downed:
			downed_mates += 1
	var report := run.resolve_fight(enc)
	assert_eq((report["fallen"] as Array).size(), downed_mates)
	assert_false(report["run_over"])
	run.begin_mission()
	assert_eq(_roles(run), ["dps", "dps", "dps", "healer", "tank"], "fresh recruits fill the gaps")
	for mate in run.teammates:
		assert_ne(mate["id"], healer_id)


func test_the_healer_revives_a_downed_agent_while_resting() -> void:
	var run := RunState.start("infiltrator", "dps", 1)
	run.begin_mission()
	var enc := _easy_fight(run)
	enc.unit(RunState.PLAYER_ID).downed = true
	var report := run.resolve_fight(enc)
	assert_has(report["revived"], RunState.PLAYER_ID)
	assert_false(bool(run.team_state[RunState.PLAYER_ID]["downed"]))


func test_the_player_left_down_at_mission_end_dies() -> void:
	var run := RunState.start("confessor", "healer", 1)
	run.begin_mission()
	for i in 4:
		run.resolve_fight(_easy_fight(run))
	var enc := _easy_fight(run)
	# Down the player and every teammate who could revive them while resting.
	for u in enc.units:
		if u.team == SimUnit.Team.AGENTS and (u.id == RunState.PLAYER_ID or u.rest_revive):
			u.downed = true
	var report := run.resolve_fight(enc)
	assert_true(report["run_over"])
	assert_eq(run.phase, RunState.Phase.DEAD)
	assert_string_contains(str(run.death["cause"]), "Left behind")


func test_a_wipe_ends_the_run_with_a_death_recap() -> void:
	var run := RunState.start("infiltrator", "dps", 1)
	run.begin_mission()
	var report := run.resolve_fight(_hopeless_fight(run))
	assert_true(report["run_over"])
	assert_eq(run.phase, RunState.Phase.DEAD)
	var recap: Dictionary = run.death["recap"]
	assert_false(recap.is_empty(), "there is a recap")
	assert_gt((recap["lines"] as Array).size(), 0)
	assert_string_contains(str(recap["killer"]), "Obliterate")
	assert_ne(str(recap["hint"]), "")


func test_a_saved_run_continues_where_it_stopped() -> void:
	var run := RunState.start("infiltrator", "dps", 5)
	run.begin_mission()
	var enc := _easy_fight(run)
	enc.unit(RunState.PLAYER_ID).health = enc.unit(RunState.PLAYER_ID).max_health * 0.3
	run.resolve_fight(enc)
	run.player.take_talent("malice")
	var path := "user://test_run_save.json"
	assert_true(SaveGame.save(run, path))
	var loaded := SaveGame.load_run(path)
	SaveGame.clear(path)
	assert_not_null(loaded)
	assert_eq(loaded.fight_index, run.fight_index)
	assert_eq(loaded.player.level, run.player.level)
	assert_eq(loaded.player.talents, run.player.talents)
	assert_eq(loaded.codename, run.codename)
	assert_eq(loaded.teammates.size(), 4)
	assert_eq(loaded.phase, RunState.Phase.MISSION)
	var a: Dictionary = run.next_fight_setup()["units"][0]
	var b: Dictionary = loaded.next_fight_setup()["units"][0]
	assert_almost_eq(float(b["health"]), float(a["health"]), 0.01, "carried health survives saving")
	assert_false(SaveGame.has_save(path), "clear removes the file")


func test_reports_name_up_to_three_key_moments() -> void:
	var enc := Encounter.new(FirstPlayable.setup(), 1)
	enc.run(300.0)
	var summary := FightReport.summarize(enc, FirstPlayable.PLAYER_ID)
	var moments: Array = summary["key_moments"]
	assert_between(moments.size(), 1, 3)
	var all_text := " ".join(moments)
	assert_true(all_text.contains("stopped") or all_text.contains("down") or all_text.contains("purged"),
		"moments are about counters and danger: " + all_text)
	var agents: Dictionary = summary["agents"]
	assert_gt(float(agents["medic"]["healing"]), 0.0)
	assert_gt(float(agents["knife"]["damage"]), 0.0)
