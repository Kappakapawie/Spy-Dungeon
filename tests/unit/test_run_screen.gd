extends GutTest
## Smoke tests for the run screens. Saves go to a test file, never the real one.

const TEST_SAVE := "user://test_run_screen.json"


const TEST_LEGACY := "user://test_run_screen_legacy.json"


func before_each() -> void:
	SaveGame.current_path = TEST_SAVE
	Legacy.current_path = TEST_LEGACY
	SaveGame.clear()
	Legacy.clear()


func after_each() -> void:
	SaveGame.clear()
	Legacy.clear()
	SaveGame.current_path = SaveGame.PATH
	Legacy.current_path = Legacy.PATH


func test_recruiting_starts_a_saved_run_at_the_briefing() -> void:
	var screen: RunScreen = add_child_autofree(load("res://scenes/run/run_screen.tscn").instantiate())
	screen.recruit("enforcer")
	assert_not_null(screen.run)
	assert_eq(screen.run.player.role, "tank")
	assert_eq(screen.run.phase, RunState.Phase.BRIEFING)
	assert_true(SaveGame.has_save(), "the run is saved")


func test_choosing_a_mission_on_the_map_opens_the_first_fight() -> void:
	var screen: RunScreen = add_child_autofree(load("res://scenes/run/run_screen.tscn").instantiate())
	screen.recruit("infiltrator")
	screen._on_start_mission()
	for n in screen.run.op_map.rows[0]:
		if n["type"] == "mission":
			screen._on_node_chosen(str(n["id"]))
			break
	await wait_frames(2)
	var view: FightView = null
	for child in screen._layer.get_children():
		if child is FightView:
			view = child
	assert_not_null(view, "the fight view is showing")
	assert_true(view.run_mode)
	assert_not_null(view.encounter.unit(RunState.PLAYER_ID), "the player's agent is in the fight")


func test_a_finished_fight_shows_the_after_action_report() -> void:
	var screen: RunScreen = add_child_autofree(load("res://scenes/run/run_screen.tscn").instantiate())
	screen.recruit("infiltrator")
	screen.run.begin_operation()
	for n in screen.run.op_map.rows[0]:
		if n["type"] == "mission":
			screen.run.choose_node(str(n["id"]))
			break
	var setup := screen.run.next_fight_setup()
	for u in setup["units"]:
		if u["team"] == "enemies":
			u["max_health"] = 1.0
			u["abilities"] = []
	var enc := Encounter.new(setup, 1)
	enc.run(60.0)
	# Someone went down, so the full report is worth showing (spec 002).
	enc.events.append({"type": "downed", "target": str(screen.run.teammates[0]["id"]), "tick": 1})
	screen._on_fight_finished(enc)
	await wait_frames(2)
	var found := false
	for child in screen._layer.get_children():
		if child is AfterActionPanel:
			found = true
	assert_true(found, "after-action report shown")
	assert_eq(screen.run.fight_index, 1)


func test_the_codex_page_lists_the_bosses() -> void:
	RunScreen.start_page = "codex"
	var screen: RunScreen = add_child_autofree(load("res://scenes/run/run_screen.tscn").instantiate())
	await wait_frames(2)
	assert_null(screen.run, "no run is started for the codex")
	var text := ""
	for label in screen.find_children("*", "Label", true, false):
		text += (label as Label).text + " "
	assert_string_contains(text, "Mata Hari")
	assert_string_contains(text, "Garbo")


func _texts(node: Node) -> String:
	var text := ""
	for c in node.find_children("*", "Label", true, false):
		text += (c as Label).text + " "
	for c in node.find_children("*", "Button", true, false):
		text += (c as Button).text + " "
	return text


func test_an_unlocked_class_can_be_recruited() -> void:
	var l := Legacy.new()
	assert_true(l.take("unlock_diplomat"))
	l.save()
	var screen: RunScreen = add_child_autofree(load("res://scenes/run/run_screen.tscn").instantiate())
	await wait_frames(2)
	assert_string_contains(_texts(screen), "Diplomat")
	screen.recruit("diplomat", "tank")
	assert_eq(screen.run.player.class_id, "diplomat")


func test_a_death_pays_legacy_points_and_records_the_run() -> void:
	var screen: RunScreen = add_child_autofree(load("res://scenes/run/run_screen.tscn").instantiate())
	screen.recruit("enforcer")
	screen.run.nodes_cleared = 2
	screen.run.phase = RunState.Phase.DEAD
	screen.run.death = {"cause": "The team was wiped out", "where": "The Monte Carlo Casino, fight 2 of 5"}
	screen.show_death()
	await wait_frames(2)
	var text := _texts(screen)
	assert_string_contains(text, "+%d legacy points" % (2 * Legacy.POINTS_PER_NODE))
	assert_string_contains(text, "Next unlock")
	var saved := Legacy.load_or_new()
	assert_eq(saved.history.size(), 1, "the run went into the history")
	assert_eq(saved.points, 2 * Legacy.POINTS_PER_NODE)


func test_the_history_page_lists_past_agents() -> void:
	var l := Legacy.new()
	var run := RunState.start("confessor", "healer", 5)
	run.death = {"cause": "The team was wiped out", "where": "The Embassy Ball, fight 4 of 5"}
	l.record(run, 18.0)
	l.save()
	RunScreen.start_page = "history"
	var screen: RunScreen = add_child_autofree(load("res://scenes/run/run_screen.tscn").instantiate())
	await wait_frames(2)
	var text := _texts(screen)
	assert_string_contains(text, run.codename)
	assert_string_contains(text, "The Embassy Ball")
