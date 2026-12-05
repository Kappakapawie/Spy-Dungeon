extends GutTest
## The operation map (spec 002, ticket 02): a seeded branching map per
## operation, its node types, and how the run moves through it.

const SEEDS := 60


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


func _first_of(run: RunState, type: String) -> Dictionary:
	for row in run.op_map.rows:
		for n in row:
			if n["type"] == type:
				return n
	return {}


# --- Generation -----------------------------------------------------------------

func test_every_path_through_a_map_reaches_the_boss() -> void:
	for s in SEEDS:
		var m := OperationMap.generate(s, s % 3)
		var paths := m.paths()
		assert_gt(paths.size(), 1, "seed %d has more than one route" % s)
		for p in paths:
			assert_eq(p.size(), OperationMap.ROWS + 1, "seed %d: one node per row, then the boss" % s)
			assert_eq(str(p[p.size() - 1]), "boss", "seed %d: the route ends at the boss" % s)
		# Every node can be reached and leads somewhere.
		var on_a_path := {}
		for p in paths:
			for id in p:
				on_a_path[id] = true
		for row in m.rows:
			for n in row:
				assert_true(on_a_path.has(n["id"]), "seed %d: %s is on some route" % [s, n["id"]])


func test_maps_follow_the_layout_rules() -> void:
	for s in SEEDS:
		var m := OperationMap.generate(s, s % 3)
		assert_eq(m.rows.size(), OperationMap.ROWS)
		var counts := {}
		for r in m.rows.size():
			var row: Array = m.rows[r]
			assert_between(row.size(), 2, 3, "seed %d row %d offers two or three nodes" % [s, r])
			var seen := {}
			for n in row:
				assert_false(seen.has(n["type"]), "seed %d row %d: no two nodes of one type" % [s, r])
				seen[n["type"]] = true
				counts[n["type"]] = int(counts.get(n["type"], 0)) + 1
				for next in n["next"]:
					assert_lte((n["next"] as Array).size(), 2, "one or two ways on")
			if r == 0:
				assert_false(seen.has("elite") or seen.has("safehouse"), "seed %d: no elite or safehouse first" % s)
			if r < m.rows.size() - 1:
				var forks := 0
				for n in row:
					if (n["next"] as Array).size() == 2:
						forks += 1
				assert_gt(forks, 0, "seed %d row %d: some node forks, so routes keep offering choices" % [s, r])
				for n in row:
					for c in n["next"]:
						var t := str(m.rows[r + 1][int(c)]["type"])
						assert_false(t == n["type"] and t != "mission", "seed %d: no %s straight after another" % [s, t])
		assert_gte(int(counts.get("safehouse", 0)), 1, "seed %d has a safehouse" % s)
		assert_gte(int(counts.get("elite", 0)), 1, "seed %d has an elite" % s)


func test_the_same_seed_gives_the_same_map() -> void:
	assert_eq(OperationMap.generate(7, 1).to_dict(), OperationMap.generate(7, 1).to_dict())
	var different := false
	for s in range(1, 10):
		if OperationMap.generate(s, 0).to_dict() != OperationMap.generate(s + 100, 0).to_dict():
			different = true
	assert_true(different, "different seeds give different maps")


# --- Moving through the map --------------------------------------------------------

func test_choosing_a_node_plays_its_fights_then_opens_the_next_row() -> void:
	var run := RunState.start("infiltrator", "dps", 4)
	run.begin_operation()
	assert_eq(run.phase, RunState.Phase.MAP)
	var choices := run.choices()
	assert_eq(choices.size(), (run.op_map.rows[0] as Array).size(), "the whole first row is open")
	assert_false(run.choose_node("boss"), "the boss isn't reachable yet")
	var mission := _first_of(run, "mission")
	assert_true(run.choose_node(str(mission["id"])))
	assert_eq(run.phase, RunState.Phase.MISSION)
	assert_between(run.fights_in_mission(), 2, 3, "a mission is two or three fights")
	var report := {}
	for i in run.fights_in_mission():
		report = run.resolve_fight(_easy_fight(run))
	assert_true(report["node_complete"])
	assert_eq(run.phase, RunState.Phase.MAP)
	var next_ids: Array = []
	for c in run.choices():
		next_ids.append(c["id"])
	var expected: Array = []
	for col in mission["next"]:
		expected.append(run.op_map.rows[1][col]["id"])
	assert_eq(next_ids, expected, "only the connected nodes of the next row open")


