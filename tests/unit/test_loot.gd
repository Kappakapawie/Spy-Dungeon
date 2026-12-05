extends GutTest
## Spec 005, ticket 04 (decision 0063): the team rolls need or greed on gear.


func _item(slot: String, stats: Dictionary) -> Dictionary:
	return {"id": "drop_%s_%d" % [slot, stats.hash()], "name": "Test " + slot, "slot": slot, "rarity": "field", "item_level": 3, "stats": stats}


func _agent(class_id: String, role: String) -> AgentProgress:
	return AgentProgress.new(class_id, role, 3)


func _team(player_choice: String, mates: Array) -> Array:
	var team: Array = [{"id": "player", "name": "Knife", "progress": _agent("infiltrator", "dps"), "choice": player_choice}]
	for i in mates.size():
		team.append({"id": "mate_%d" % i, "name": "Mate %d" % i, "progress": mates[i], "choice": ""})
	return team


func _roll_of(result: Dictionary, id: String) -> Dictionary:
	for r in result["rolls"]:
		if str(r["id"]) == id:
			return r
	return {}


func test_need_beats_greed() -> void:
	# An Enforcer needs stamina and armour; the player greeds.
	var item := _item("chest", {"stamina": 20, "armor": 12})
	for s in 20:
		var result := Loot.roll(item, _team(Loot.GREED, [_agent("enforcer", "tank")]), s)
		assert_eq(str(_roll_of(result, "mate_0")["choice"]), Loot.NEED)
		assert_eq(str(result["winner"]), "mate_0", "need wins whatever the dice (seed %d)" % s)


func test_nobody_needs_an_item_that_is_no_upgrade() -> void:
	var tank := _agent("enforcer", "tank")
	var worn := _item("head", {"stamina": 40, "armor": 30})
	tank.pick_up(worn)
	tank.equip(str(worn["id"]))
	assert_eq(Loot.choice_for(tank, _item("head", {"stamina": 4})), Loot.GREED, "worse than what it wears")
	assert_eq(Loot.choice_for(_agent("confessor", "healer"), _item("weapon", {"might": 20})), Loot.GREED, "not its stats")
	assert_eq(Loot.choice_for(_agent("confessor", "healer"), _item("weapon", {"intellect": 20})), Loot.NEED, "its stats, empty slot")


func test_a_piece_nobody_needs_goes_to_greed() -> void:
	var tank := _agent("enforcer", "tank")
	var healer := _agent("confessor", "healer")
	var result := Loot.roll(_item("hands", {"precision": 6}), _team(Loot.PASS, [healer]), 3)
	assert_eq(str(_roll_of(result, "mate_0")["choice"]), Loot.GREED)
	assert_eq(str(result["winner"]), "mate_0", "the only greed wins")
	result = Loot.roll(_item("hands", {"precision": 6}), _team(Loot.GREED, [healer, tank]), 3)
	assert_ne(str(result["winner"]), "", "someone always gets it")
	var won := _roll_of(result, str(result["winner"]))
	for r in result["rolls"]:
		if str(won["choice"]) == Loot.GREED:
			assert_ne(str(r["choice"]), Loot.NEED, "greed only wins when nobody needs")
		if str(r["choice"]) == str(won["choice"]):
			assert_lte(int(r["roll"]), int(won["roll"]), "the highest roll of the winning kind wins")


func test_pass_is_respected() -> void:
	var item := _item("legs", {"might": 20, "stamina": 10})
	for s in 10:
		var result := Loot.roll(item, _team(Loot.PASS, [_agent("confessor", "healer")]), s)
		assert_ne(str(result["winner"]), "player")
		assert_eq(int(_roll_of(result, "player")["roll"]), 0, "no roll when passing")


func test_the_same_seed_gives_the_same_rolls() -> void:
	var item := _item("feet", {"stamina": 8, "armor": 5})
	var a := Loot.roll(item, _team(Loot.NEED, [_agent("enforcer", "tank"), _agent("confessor", "healer")]), 42)
	var b := Loot.roll(item, _team(Loot.NEED, [_agent("enforcer", "tank"), _agent("confessor", "healer")]), 42)
	assert_eq(a["rolls"], b["rolls"])
	assert_eq(a["winner"], b["winner"])
	for r in a["rolls"]:
		assert_between(int(r["roll"]), 1, 100)


func test_every_roll_says_why() -> void:
	var result := Loot.roll(_item("chest", {"stamina": 20, "armor": 12}), _team(Loot.GREED, [_agent("enforcer", "tank")]), 1)
	var tank_line := str(_roll_of(result, "mate_0")["reason"])
	assert_string_contains(tank_line, "need")
	assert_string_contains(tank_line, "Stamina")
	assert_string_contains(Loot.line(_roll_of(result, "mate_0")), "Mate 0: need")


# --- In the run ----------------------------------------------------------------------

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


func _clear_first(run: RunState, type: String) -> void:
	for row in run.op_map.rows:
		for n in row:
			if n["type"] == type:
				run.enter_node(str(n["id"]))
				while run.phase == RunState.Phase.MISSION:
					run.resolve_fight(_easy_fight(run))
				return


func test_missions_and_elites_drop_gear_and_rewards_offer_none() -> void:
	for type in ["mission", "elite"]:
		var run := RunState.start("infiltrator", "dps", 4)
		run.begin_operation()
		_clear_first(run, type)
		assert_gt(run.drops.size(), 0, "a %s drops gear for the team" % type)
		for o in run.reward_offers:
			assert_ne(str(o["kind"]), "gear", "no gear in the %s's reward offer" % type)


func test_a_teammate_wears_what_it_wins_in_its_next_fight() -> void:
	var run := RunState.start("infiltrator", "dps", 4)
	run.begin_operation()
	var item := Items.generate(RandomNumberGenerator.new(), run.player.level + 20, "classified", "chest")
	item["stats"] = {"stamina": 500, "armor": 300}
	run.drops = [item]
	var result := run.roll_drop(0, Loot.PASS)
	var tank: Dictionary = {}
	for mate in run.teammates:
		if str(mate["id"]) == str(result["winner"]):
			tank = mate
	assert_false(tank.is_empty(), "a teammate wins a huge chest piece the player passed on")
	assert_true(run.drops.is_empty())
	assert_eq(run.teammate_progress(tank).equipped.get("chest", {}), item, "it wears it")
	_clear_first(run, "mission")
	var unit: Dictionary = {}
	for u in run.next_fight_setup()["units"]:
		if str(u.get("id", "")) == str(tank["id"]):
			unit = u
	var bare := AgentBuilder.build(AgentProgress.new(str(tank["class"]), str(tank["role"]), run.player.level).build_spec({"id": "x"}))
	assert_gt(float(unit["max_health"]), float(bare["max_health"]) + 4000.0, "500 stamina shows in the next fight")


func test_the_player_wears_an_upgrade_they_win() -> void:
	var run := RunState.start("infiltrator", "dps", 4)
	run.begin_operation()
	run.teammates.clear()  # nobody to outroll the player
	var item := {"id": "dagger", "name": "Big Dagger", "slot": "weapon", "rarity": "classified", "item_level": 30,
		"stats": {"might": 400, "precision": 100}, "weapon_damage": 300}
	run.drops = [item]
	var result := run.roll_drop(0, Loot.NEED)
	assert_eq(str(result["winner"]), RunState.PLAYER_ID)
	assert_eq(run.player.equipped.get("weapon", {}), item, "an upgrade the player won is worn")
	assert_true(run.roll_log.has(result), "the rolls are kept for the screen")
