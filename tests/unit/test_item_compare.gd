extends GutTest
## Spec 005, ticket 01: one item comparison and one item tooltip everywhere.


func _item(slot: String, stats: Dictionary, extra := {}) -> Dictionary:
	var item := {"id": "i_%d" % randi(), "name": "Test " + slot, "slot": slot, "rarity": "field", "item_level": 3, "stats": stats}
	item.merge(extra, true)
	return item


func _change(cmp: Dictionary, stat: String) -> int:
	for line in cmp["lines"]:
		if str(line["stat"]) == stat:
			return int(line["change"])
	return 0


func test_comparing_against_a_worn_item_gives_each_stat_change() -> void:
	var worn := _item("chest", {"armor": 10, "stamina": 6})
	var new := _item("chest", {"armor": 14, "might": 5})
	var cmp := Items.compare(new, worn)
	assert_false(cmp["empty"])
	assert_eq(_change(cmp, "armor"), 4, "gains")
	assert_eq(_change(cmp, "might"), 5, "a new stat")
	assert_eq(_change(cmp, "stamina"), -6, "a stat the worn item had is lost")


func test_comparing_against_an_empty_slot_gains_everything() -> void:
	var cmp := Items.compare(_item("head", {"stamina": 8}), {})
	assert_true(cmp["empty"], "nothing worn there")
	assert_eq(_change(cmp, "stamina"), 8)


func test_weapon_damage_is_compared_too() -> void:
	var cmp := Items.compare(_item("weapon", {"might": 4}, {"weapon_damage": 30}), _item("weapon", {"might": 4}, {"weapon_damage": 22}))
	assert_eq(_change(cmp, "weapon_damage"), 8)
	assert_eq(_change(cmp, "might"), 0)


func test_the_trick_is_named_and_a_lost_trick_too() -> void:
	var trick := {"id": "t", "text": "Crits leave the target Off balance."}
	var cmp := Items.compare(_item("hands", {"precision": 5}, {"trick": trick}), _item("hands", {"precision": 5}, {"trick": {"id": "u", "text": "Old trick."}}))
	assert_eq(cmp["trick"], trick["text"])
	assert_eq(cmp["worn_trick"], "Old trick.")


func test_the_tooltip_says_empty_slot_and_colours_gains_and_losses() -> void:
	var p := AgentProgress.new("enforcer", "tank", 3)
	var tip := ItemTooltip.text_for(_item("feet", {"armor": 5}), p)
	assert_string_contains(tip, "empty slot")
	p.bag.append(_item("feet", {"armor": 9, "wits": 2}))
	p.equip(str(p.bag[0]["id"]))
	tip = ItemTooltip.text_for(_item("feet", {"armor": 5, "stamina": 3}), p)
	assert_string_contains(tip, "-4 Armor")
	assert_string_contains(tip, "+3 Stamina")
	assert_string_contains(tip, "-2 Wits")
	var control := ItemTooltip.make(_item("feet", {"armor": 5}), p)
	assert_true(control is ItemTooltip)
	control.free()


func _cards_in(node: Node) -> Array:
	return node.find_children("*", "ItemCard", true, false)


func test_the_same_tooltip_shows_on_items_in_rewards_the_fence_and_the_debrief() -> void:
	var run := RunState.start("infiltrator", "dps", 1)
	var rng := RandomNumberGenerator.new()
	var item := Items.generate(rng, 3, "field", "chest")
	# Rewards
	var reward = add_child_autofree(RewardPanel.new([{"kind": "gear", "item": item, "reason": "Better chest."}], false, run.player))
	# The Fence
	run.fence_stock = [Items.generate(rng, 3, "field", "head")]
	var fence = add_child_autofree(FencePanel.new(run))
	# The debrief
	var loot := Items.generate(rng, 3, "field", "legs")
	run.player.bag.append(loot)
	var debrief = add_child_autofree(DebriefPanel.new(run.player, [loot]))
	await wait_process_frames(1)
	for panel in [reward, fence, debrief]:
		var cards := _cards_in(panel)
		assert_gt(cards.size(), 0, "%s shows item cards" % panel.name)
		for card in cards:
			var tip: Control = card._make_custom_tooltip("")
			assert_true(tip is ItemTooltip, "%s: the item tooltip" % panel.name)
			tip.free()