func test_beating_the_boss_ends_the_operation_and_raises_heat() -> void:
	var run := RunState.start("enforcer", "tank", 2)
	run.begin_operation()
	assert_eq(run.mission_name(), "The Monte Carlo Casino")
	run.enter_node("boss")
	assert_true(run.is_boss_fight())
	assert_eq(run.boss_id(), "dancer")
	var report := run.resolve_fight(_easy_fight(run))
	assert_true(report["operation_complete"])
	assert_true(report["notable"])
	assert_eq(run.phase, RunState.Phase.BRIEFING)
	assert_eq(run.operation, 2)
	assert_eq(run.heat, 1)
	assert_eq(run.mission_name(), "The Embassy Ball")


func test_the_mountain_base_boss_node_ends_at_the_syndicates_head() -> void:
	var run := RunState.start("enforcer", "tank", 2)
	run.operation = 3
	run.begin_operation()
	run.enter_node("boss")
	assert_eq(run.fights_in_mission(), 2)
	assert_eq(run.boss_id(), "ace_of_spies")
	run.resolve_fight(_easy_fight(run))
	assert_eq(run.boss_id(), Bosses.FINAL, "then the head of the Syndicate")


func test_an_elite_is_one_harder_fight() -> void:
	var run := RunState.start("infiltrator", "dps", 4)
	run.begin_operation()
	var mission := _first_of(run, "mission")
	run.enter_node(str(mission["id"]))
	var trash_health := 0.0
	for u in run.next_fight_setup()["units"]:
		if u["team"] == "enemies":
			trash_health += float(u["max_health"])
	run.enter_node(str(_first_of(run, "elite")["id"]))
	assert_eq(run.fights_in_mission(), 1, "an elite is a single fight")
	var elite_health := 0.0
	var elites := 0
	for u in run.next_fight_setup()["units"]:
		if u["team"] == "enemies":
			elite_health += float(u["max_health"])
			elites += 1
	assert_gt(elites, 3, "a bigger team")
	assert_gt(elite_health, trash_health * 1.4, "and much tougher than a trash pack")
	var report := run.resolve_fight(_easy_fight(run))
	assert_true(report["node_complete"])
	assert_true(report["notable"], "an elite win gets the full report")
	var rare := false
	for item in report["loot"]:
		if Items.RARITIES.find(str(item["rarity"])) >= 1:
			rare = true
	assert_true(rare, "elites always drop something better than standard")


# --- Node types -----------------------------------------------------------------------

func test_a_safehouse_fully_heals_and_revives_the_team() -> void:
	var run := RunState.start("infiltrator", "dps", 4)
	run.begin_operation()
	run.enter_node(str(_first_of(run, "mission")["id"]))
	run.resolve_fight(_easy_fight(run))
	var mate_id := str(run.teammates[0]["id"])
	run.team_state[mate_id] = {"health_fraction": 0.0, "resource": 0.0, "downed": true}
	run.team_state[RunState.PLAYER_ID] = {"health_fraction": 0.2, "resource": 0.0, "downed": false}
	var result := run.enter_node(str(_first_of(run, "safehouse")["id"]))
	assert_eq(str(result["type"]), "safehouse")
	assert_has(result["revived"], str(run.teammates[0]["name"]))
	for u in run.next_fight_setup()["units"]:
		if u["team"] == "agents":
			assert_almost_eq(float(u.get("health", u["max_health"])), float(u["max_health"]), 0.01, str(u["id"]) + " at full health")
			assert_false(bool(u.get("downed", false)))
	assert_eq(run.phase, RunState.Phase.MAP)


