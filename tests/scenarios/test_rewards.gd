extends GutTest
## Rewards are choices (spec 002, ticket 03): after a Mission or Elite the
## player picks one of a few seeded offers that lean toward the agent.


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


## Plays a node of the given type to its end and returns the last report.
func _clear_node(run: RunState, type: String) -> Dictionary:
	run.enter_node(str(_first_of(run, type)["id"]) if type != "boss" else "boss")
	var report := {}
	while run.phase == RunState.Phase.MISSION:
		report = run.resolve_fight(_easy_fight(run))
	return report


func _run(class_id: String = "infiltrator", role: String = "dps", s: int = 4) -> RunState:
	var run := RunState.start(class_id, role, s)
	run.begin_operation()
	return run


# --- Offers -------------------------------------------------------------------------

func test_a_mission_ends_with_three_offers_to_pick_from() -> void:
	var run := _run()
	_clear_node(run, "mission")
	assert_eq(run.reward_offers.size(), 3, "three rewards on offer")
	var kinds: Array = []
	for o in run.reward_offers:
		kinds.append(o["kind"])
	assert_has(kinds, "gear")
	assert_true(kinds.has("credits") or kinds.has("consumable"), "a supply: credits or a consumable")
	assert_false(run.choose_node(str(run.choices()[0]["id"])), "the reward comes before moving on")
	assert_false(run.take_reward(5), "only an offer on the table")
	var supply := kinds.find("credits") if kinds.has("credits") else kinds.find("consumable")
	assert_true(run.take_reward(supply))
	assert_eq(run.reward_offers.size(), 0)
	var paid := Rewards.CREDITS if kinds.has("credits") else 0
	assert_eq(run.credits, RunState.TRASH_CREDITS * run.op_map.position()["fights"] + paid)
	assert_true(run.choose_node(str(run.choices()[0]["id"])), "then the map opens")


func test_taking_gear_or_a_skill_gives_it_to_the_agent() -> void:
	var run := _run()
	_clear_node(run, "mission")
	var gear: Dictionary = run.reward_offers.filter(func(o): return o["kind"] == "gear")[0]
	run.take_reward(run.reward_offers.find(gear))
	var item: Dictionary = gear["item"]
	assert_true(run.player.bag.has(item) or run.player.equipped.values().has(item), "the item is the agent's")
	var other: RunState
	var skills: Array = []
	for s in range(9, 30):
		other = _run("enforcer", "tank", s)
		_clear_node(other, "mission")
		skills = other.reward_offers.filter(func(o): return o["kind"] == "skill")
		if not skills.is_empty():
			break
	assert_eq(skills.size(), 1, "a skill is on offer (or a behaviour, in its place)")
	other.take_reward(other.reward_offers.find(skills[0]))
	assert_has(other.player.learned, str(skills[0]["skill"]))


func test_the_boss_gives_its_loot_table_not_a_choice() -> void:
	var run := _run()
	_clear_node(run, "boss")
	assert_eq(run.reward_offers.size(), 0)


func test_the_same_seed_gives_the_same_offers() -> void:
	var a := _run("confessor", "healer", 11)
	var b := _run("confessor", "healer", 11)
	_clear_node(a, "mission")
	_clear_node(b, "mission")
	assert_eq(JSON.stringify(a.reward_offers), JSON.stringify(b.reward_offers))


func test_offers_lean_toward_the_agents_role() -> void:
	var tank_skills := 0
	var dps_skills := 0
	var tank := AgentProgress.new("enforcer", "tank", 1)
	var dps := AgentProgress.new("enforcer", "dps", 1)
	for s in 80:
		for o in Rewards.offers(tank, s, false, 3):
			if o["kind"] == "skill" and Rewards.skill_role("enforcer", str(o["skill"])) == "tank":
				tank_skills += 1
		for o in Rewards.offers(dps, s, false, 3):
			if o["kind"] == "skill" and Rewards.skill_role("enforcer", str(o["skill"])) == "tank":
				dps_skills += 1
	assert_gt(tank_skills, dps_skills * 1.5, "a tank is offered tank skills more often (%d vs %d)" % [tank_skills, dps_skills])


