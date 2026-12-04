extends GutTest
## Spec 003, ticket 07: Classified and Top Secret gear carries a trick you can
## see (a trigger, a timing change, an extra opening or a skill change), and
## boss loot carries fixed tricks instead of small percentages.


func _rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


func _dummy(extra: Dictionary = {}) -> Dictionary:
	var d := {"id": "E", "name": "Dummy", "team": "enemies", "max_health": 1000000.0, "x": 2.0}
	d.merge(extra, true)
	return d


func _item_with(trick_id: String, slot: String = "") -> Dictionary:
	var trick := Tricks.make(trick_id, slot)
	return {"id": "test_" + trick_id, "name": "Test", "slot": trick.get("slot", "gadget"), "rarity": "classified",
		"item_level": 1, "stats": {}, "trick": trick}


func _used_times(enc: Encounter, ability: String) -> Array:
	var found: Array = []
	for e in enc.events_of_type("ability_used"):
		if e["ability"] == ability:
			found.append(float(e["tick"]) * Encounter.TICK)
	return found


func test_rare_gear_always_carries_a_trick_and_common_gear_never() -> void:
	for s in 60:
		for rarity in Items.RARITIES:
			var item := Items.generate(_rng(s), 5, rarity, "", "enforcer")
			if rarity in ["classified", "top_secret"]:
				assert_true(item.has("trick"), "%s %d" % [rarity, s])
			else:
				assert_false(item.has("trick"), "%s %d" % [rarity, s])


func test_tricks_fit_the_slot_and_the_class() -> void:
	for s in 200:
		var item := Items.generate(_rng(s), 5, "classified", "", "infiltrator")
		var trick: Dictionary = item["trick"]
		assert_true(Tricks.fits(str(trick["id"]), str(item["slot"]), "infiltrator"), "%s on %s" % [trick["id"], item["slot"]])
		assert_ne(str(trick["id"]), "quick_timer", "the Infiltrator has no timed skill")


func test_every_slot_can_roll_a_trick_for_every_class() -> void:
	for class_id in ClassKits.ALL:
		for slot in Items.SLOTS:
			assert_false(Tricks.pool_for(slot, class_id).is_empty(), "%s %s" % [class_id, slot])


func test_a_timing_trick_and_an_opening_trick_exist() -> void:
	var kinds := {}
	for id in Tricks.ALL:
		kinds[str(Tricks.ALL[id]["kind"])] = true
	for kind in ["timing", "opening", "trigger", "skill"]:
		assert_true(kinds.has(kind), kind)


func test_quick_timer_makes_timed_skills_come_round_faster() -> void:
	var spec := {"class": "enforcer", "id": "A", "role": "tank", "skills": ["inner_rage"], "x": 1.0}
	var plain := Encounter.new({"units": [AgentBuilder.build(spec), _dummy()]}, 1)
	var tricked_spec := spec.duplicate()
	tricked_spec["gear"] = [_item_with("quick_timer")]
	var tricked := Encounter.new({"units": [AgentBuilder.build(tricked_spec), _dummy()]}, 1)
	plain.step_seconds(30.0)
	tricked.step_seconds(30.0)
	assert_gt(_used_times(tricked, "inner_rage").size(), _used_times(plain, "inner_rage").size())


func test_double_tap_fires_the_first_skill_twice() -> void:
	var blast := {"id": "blast", "name": "Blast", "amount": 100.0, "reach": 30.0, "cooldown": 20.0, "physical": false}
	var enc := Encounter.new({"units": [{"id": "A", "team": "agents", "max_health": 5000.0, "abilities": [blast],
		"echo_first": true}, _dummy()]}, 1)
	enc.step_seconds(3.0)
	var hits := enc.events_of_type("damage").filter(func(e): return e["ability"] == "blast")
	assert_eq(hits.size(), 2, "the opener fires twice")
	assert_eq(_used_times(enc, "blast").size(), 1, "for one use")


func test_first_hit_leaves_an_opening_on_each_enemy_once() -> void:
	var jab := {"id": "jab", "name": "Jab", "amount": 10.0, "reach": 30.0, "cooldown": 1.0}
	var enc := Encounter.new({"units": [{"id": "A", "team": "agents", "max_health": 5000.0, "abilities": [jab],
		"first_hit_opens": "marked"}, _dummy()]}, 1)
	enc.step_seconds(0.5)
	assert_true(enc.unit("E").has_opening("marked"))
	var applied := enc.events_of_type("effect_applied").filter(func(e): return e["effect"] == "marked").size()
	enc.step_seconds(5.0)
	assert_eq(enc.events_of_type("effect_applied").filter(func(e): return e["effect"] == "marked").size(), applied, "only the first hit")


