extends GutTest
## Spec 002, ticket 01: quick trash fights, longer boss fights, and a short
## card between ordinary fights.

const SEEDS := [1, 2, 3, 4]


func _runs() -> Array:
	var runs: Array = []
	for s in SEEDS:
		runs.append(BalanceHarness.simulate_run("infiltrator", "dps", s, 20))
	return runs


func test_the_harness_reports_seconds_per_trash_and_boss_fight() -> void:
	var r := BalanceHarness.simulate_run("enforcer", "tank", 1, 6)
	assert_gt(float(r["trash_watch_seconds"]), 0.0, "average watching seconds per trash fight")
	assert_true(r.has("boss_watch_seconds"), "and per boss fight, by boss")
	assert_true(r["boss_watch_seconds"] is Dictionary)


func test_trash_fights_take_10_to_15_seconds_of_watching() -> void:
	var total := 0.0
	for r in _runs():
		total += float(r["trash_watch_seconds"])
	var average := total / SEEDS.size()
	gut.p("PACE trash %.1f s" % average)
	assert_between(average, 10.0, 15.0)


## Each boss as a run meets it (levelled team, autopilot choices), so every
## boss is measured even when runs die early.
func test_boss_fights_take_45_to_90_seconds_of_watching() -> void:
	for id in Bosses.IDS:
		var total := 0.0
		var wins := 0
		for s in SEEDS:
			var r := BalanceHarness.boss_fight(id, s)
			total += float(r["seconds"])
			if bool(r["won"]):
				wins += 1
		var average := total / SEEDS.size()
		gut.p("PACE boss %s %.1f s, %d/%d won" % [id, average, wins, SEEDS.size()])
		assert_between(average, 45.0, 90.0, id)


## Starts the operation and walks into its first Mission node.
func _enter_mission(run: RunState) -> void:
	run.begin_operation()
	for n in run.op_map.rows[0]:
		if n["type"] == "mission":
			run.choose_node(str(n["id"]))
			return


func _won_fight(run: RunState) -> Encounter:
	var setup := run.next_fight_setup()
	for u in setup["units"]:
		if u["team"] == "enemies":
			u["max_health"] = 1.0
			u["abilities"] = []
	var enc := Encounter.new(setup, 1)
	enc.run(60.0)
	return enc


func test_an_ordinary_win_is_not_notable() -> void:
	var run := RunState.start("infiltrator", "dps", 3)
	_enter_mission(run)
	var report := run.resolve_fight(_won_fight(run))
	assert_false(bool(report["notable"]), "a quick clean win only gets the short card")


func test_downs_and_bosses_are_notable() -> void:
	var run := RunState.start("infiltrator", "dps", 3)
	_enter_mission(run)
	var enc := _won_fight(run)
	enc.events.append({"type": "downed", "target": str(run.teammates[0]["id"]), "tick": 1})
	assert_true(bool(run.resolve_fight(enc)["notable"]), "someone went down")
	var boss_run := RunState.start("infiltrator", "dps", 3)
	boss_run.begin_operation()
	boss_run.enter_node("boss")
	assert_true(bool(boss_run.resolve_fight(_won_fight(boss_run))["notable"]), "a boss kill")


func test_an_ordinary_win_shows_a_card_and_moves_on() -> void:
	SaveGame.current_path = "user://test_pace_save.json"
	Legacy.current_path = "user://test_pace_legacy.json"
	var screen: RunScreen = add_child_autofree(load("res://scenes/run/run_screen.tscn").instantiate())
	screen.recruit("infiltrator")
	screen.run = RunState.start("infiltrator", "dps", 3)  # a seed whose first fight drops no rare loot
	_enter_mission(screen.run)
	screen._on_fight_finished(_won_fight(screen.run))
	await wait_process_frames(2)
	var panel_found := false
	for child in screen._layer.get_children():
		if child is AfterActionPanel:
			panel_found = true
	assert_false(panel_found, "no full report for an ordinary win")
	assert_not_null(screen.find_child("FightCard", true, false), "a short card instead")
	await wait_seconds(RunScreen.CARD_SECONDS + 0.3)
	assert_null(screen.find_child("FightCard", true, false), "the card goes away by itself")
	var moved_on := false
	for child in screen._layer.get_children():
		if child is FightView or child is LevelUpPanel:
			moved_on = true
	assert_true(moved_on, "to the next fight (or the level-up choice) without a click")
	SaveGame.clear()
	Legacy.clear()
	SaveGame.current_path = SaveGame.PATH
	Legacy.current_path = Legacy.PATH