func test_offered_gear_suits_the_class() -> void:
	var p := AgentProgress.new("confessor", "healer", 1)
	var offered := 0.0
	var random := 0.0
	for s in 60:
		var rng := RandomNumberGenerator.new()
		rng.seed = s + 1000
		random += Items.score(Items.generate(rng, 3, "standard"), "confessor")
		for o in Rewards.offers(p, s, false, 3):
			if o["kind"] == "gear":
				var item: Dictionary = o["item"]
				offered += Items.score(item, "confessor") / float(Items.RARITY_BUDGET[item["rarity"]])
	assert_gt(offered, random * 1.2, "offered gear has the stats this class wants")


func test_every_offer_says_why_it_suits_the_agent() -> void:
	var p := AgentProgress.new("enforcer", "tank", 1)
	for s in 20:
		for o in Rewards.offers(p, s, false, 3):
			assert_ne(str(o.get("reason", "")), "", "%s has a reason" % o["kind"])
	var reason := Rewards.skill_reason(p, "pummel")
	assert_string_contains(reason.to_lower(), "rule", "an interrupt fits the tank's enemy-casting rule: " + reason)


func test_elites_offer_more_and_better() -> void:
	var p := AgentProgress.new("infiltrator", "dps", 1)
	for s in 30:
		var offers := Rewards.offers(p, s, true, 3)
		assert_eq(offers.size(), 4, "a choice of four")
		for o in offers:
			if o["kind"] == "gear":
				assert_gte(Items.RARITIES.find(str(o["item"]["rarity"])), 1, "never standard gear")


# --- Teammates and saving ----------------------------------------------------------

func test_ai_teammates_take_a_reward_after_each_fight_node() -> void:
	var run := _run()
	_clear_node(run, "mission")
	for mate in run.teammates:
		assert_eq((mate.get("rewards", []) as Array).size(), 1, str(mate["name"]) + " took a reward")
	for mate in run.teammates:
		var reward: Dictionary = mate["rewards"][0]
		var progress := run.teammate_progress(mate)
		if reward["kind"] == "gear":
			assert_true(progress.equipped.values().has(reward["item"]) or progress.bag.has(reward["item"]), "and carries the gear")
		elif reward["kind"] == "skill":
			assert_has(progress.learned, str(reward["skill"]), "or the skill")


func test_pending_offers_survive_saving() -> void:
	var run := _run()
	_clear_node(run, "mission")
	var path := "user://test_rewards_save.json"
	SaveGame.save(run, path)
	var loaded := SaveGame.load_run(path)
	SaveGame.clear(path)
	var saved_form := JSON.stringify(JSON.parse_string(JSON.stringify(run.reward_offers)))
	assert_eq(JSON.stringify(loaded.reward_offers), saved_form, "the same offers, as saved")
	assert_true(loaded.take_reward(0), "and one can still be taken")


# --- The screen -------------------------------------------------------------------

func test_the_reward_screen_shows_the_offers_and_returns_to_the_map() -> void:
	SaveGame.current_path = "user://test_rewards_screen_save.json"
	Legacy.current_path = "user://test_rewards_screen_legacy.json"
	var screen: RunScreen = add_child_autofree(load("res://scenes/run/run_screen.tscn").instantiate())
	screen.recruit("infiltrator")
	screen.run = _run()
	var report := _clear_node(screen.run, "mission")
	screen._continue_mission(report)
	await wait_process_frames(2)
	var panel := screen.find_child("RewardPanel", true, false)
	assert_not_null(panel, "the reward choice is showing")
	var buttons := panel.find_children("*", "Button", true, false)
	assert_eq(buttons.size(), 3, "one button per offer")
	var text := ""
	for b in buttons:
		text += (b as Button).text + " "
	assert_string_contains(text, str(screen.run.reward_offers[0]["reason"]))
	(buttons[0] as Button).pressed.emit()
	await wait_process_frames(2)
	assert_eq(screen.run.reward_offers.size(), 0)
	assert_not_null(screen.find_child("MapPanel", true, false), "back to the map")
	SaveGame.clear()
	Legacy.clear()
	SaveGame.current_path = SaveGame.PATH
	Legacy.current_path = Legacy.PATH
