extends GutTest
## Twists, the Syndicate's head and winning (spec 002, ticket 05): each
## operation adds a visible twist, twists stack, operation 3 ends at the
## Syndicate's head, and beating it wins and ends the run.


func _easy(setup: Dictionary) -> Dictionary:
	for u in setup["units"]:
		if u["team"] == "enemies":
			u["max_health"] = 1.0
			u.erase("phases")
			u["abilities"] = []
	return setup


func _units_of(setup: Dictionary, team: String) -> Array:
	return (setup["units"] as Array).filter(func(u): return u["team"] == team)


func _first_of(run: RunState, type: String) -> Dictionary:
	for row in run.op_map.rows:
		for n in row:
			if n["type"] == type:
				return n
	return {}


# --- Drawing twists -----------------------------------------------------------------------

func test_each_operation_adds_one_twist_and_they_stack() -> void:
	var run := RunState.start("infiltrator", "dps", 8)
	var seen: Array = []
	for op in range(1, RunState.OPERATIONS + 1):
		run.operation = op
		var active := run.twists()
		assert_eq(active.size(), op, "operation %d has %d twists" % [op, op])
		assert_eq(active.slice(0, seen.size()), seen, "earlier twists stay")
		seen = active
	for id in seen:
		assert_true(Twists.POOL.has(id))
	assert_eq(seen.size(), 3)
	assert_ne(seen[0], seen[1], "no twist twice")


func test_twists_are_seeded_and_differ_between_runs() -> void:
	assert_eq(Twists.for_run(5, 3, "dps"), Twists.for_run(5, 3, "dps"))
	var firsts := {}
	for s in 30:
		firsts[Twists.for_run(s, 1, "dps")[0]] = true
	assert_gt(firsts.size(), 2, "different runs open with different twists")


func test_the_dossier_twist_is_only_drawn_against_damage_dealers() -> void:
	for s in 40:
		assert_does_not_have(Twists.for_run(s, 3, "healer"), "dossier")
		assert_does_not_have(Twists.for_run(s, 3, "tank"), "dossier")


func test_intel_reveals_the_next_operations_twist() -> void:
	for s in 20:
		var run := RunState.start("infiltrator", "dps", s)
		run.begin_operation()
		var intel := _first_of(run, "intel")
		if intel.is_empty():
			continue
		var result := run.enter_node(str(intel["id"]))
		assert_eq(str(result["next_twist"]), run.next_twist())
		assert_eq(run.next_twist(), str(Twists.for_run(s, 2, "dps")[1]))
		return
	fail_test("no Intel node in 20 maps")


# --- What each twist does ---------------------------------------------------------------

func test_lockdown_means_no_rest_between_fights() -> void:
	var results := {}
	for twist in ["", "lockdown"]:
		var run := RunState.start("enforcer", "tank", 3)
		run.begin_operation()
		run.set_twists([twist] if twist != "" else ["ambush"])
		run.enter_node(str(_first_of(run, "mission")["id"]))
		var enc := Encounter.new(_easy(run.next_fight_setup()), run.fight_seed())
		enc.unit(RunState.PLAYER_ID).health *= 0.5
		enc.run(30.0)
		run.resolve_fight(enc)
		results[twist] = float(run.team_state[RunState.PLAYER_ID]["health_fraction"])
	assert_gt(float(results[""]), float(results["lockdown"]) + 0.1, "without the twist the team rests")
	assert_lt(float(results["lockdown"]), 0.7, "with it the wounds stay (only the healer's mid-fight heals)")


func test_healer_hunters_start_on_the_healer_in_elite_fights() -> void:
	var run := RunState.start("infiltrator", "dps", 3)
	run.begin_operation()
	run.set_twists(["healer_hunters"])
	run.enter_node(str(_first_of(run, "elite")["id"]))
	var setup := run.next_fight_setup()
	var healer := str(run.teammates.filter(func(m): return m["role"] == "healer")[0]["id"])
	for e in _units_of(setup, "enemies"):
		assert_eq(str(setup["targets"][e["id"]]), healer, "%s goes for the healer" % e["name"])


func test_ambush_means_no_enemy_starts_on_the_tank() -> void:
	var run := RunState.start("infiltrator", "dps", 3)
	run.begin_operation()
	run.set_twists(["ambush"])
	run.enter_node(str(_first_of(run, "mission")["id"]))
	var setup := run.next_fight_setup()
	var tank := str(run.teammates.filter(func(m): return m["role"] == "tank")[0]["id"])
	assert_eq((setup["targets"] as Dictionary).size(), _units_of(setup, "enemies").size())
	for id in setup["targets"]:
		assert_ne(str(setup["targets"][id]), tank, "the tank has to taunt them off")


