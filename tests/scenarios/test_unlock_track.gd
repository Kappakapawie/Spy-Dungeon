extends GutTest
## The unlock track, challenge tiers and the hall of fame (spec 002, ticket 06).

const TEST_PATH := "user://test_unlock_track.json"


func _easy(setup: Dictionary) -> Dictionary:
	for u in setup["units"]:
		if u["team"] == "enemies":
			u["max_health"] = 1.0
			u.erase("phases")
			u["abilities"] = []
	return setup


func _first_of(run: RunState, type: String) -> Dictionary:
	for row in run.op_map.rows:
		for n in row:
			if n["type"] == type:
				return n
	return {}


func _clear(run: RunState, node_id: String) -> void:
	run.enter_node(node_id)
	while run.phase == RunState.Phase.MISSION:
		var enc := Encounter.new(_easy(run.next_fight_setup()), run.fight_seed())
		enc.run(60.0)
		run.resolve_fight(enc)
		run.reward_offers.clear()


## Clears every boss to the end of the run.
func _win(run: RunState) -> void:
	while run.phase != RunState.Phase.WON:
		if run.phase == RunState.Phase.BRIEFING:
			run.begin_operation()
		_clear(run, "boss")


# --- Points ----------------------------------------------------------------------------

func test_a_run_earns_points_for_nodes_elites_and_bosses() -> void:
	var run := RunState.start("infiltrator", "dps", 4)
	run.begin_operation()
	assert_eq(run.legacy_points(), 0)
	_clear(run, str(_first_of(run, "mission")["id"]))
	assert_eq(run.legacy_points(), Legacy.POINTS_PER_NODE)
	_clear(run, str(_first_of(run, "elite")["id"]))
	assert_eq(run.legacy_points(), 2 * Legacy.POINTS_PER_NODE + Legacy.POINTS_PER_ELITE, "an Elite in operation 1")
	var before := run.legacy_points()
	_clear(run, "boss")
	assert_eq(run.legacy_points(), before + Legacy.POINTS_PER_NODE + Legacy.POINTS_PER_BOSS, "a boss in operation 1")


func test_later_operations_pay_more_and_a_win_pays_a_large_bonus() -> void:
	var run := RunState.start("infiltrator", "dps", 4)
	_win(run)
	var bosses := 0
	for i in RunState.OPERATIONS:
		bosses += (Missions.lair(i)["bosses"] as Array).size() * (i + 1)
	var expected := RunState.OPERATIONS * Legacy.POINTS_PER_NODE + bosses * Legacy.POINTS_PER_BOSS + Legacy.WIN_BONUS
	assert_eq(run.legacy_points(), expected, "boss points grow with the operation, plus the win bonus")
	assert_gt(Legacy.WIN_BONUS, Legacy.POINTS_PER_BOSS, "the win is the biggest single prize")


# --- The track -------------------------------------------------------------------------

func test_unlocks_are_bought_in_track_order_and_persist() -> void:
	var l := Legacy.new()
	assert_eq(l.bought, 0)
	var first: Dictionary = l.next_unlock()
	var gained := l.add_points(int(first["cost"]) + 5)
	assert_eq(gained.size(), 1, "exactly enough for the first")
	assert_eq(str(gained[0]["id"]), str(first["id"]))
	assert_eq(l.bought, 1)
	assert_eq(l.points, 5, "the rest carries over")
	assert_eq(l.points_needed(), int(l.next_unlock()["cost"]) - 5)
	assert_true(l.save(TEST_PATH))
	var loaded := Legacy.load_or_new(TEST_PATH)
	Legacy.clear(TEST_PATH)
	assert_eq(loaded.bought, 1)
	assert_eq(loaded.points, 5)


func test_the_track_has_every_kind_of_unlock() -> void:
	var kinds := {}
	for entry in Legacy.track():
		kinds[str(entry["kind"])] = true
		assert_gt(int(entry["cost"]), 0)
	for kind in ["class", "behaviour", "rule_slot", "consumable_slot", "starting_kit", "stat"]:
		assert_true(kinds.has(kind), kind)
	var costs: Array = Legacy.track().map(func(e): return int(e["cost"]))
	for i in costs.size() - 1:
		assert_lte(costs[i], costs[i + 1], "costs never fall")


func test_track_unlocks_reach_the_next_agent() -> void:
	var l := Legacy.new()
	l.add_points(100000)
	assert_eq(l.bought, Legacy.track().size(), "the whole track")
	for class_id in Legacy.LOCKED_CLASSES:
		assert_has(l.unlocked, class_id)
	var run := RunState.start("infiltrator", "dps", 3, l)
	var p := run.player
	assert_eq(p.rule_slots, AgentProgress.MAX_RULE_SLOTS)
	assert_gt(p.consumable_slots, AgentProgress.CONSUMABLE_SLOTS)
	for id in Behaviours.CONDITIONS.keys() + Behaviours.TACTICS.keys():
		assert_has(p.behaviours, id, "%s is in the starting pool" % id)
	assert_gt(p.consumables.size(), 0, "a starting kit of consumables")


