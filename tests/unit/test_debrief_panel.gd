extends GutTest
## Smoke test for the debrief panel.


func test_loot_can_be_equipped_from_the_debrief() -> void:
	var p := AgentProgress.new("infiltrator")
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var item := Items.generate(rng, 2, "field", "hands")
	p.pick_up(item)
	var panel: DebriefPanel = add_child_autofree(DebriefPanel.new(p, [item]))
	assert_true(panel._add_rule.disabled, "4 of 4 rule slots used")
	panel._on_equip(str(item["id"]))
	assert_eq(p.equipped["hands"], item)
	panel._on_remove(0)
	assert_false(panel._add_rule.disabled, "a slot is free")
	assert_eq(p.rules.size(), 3)