func test_silencers_give_trash_an_interrupt_that_stops_heals() -> void:
	var run := RunState.start("confessor", "healer", 3)
	run.begin_operation()
	run.set_twists(["silencers"])
	run.enter_node(str(_first_of(run, "mission")["id"]))
	var setup := run.next_fight_setup()
	for e in _units_of(setup, "enemies"):
		var ids: Array = (e["abilities"] as Array).map(func(a): return a["id"])
		assert_has(ids, "silencer_shot", "%s carries a silencer" % e["name"])
	var medic := {"id": "medic", "name": "Medic", "team": "agents", "role": "healer", "max_health": 3000.0,
		"health": 1500.0, "resource": "mana", "rules_only": true, "x": -10.0, "y": 0.0,
		"abilities": [{"id": "mend", "name": "Mend", "effect": "heal", "amount": 300.0, "cast": 2.5, "cost": 10.0}],
		"rules": [{"when": "ally_health_below", "below": 0.9, "use": "mend"}]}
	var gunman := {"id": "gunman", "name": "Gunman", "team": "enemies", "max_health": 9000.0, "x": 5.0, "y": 0.0,
		"abilities": [Twists.silencer_ability()]}
	var enc := Encounter.new({"units": [medic, gunman], "threat": {"gunman": {"medic": 10.0}}, "targets": {"gunman": "medic"}}, 1)
	enc.step_seconds(3.0)
	assert_gt(enc.events_of_type("interrupted").size(), 0, "the heal was shot down")


func test_the_dossier_boss_takes_less_from_your_agent() -> void:
	var dealt := {}
	for dossier in [false, true]:
		var agent := {"id": "player", "team": "agents", "max_health": 5000.0, "rules_only": true, "x": 0.0, "y": 0.0,
			"abilities": [{"id": "jab", "amount": 100.0, "cooldown": 1.0, "physical": false}],
			"rules": [{"when": "always", "use": "jab"}]}
		var boss := {"id": "boss", "team": "enemies", "boss": true, "max_health": 50000.0, "x": 2.0, "y": 0.0}
		if dossier:
			boss["dossier_on"] = "player"
		var enc := Encounter.new({"units": [agent, boss]}, 1)
		enc.step_seconds(5.0)
		var total := 0.0
		for e in enc.events_of_type("damage"):
			total += float(e["amount"])
		dealt[dossier] = total
	assert_almost_eq(float(dealt[true]), float(dealt[false]) * Twists.DOSSIER_DAMAGE, 1.0)
	var run := RunState.start("infiltrator", "dps", 3)
	run.begin_operation()
	run.set_twists(["dossier"])
	run.enter_node("boss")
	for e in _units_of(run.next_fight_setup(), "enemies"):
		if bool(e.get("boss", false)):
			assert_eq(str(e["dossier_on"]), RunState.PLAYER_ID, "the boss knows your agent")


# --- The Syndicate's head ------------------------------------------------------------------

func test_operation_three_ends_at_the_syndicates_head() -> void:
	var run := RunState.start("infiltrator", "dps", 3)
	run.operation = 3
	run.begin_operation()
	var bosses: Array = Missions.lair(run.lair_index)["bosses"]
	assert_eq(str(bosses[bosses.size() - 1]), Bosses.FINAL)
	var head: Dictionary = Bosses.enemies_of(Bosses.FINAL).filter(func(e): return bool(e.get("boss", false)))[0]
	assert_gte((head["phases"] as Array).size(), 2, "the head has phases")
	var casts: Array = (head["abilities"] as Array).filter(func(a): return float(a.get("cast", 0.0)) > 0.0)
	assert_gt(casts.size(), 0, "a cast your rules can interrupt")


func test_interrupting_the_kill_order_saves_its_target() -> void:
	var downs := {}
	for kick in [false, true]:
		var setup := Bosses.fight(Bosses.FINAL)
		for u in setup["units"]:
			if u["team"] != "agents":
				continue
			# Nobody interrupts unless this test says so.
			u["abilities"] = (u["abilities"] as Array).filter(func(a): return str(a.get("effect", "")) != "interrupt")
			if kick and u.get("role", "") == "dps":
				u["abilities"].append({"id": "kick_test", "name": "Kick", "effect": "interrupt", "cooldown": 8.0, "gcd": false, "reach": 40.0})
				u["rules"] = [{"when": "enemy_casting", "use": "kick_test", "label": "Kick"}] + (u.get("rules", []) as Array)
		var enc := Encounter.new(setup, 4)
		enc.step_seconds(40.0)
		var orders := enc.events_of_type("damage").filter(func(e): return e["ability"] == "kill_order")
		downs[kick] = orders.size()
	assert_gt(int(downs[false]), 0, "unanswered, the Kill Order lands")
	assert_lt(int(downs[true]), int(downs[false]), "a kick rule stops it")


# --- Winning -------------------------------------------------------------------------------

