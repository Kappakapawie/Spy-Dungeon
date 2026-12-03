extends GutTest
## Legacy upgrades, unlocks, run history and the codex (ticket 09).

const TEST_PATH := "user://test_legacy.json"


func _ids(upgrades: Array) -> Array:
	var ids: Array = []
	for u in upgrades:
		ids.append(u["id"])
	return ids


func test_a_new_legacy_has_the_three_starting_classes() -> void:
	var l := Legacy.new()
	assert_eq(l.unlocked, ClassKits.STARTING)


func test_three_different_offers_the_same_for_the_same_seed() -> void:
	var l := Legacy.new()
	var a := _ids(l.offers(0, 7))
	var b := _ids(l.offers(0, 7))
	assert_eq(a.size(), 3)
	assert_eq(a, b)
	assert_ne(a[0], a[1])
	assert_ne(a[1], a[2])
	assert_ne(a[0], a[2])


func test_extra_talent_points_need_heat() -> void:
	var l := Legacy.new()
	for s in 30:
		assert_false(_ids(l.offers(0, s)).has("extra_talent"), "never offered at Heat 0")
	var seen := false
	for s in 30:
		if _ids(l.offers(2, s)).has("extra_talent"):
			seen = true
	assert_true(seen, "offered once Heat has been reached")


func test_stat_bonuses_stop_at_15_percent() -> void:
	var l := Legacy.new()
	for i in 5:
		assert_true(l.take("health_bonus"))
	assert_almost_eq(l.stat_bonus_total(), 0.15, 0.0001)
	assert_false(l.take("health_bonus"), "health bonus maxed")
	for s in 20:
		for id in _ids(l.offers(3, s)):
			assert_false(str(id).ends_with("_bonus"), "no more stat bonuses past the cap")


func test_classes_without_a_kit_cannot_be_unlocked_yet() -> void:
	var l := Legacy.new()
	for u in l.pool():
		var id := str(u["id"])
		if id.begins_with("unlock_"):
			assert_true(FileAccess.file_exists("res://data/classes/%s.json" % id.trim_prefix("unlock_")))
	if not FileAccess.file_exists("res://data/classes/diplomat.json"):
		assert_false(l.take("unlock_diplomat"))


func test_a_new_agent_gets_its_legacy() -> void:
	var l := Legacy.new()
	l.upgrades = {"extra_talent": 2, "extra_rule": 2, "free_skill": 1, "starting_kit": 1, "health_bonus": 2}
	var run := RunState.start("infiltrator", "dps", 3, l)
	var p := run.player
	assert_eq(p.level, 1)
	assert_eq(p.talent_points, 2, "two talent points at level 1")
	assert_eq(p.rule_slots, 6)
	assert_eq(p.skill_offers.size(), 1, "one extra skill to choose")
	assert_eq(p.bag.size() + p.equipped.size(), 1, "a starting item")
	var plain := AgentBuilder.build(AgentProgress.new("infiltrator").build_spec())
	var blessed := AgentBuilder.build(p.build_spec())
	var gear_health := 0.0
	for item in p.equipped.values():
		gear_health += 10.0 * float(item["stats"].get("stamina", 0))
	assert_almost_eq(float(blessed["max_health"]), (float(plain["max_health"]) + gear_health) * 1.06, 0.01, "+6% health")


func test_the_legacy_and_history_survive_saving() -> void:
	var l := Legacy.new()
	l.take("extra_rule")
	var run := RunState.start("enforcer", "tank", 1)
	run.death = {"cause": "The team was wiped out", "where": "The Monte Carlo Casino, fight 3 of 5"}
	l.record(run, 12.5)
	assert_true(l.save(TEST_PATH))
	var loaded := Legacy.load_or_new(TEST_PATH)
	Legacy.clear(TEST_PATH)
	assert_eq(loaded.times_taken("extra_rule"), 1)
	assert_eq(loaded.history.size(), 1)
	assert_eq(loaded.history[0]["codename"], run.codename)
	assert_eq(loaded.unlocked, ClassKits.STARTING)


func test_the_codex_covers_every_class_and_boss() -> void:
	assert_eq(Codex.classes().size(), 9)
	var boss_ids: Array = []
	for b in Codex.bosses():
		boss_ids.append(b["id"])
		assert_ne(str(b["inspired_by"]), "")
	for id in Bosses.IDS:
		assert_has(boss_ids, id)