func test_fights_earn_credits_to_spend_at_the_fence() -> void:
	var run := RunState.start("infiltrator", "dps", 4)
	run.begin_operation()
	assert_eq(run.credits, 0)
	run.enter_node(str(_first_of(run, "mission")["id"]))
	run.resolve_fight(_easy_fight(run))
	assert_eq(run.credits, RunState.TRASH_CREDITS, "a trash fight pays")
	var result := run.enter_node(str(_first_of(run, "fence")["id"]))
	assert_eq(str(result["type"]), "fence")
	assert_eq(run.fence_stock.size(), Fence.STOCK_SIZE + Fence.CONSUMABLE_STOCK, "three items and two consumables")
	var item: Dictionary = run.fence_stock[0]
	var price := Fence.price(item)
	run.credits = price - 1
	assert_false(run.buy(str(item["id"])), "not enough credits")
	run.credits = price + 5
	assert_true(run.buy(str(item["id"])))
	assert_eq(run.credits, 5)
	assert_true(run.player.bag.has(item), "bought gear goes in the bag")
	assert_false(run.fence_stock.has(item))
	assert_true(run.sell(str(item["id"])))
	assert_eq(run.credits, 5 + Fence.sell_price(item))
	assert_false(run.player.bag.has(item))
	assert_lt(Fence.sell_price(item), price, "the fence buys low and sells high")


func test_intel_reveals_the_boss_and_hidden_nodes() -> void:
	var run := RunState.start("infiltrator", "dps", 4)
	run.begin_operation()
	var hidden := 0
	for row in run.op_map.rows:
		for n in row:
			if n["hidden"]:
				hidden += 1
	assert_gt(hidden, 0, "some nodes are hidden")
	assert_true(run.op_map.boss["hidden"], "the boss is unknown")
	assert_eq(run.op_map.shown_type(run.op_map.boss), "unknown")
	var result := run.enter_node(str(_first_of(run, "intel")["id"]))
	assert_eq(str(result["type"]), "intel")
	assert_has(result["bosses"], "The Dancer")
	for row in run.op_map.rows:
		for n in row:
			assert_false(n["hidden"], "all revealed")
	assert_eq(run.op_map.shown_type(run.op_map.boss), "boss")


func test_hidden_nodes_show_once_they_can_be_chosen() -> void:
	var m := OperationMap.generate(5, 0)
	for row in m.rows:
		for n in row:
			n["hidden"] = true
	assert_eq(m.shown_type(m.rows[1][0]), "unknown")
	m.route.append(str(m.rows[0][0]["id"]))
	var first_next: Dictionary = m.rows[1][m.rows[0][0]["next"][0]]
	assert_ne(m.shown_type(first_next), "unknown", "a node you can pick now is never a mystery")


# --- Saving and downed agents --------------------------------------------------------

func test_saving_mid_map_continues_on_the_same_map_and_route() -> void:
	var run := RunState.start("infiltrator", "dps", 6)
	run.begin_operation()
	run.choose_node(str(_first_of(run, "mission")["id"]))
	run.resolve_fight(_easy_fight(run))
	var path := "user://test_map_save.json"
	assert_true(SaveGame.save(run, path))
	var loaded := SaveGame.load_run(path)
	SaveGame.clear(path)
	assert_eq(loaded.op_map.to_dict(), run.op_map.to_dict(), "the same map")
	assert_eq(loaded.op_map.route, run.op_map.route, "the same route")
	assert_eq(loaded.phase, run.phase)
	assert_eq(loaded.fight_index, run.fight_index)
	assert_eq(loaded.fights_in_mission(), run.fights_in_mission())
	assert_eq(loaded.credits, run.credits)
	while loaded.phase == RunState.Phase.MISSION:
		loaded.resolve_fight(_easy_fight(loaded))
	while run.phase == RunState.Phase.MISSION:
		run.resolve_fight(_easy_fight(run))
	var a: Array = []
	var b: Array = []
	for c in run.choices():
		a.append(c["id"])
	for c in loaded.choices():
		b.append(c["id"])
	assert_eq(b, a, "and the same choices next")