func test_combo_heal_heals_when_you_cash_in_an_opening() -> void:
	var mark := {"id": "mark", "name": "Mark", "effect": "none", "cooldown": 30.0, "reach": 30.0, "opens": "marked"}
	var cash := {"id": "cash", "name": "Cash", "amount": 50.0, "reach": 30.0, "cooldown": 30.0,
		"exploits": "marked", "exploit": {"damage": 2.0}}
	var enc := Encounter.new({"units": [{"id": "A", "team": "agents", "max_health": 1000.0, "health": 500.0,
		"abilities": [mark, cash], "combo_heal": 0.08}, _dummy()]}, 1)
	enc.step_seconds(4.0)
	assert_eq(enc.events_of_type("combo").size(), 1)
	assert_almost_eq(enc.unit("A").health, 580.0, 0.5, "8% of 1000")


func test_last_stand_shields_you_once_below_30_percent() -> void:
	var punch := {"id": "punch", "name": "Punch", "amount": 100.0, "cooldown": 1.0, "physical": false}
	var enc := Encounter.new({"units": [{"id": "A", "team": "agents", "max_health": 1000.0, "health": 350.0,
		"last_stand": 0.25}, _dummy({"abilities": [punch], "x": 1.0})]}, 1)
	enc.step_seconds(1.5)
	var shields := enc.events_of_type("effect_applied").filter(func(e): return e["effect"] == "last_stand")
	assert_eq(shields.size(), 1)
	enc.step_seconds(10.0)
	assert_eq(enc.events_of_type("effect_applied").filter(func(e): return e["effect"] == "last_stand").size(), 1, "once a fight")


func test_skill_change_tricks_change_the_skill() -> void:
	var spec := {"class": "infiltrator", "id": "A", "role": "dps", "skills": ["hemorrhage", "expose_weakness"],
		"gear": [_item_with("sharp_exploits"), _item_with("free_exploits", "legs"), _item_with("long_openings", "chest")]}
	var unit := AgentBuilder.build(spec)
	for ability in unit["abilities"]:
		if ability["id"] == "hemorrhage":
			var base: Dictionary = ClassKits.kit("infiltrator")["skills"]["hemorrhage"]
			assert_almost_eq(float(ability["exploit"]["damage"]), float(base["exploit"]["damage"]) * 1.25, 0.001)
			assert_true(bool(ability["exploit"]["refund"]))
		if ability["id"] == "expose_weakness":
			assert_almost_eq(float(ability["opens_for"]), Openings.duration("marked") * 1.5, 0.001)


func test_every_boss_item_carries_a_trick_and_no_small_percentage() -> void:
	for boss_id in Bosses.IDS:
		for template in Bosses.loot_table(boss_id):
			assert_true(template.has("trick"), "%s: %s" % [boss_id, template["name"]])
			assert_false(template.has("mods"), "%s: %s has no percentage mods" % [boss_id, template["name"]])
		for item in Bosses.drop(boss_id, _rng(1), 5):
			assert_true(item.has("trick"))
			assert_string_contains(Items.describe(item), str(item["trick"]["text"]))


func test_item_cards_and_reward_reasons_show_the_trick() -> void:
	var item := Items.generate(_rng(4), 5, "top_secret", "", "chemist")
	assert_string_contains(Items.describe(item), str(item["trick"]["text"]))
	var p := AgentProgress.new("chemist", "dps", 1)
	assert_string_contains(Rewards.gear_reason(p, item), "Trick:")


func test_tricks_survive_a_save_and_load() -> void:
	var p := AgentProgress.new("chemist", "dps", 1)
	var item := Items.generate(_rng(9), 5, "classified", "", "chemist")
	p.pick_up(item)
	p.equip(str(item["id"]))
	var back := AgentProgress.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	assert_eq_deep(back.equipped[str(item["slot"])]["trick"], item["trick"])
	var unit := AgentBuilder.build(back.build_spec({"id": "A"}))
	assert_true(unit.has("abilities"))


func test_tricks_raise_an_items_score_without_dwarfing_its_stats() -> void:
	var item := Items.generate(_rng(4), 5, "classified", "", "chemist")
	var plain := item.duplicate(true)
	plain.erase("trick")
	var with_trick := Items.score(item, "chemist")
	var without := Items.score(plain, "chemist")
	assert_gt(with_trick, without)
	assert_lte(with_trick, without * 1.5)