func _beat_final_boss(run: RunState) -> Dictionary:
	run.operation = RunState.OPERATIONS
	run.heat = RunState.OPERATIONS - 1
	run.begin_operation()
	run.enter_node("boss")
	var report := {}
	while run.phase == RunState.Phase.MISSION:
		report = run.resolve_fight(_run_easy(run))
	return report


func _run_easy(run: RunState) -> Encounter:
	var enc := Encounter.new(_easy(run.next_fight_setup()), run.fight_seed())
	enc.run(60.0)
	return enc


func test_defeating_the_syndicates_head_wins_and_ends_the_run() -> void:
	var run := RunState.start("infiltrator", "dps", 3)
	var report := _beat_final_boss(run)
	assert_eq(run.phase, RunState.Phase.WON)
	assert_true(bool(report["won"]))
	assert_true(bool(report["run_over"]))
	assert_eq(run.choices().size(), 0, "nowhere left to go")
	assert_false(run.victory.is_empty())
	assert_gt((run.victory["difference"] as Array).size(), 0, "says what made the difference")
	var loaded := RunState.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())))
	assert_eq(loaded.phase, RunState.Phase.WON, "a won run stays won")


func test_bosses_of_earlier_operations_do_not_win() -> void:
	var run := RunState.start("infiltrator", "dps", 3)
	run.begin_operation()
	run.enter_node("boss")
	while run.phase == RunState.Phase.MISSION:
		run.resolve_fight(_run_easy(run))
	assert_eq(run.phase, RunState.Phase.BRIEFING)
	assert_eq(run.operation, 2)


func test_the_harness_plays_until_the_run_ends() -> void:
	var r := BalanceHarness.simulate_run("enforcer", "tank", 2, 200)
	assert_true(r.has("won"))
	assert_true(bool(r["won"]) or bool(r["dead"]), "every run ends: %s" % str(r))
	assert_lte(int(r["operation"]), RunState.OPERATIONS)


# --- Screens -------------------------------------------------------------------------------

func _screen() -> RunScreen:
	SaveGame.current_path = "user://test_twists_save.json"
	Legacy.current_path = "user://test_twists_legacy.json"
	var screen: RunScreen = add_child_autofree(load("res://scenes/run/run_screen.tscn").instantiate())
	screen.recruit("infiltrator")
	return screen


func _cleanup() -> void:
	SaveGame.clear()
	Legacy.clear()
	SaveGame.current_path = SaveGame.PATH
	Legacy.current_path = Legacy.PATH


func _text_of(node: Node) -> String:
	var text := ""
	for l in node.find_children("*", "Label", true, false):
		text += (l as Label).text + "\n"
	for b in node.find_children("*", "Button", true, false):
		text += (b as Button).text + "\n"
	return text


func test_the_briefing_and_map_show_the_twists() -> void:
	var screen := _screen()
	screen.run = RunState.start("infiltrator", "dps", 8)
	screen.run.operation = 2
	screen.show_briefing()
	await wait_process_frames(2)
	for id in screen.run.twists():
		assert_string_contains(_text_of(screen), str(Twists.POOL[id]["name"]), "the briefing shows it")
	screen.run.begin_operation()
	screen.show_map()
	await wait_process_frames(2)
	for id in screen.run.twists():
		assert_string_contains(_text_of(screen), str(Twists.POOL[id]["name"]), "the map shows it")
	_cleanup()


func test_the_victory_screen_shows_what_made_the_difference() -> void:
	var screen := _screen()
	screen.run = RunState.start("infiltrator", "dps", 3)
	_beat_final_boss(screen.run)
	screen.show_victory()
	await wait_process_frames(2)
	var text := _text_of(screen)
	assert_string_contains(text, "SYNDICATE")
	assert_string_contains(text, "What made the difference")
	assert_string_contains(text, str(screen.run.victory["difference"][0]))
	assert_eq(screen.legacy.history.size(), 1, "the win goes into the history")
	assert_string_contains(str(screen.legacy.history[0]["cause"]), "Won")
	_cleanup()


func test_the_death_screen_shows_what_the_rules_did() -> void:
	var screen := _screen()
	screen.run = RunState.start("infiltrator", "dps", 3)
	screen.run.begin_operation()
	screen.run.enter_node(str(_first_of(screen.run, "mission")["id"]))
	var setup := screen.run.next_fight_setup()
	var enc := Encounter.new(setup, 1)
	for u in enc.units:
		if u.team == SimUnit.Team.AGENTS:
			u.health = 1.0
	enc.run(60.0)
	screen.run.resolve_fight(enc)
	assert_eq(screen.run.phase, RunState.Phase.DEAD)
	screen.show_death()
	await wait_process_frames(2)
	var text := _text_of(screen)
	assert_string_contains(text, "What made the difference")
	assert_string_contains(text, "Rule 1")
	_cleanup()