func test_stat_bonuses_never_pass_fifteen_percent() -> void:
	var l := Legacy.new()
	l.add_points(100000)
	assert_almost_eq(l.stat_bonus_total(), Legacy.STAT_BONUS_CAP, 0.0001)
	l.upgrades["health_bonus"] = 9
	l.apply_to(AgentProgress.new("enforcer"), 1)
	assert_lte(l.stat_bonus_total(), Legacy.STAT_BONUS_CAP + 0.0001, "even with an old save over the cap")


# --- Winning ----------------------------------------------------------------------------

func test_a_win_opens_the_next_tier_grants_a_reward_and_enters_the_hall_of_fame() -> void:
	var l := Legacy.new()
	var run := RunState.start("infiltrator", "dps", 4, l)
	_win(run)
	var result := l.finish_run(run, 18.0)
	assert_eq(l.tier, 1, "challenge tier 1 is open")
	assert_eq(l.hall_of_fame.size(), 1)
	assert_eq(str(l.hall_of_fame[0]["codename"]), run.codename)
	var reward := str(result["win_reward"])
	assert_true(Legacy.WIN_REWARDS.has(reward))
	assert_has(l.win_rewards, reward)
	var again := RunState.start("infiltrator", "dps", 5, l)
	_win(again)
	var second := str(l.finish_run(again, 20.0)["win_reward"])
	assert_ne(second, reward, "a reward not yet owned")
	assert_eq(l.tier, 2)


func test_a_death_earns_points_but_no_tier() -> void:
	var l := Legacy.new()
	var run := RunState.start("infiltrator", "dps", 4, l)
	run.begin_operation()
	_clear(run, str(_first_of(run, "mission")["id"]))
	run.phase = RunState.Phase.DEAD
	run.death = {"cause": "test", "where": "test"}
	var result := l.finish_run(run, 5.0)
	assert_eq(int(result["points"]), Legacy.POINTS_PER_NODE)
	assert_eq(l.tier, 0)
	assert_eq(l.hall_of_fame.size(), 0)
	assert_eq(l.history.size(), 1)
	assert_eq(l.finish_run(run, 5.0)["points"], 0, "a run is only counted once")


func test_a_challenge_tier_starts_hotter_with_an_extra_twist() -> void:
	var l := Legacy.new()
	var plain := RunState.start("infiltrator", "dps", 4, l)
	l.tier = 2
	l.chosen_tier = 2
	var hard := RunState.start("infiltrator", "dps", 4, l)
	assert_eq(hard.heat, plain.heat + 2)
	assert_eq(hard.twists().size(), plain.twists().size() + 2)
	var loaded := RunState.from_dict(JSON.parse_string(JSON.stringify(hard.to_dict())))
	assert_eq(loaded.tier, 2)
	assert_eq(loaded.twists(), hard.twists())


func test_win_rewards_reach_the_next_agent() -> void:
	var l := Legacy.new()
	l.win_rewards = Legacy.WIN_REWARDS.keys()
	var run := RunState.start("confessor", "healer", 4, l)
	assert_gt(run.credits, 0, "the war chest")
	assert_gt(run.player.consumable_slots, AgentProgress.CONSUMABLE_SLOTS, "the bigger satchel")
	var signet := run.player.equipped.values() + run.player.bag
	assert_true(signet.any(func(i): return str(i.get("boss", "")) == Bosses.FINAL), "the Admiral's item")


# --- The harness ------------------------------------------------------------------------

func test_the_harness_reports_unlocks_per_run() -> void:
	var points := 0
	var runs := 0
	for build in [["enforcer", "tank"], ["confessor", "healer"], ["infiltrator", "dps"]]:
		for s in [1, 2]:
			points += int(BalanceHarness.simulate_run(build[0], build[1], s, 200)["legacy_points"])
			runs += 1
	var per_run := float(points) / runs
	var first_ten := 0.0
	for e in Legacy.track().slice(0, 10):
		first_ten += int(e["cost"])
	var unlocks := per_run / (first_ten / 10.0)
	gut.p("UNLOCKS %.0f points a run, %.2f unlocks a run over the first ten" % [per_run, unlocks])
	assert_between(unlocks, 0.5, 2.5, "about one unlock a run")


# --- Screens -----------------------------------------------------------------------------

func _texts(node: Node) -> String:
	var text := ""
	for c in node.find_children("*", "Label", true, false):
		text += (c as Label).text + " "
	for c in node.find_children("*", "Button", true, false):
		text += (c as Button).text + " "
	return text


func test_hq_shows_the_next_unlock_and_the_points_to_go() -> void:
	Legacy.current_path = TEST_PATH
	var l := Legacy.new()
	l.add_points(10)
	l.save()
	var hq: Control = add_child_autofree(load("res://scenes/main.tscn").instantiate())
	await wait_frames(2)
	var text := _texts(hq)
	assert_string_contains(text, str(l.next_unlock()["name"]))
	assert_string_contains(text, "%d" % l.points_needed())
	Legacy.clear()
	Legacy.current_path = Legacy.PATH