func test_downed_agents_stay_down_between_nodes_and_are_lost_at_the_operation_end() -> void:
	var run := RunState.start("infiltrator", "dps", 1)
	run.begin_operation()
	run.enter_node("boss")
	var enc := _easy_fight(run)
	var mate: Dictionary = run.teammates[0]
	enc.unit(str(mate["id"])).downed = true
	for u in enc.units:
		if u.team == SimUnit.Team.AGENTS and u.rest_revive:
			u.downed = true
	var report := run.resolve_fight(enc)
	assert_has(report["fallen"], str(mate["name"]))
	assert_false(report["run_over"])
	run.begin_operation()
	for m in run.teammates:
		assert_ne(m["id"], mate["id"], "replaced by a fresh recruit")
	assert_eq(run.teammates.size(), 4)


func test_the_player_left_down_when_the_boss_falls_dies() -> void:
	var run := RunState.start("confessor", "healer", 1)
	run.begin_operation()
	run.enter_node("boss")
	var enc := _easy_fight(run)
	for u in enc.units:
		if u.team == SimUnit.Team.AGENTS and (u.id == RunState.PLAYER_ID or u.rest_revive):
			u.downed = true
	var report := run.resolve_fight(enc)
	assert_true(report["run_over"])
	assert_eq(run.phase, RunState.Phase.DEAD)
	assert_string_contains(str(run.death["cause"]), "Left behind")


# --- The map screen ---------------------------------------------------------------

func test_the_map_screen_shows_types_route_and_position() -> void:
	SaveGame.current_path = "user://test_map_screen_save.json"
	Legacy.current_path = "user://test_map_screen_legacy.json"
	var screen: RunScreen = add_child_autofree(load("res://scenes/run/run_screen.tscn").instantiate())
	screen.recruit("infiltrator")
	screen.run = RunState.start("infiltrator", "dps", 4)
	screen._on_start_mission()
	await wait_process_frames(2)
	var panel: MapPanel = screen.find_child("MapPanel", true, false)
	assert_not_null(panel, "the map is showing")
	var text := ""
	for b in panel.find_children("*", "Button", true, false):
		text += (b as Button).text + " "
	assert_string_contains(text, "MISSION")
	assert_string_contains(text, "BOSS")
	var open := 0
	for b in panel.find_children("*", "Button", true, false):
		if not (b as Button).disabled:
			open += 1
	assert_eq(open, screen.run.choices().size(), "only the choices can be clicked")
	var mission := _first_of(screen.run, "mission")
	screen._on_node_chosen(str(mission["id"]))
	await wait_process_frames(2)
	assert_not_null(screen.find_child("FightView", true, false), "a mission opens its first fight")
	while screen.run.phase == RunState.Phase.MISSION:
		screen.run.resolve_fight(_easy_fight(screen.run))
	Autopilot.roll_drops(screen.run)
	screen.run.take_reward(0)
	screen.show_map()
	await wait_process_frames(2)
	panel = screen.find_child("MapPanel", true, false)
	assert_eq(panel.route_ids(), [str(mission["id"])], "the route so far")
	assert_eq(panel.position_id(), str(mission["id"]), "where the team is")
	SaveGame.clear()
	Legacy.clear()
	SaveGame.current_path = SaveGame.PATH
	Legacy.current_path = Legacy.PATH


func test_a_safehouse_on_screen_opens_the_rule_editor() -> void:
	SaveGame.current_path = "user://test_map_screen_save.json"
	Legacy.current_path = "user://test_map_screen_legacy.json"
	var screen: RunScreen = add_child_autofree(load("res://scenes/run/run_screen.tscn").instantiate())
	screen.recruit("infiltrator")
	screen.run = RunState.start("infiltrator", "dps", 4)  # a seed whose map has a Fence
	screen.run.begin_operation()
	screen.run.op_map.route.append(str(screen.run.op_map.rows[0][0]["id"]))
	var safehouse := _first_of(screen.run, "safehouse")
	screen._enter(str(safehouse["id"]))
	await wait_process_frames(2)
	assert_not_null(screen.find_child("DebriefPanel", true, false), "the rule editor is open")
	var fence := _first_of(screen.run, "fence")
	screen._enter(str(fence["id"]))
	await wait_process_frames(2)
	assert_not_null(screen.find_child("FencePanel", true, false), "the fence opens its shop")
	SaveGame.clear()
	Legacy.clear()
	SaveGame.current_path = SaveGame.PATH
	Legacy.current_path = Legacy.PATH
