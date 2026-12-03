extends GutTest
## Gear, loot and editable behaviour rules (ticket 06).


func _rng(s: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	return rng


func _total_points(item: Dictionary) -> int:
	var total := 0
	for stat in item["stats"]:
		total += int(item["stats"][stat])
	return total


func test_items_are_the_same_for_the_same_seed() -> void:
	assert_eq_deep(Items.generate(_rng(5), 3), Items.generate(_rng(5), 3))


func test_rarer_items_carry_more_stats() -> void:
	var plain := Items.generate(_rng(1), 5, "standard", "chest")
	var secret := Items.generate(_rng(1), 5, "top_secret", "chest")
	assert_eq(plain["slot"], "chest")
	assert_gt(_total_points(secret), _total_points(plain))
	assert_eq((plain["stats"] as Dictionary).size(), 2)
	assert_eq((secret["stats"] as Dictionary).size(), 3)


func test_weapons_add_weapon_damage() -> void:
	var weapon := Items.generate(_rng(2), 4, "field", "weapon")
	# 4 per level x 4 x 1.3 for Field rarity
	assert_eq(int(weapon["weapon_damage"]), 21)


func test_gear_stats_change_the_agent() -> void:
	var gear := [{"id": "a", "slot": "chest", "rarity": "standard", "stats": {"stamina": 20, "precision": 30, "might": 12}}]
	var plain := AgentBuilder.build({"class": "infiltrator"})
	var geared := AgentBuilder.build({"class": "infiltrator", "gear": gear})
	assert_almost_eq(float(geared["max_health"]) - float(plain["max_health"]), 200.0, 0.01, "+10 health per Stamina")
	assert_almost_eq(float(geared["crit"]) - float(plain["crit"]), 0.03, 0.0001, "+0.1% crit per Precision")
	assert_almost_eq(float(geared["power"]) - float(plain["power"]), 12.0, 0.01, "Might is power for focus users")


func test_intellect_helps_casters_and_might_does_not() -> void:
	var gear := [{"id": "b", "slot": "head", "rarity": "standard", "stats": {"intellect": 10, "might": 10}}]
	var plain := AgentBuilder.build({"class": "confessor"})
	var geared := AgentBuilder.build({"class": "confessor", "gear": gear})
	assert_almost_eq(float(geared["power"]) - float(plain["power"]), 10.0, 0.01, "only Intellect adds power")
	assert_almost_eq(float(geared["max_resource"]) - float(plain["max_resource"]), 50.0, 0.01, "+5 mana per Intellect")


func test_equipping_swaps_the_old_item_into_the_bag() -> void:
	var p := AgentProgress.new("enforcer", "tank")
	var first := Items.generate(_rng(3), 2, "standard", "chest")
	var second := Items.generate(_rng(4), 2, "classified", "chest")
	p.pick_up(first)
	p.pick_up(second)
	assert_true(p.equip(str(first["id"])))
	assert_eq(p.equipped["chest"], first)
	assert_true(p.equip(str(second["id"])))
	assert_eq(p.equipped["chest"], second)
	assert_has(p.bag, first, "old chest back in the bag")
	assert_false(p.equip("nope"))


func test_upgrades_score_higher_for_the_class() -> void:
	var p := AgentProgress.new("infiltrator")
	var good := {"id": "g", "slot": "hands", "rarity": "field", "stats": {"might": 20, "precision": 20}}
	var bad := {"id": "x", "slot": "hands", "rarity": "field", "stats": {"wits": 40}}
	assert_gt(p.upgrade_score(good), 0.0)
	assert_eq(p.upgrade_score(bad), 0.0, "Wits is worth nothing to an Infiltrator")
	p.pick_up(good)
	p.equip("g")
	assert_lt(p.upgrade_score(bad), 0.0, "worse than what is worn")


func test_agents_start_with_their_class_rules() -> void:
	var p := AgentProgress.new("confessor", "healer")
	assert_eq(p.rules.size(), 4)
	assert_eq(p.rules[0]["use"], "purge")


func test_rule_slots_limit_the_rules() -> void:
	var p := AgentProgress.new("infiltrator")
	assert_false(p.add_rule({"when": "always", "use": "kick"}), "4 of 4 slots used")
	assert_true(p.remove_rule(3))
	assert_true(p.add_rule({"when": "always", "use": "kick", "label": "x"}))
	assert_eq(p.rules[3]["use"], "kick")


func test_moving_a_rule_changes_its_priority() -> void:
	var p := AgentProgress.new("infiltrator")
	var first: String = p.rules[0]["use"]
	var second: String = p.rules[1]["use"]
	assert_true(p.move_rule(0, 1))
	assert_eq(p.rules[0]["use"], second)
	assert_eq(p.rules[1]["use"], first)
	assert_false(p.move_rule(0, -1), "can't move above the top")


func test_edited_rules_reach_the_fight() -> void:
	var p := AgentProgress.new("infiltrator")
	p.set_rule(0, {"when": "self_health_below", "below": 0.5, "use": "take_down", "label": "Panic button"})
	var enc := Encounter.new({"units": [AgentBuilder.build(p.build_spec({"id": "me"}))]}, 1)
	var me := enc.unit("me")
	assert_eq(me.rules[0].condition, SimRule.Condition.SELF_HEALTH_BELOW)
	assert_eq(me.rules[0].ability_id, "take_down")
	assert_eq(me.rules[0].label, "Panic button")
