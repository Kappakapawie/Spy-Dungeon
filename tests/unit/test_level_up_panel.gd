extends GutTest
## Smoke test for the level-up panel.


func test_the_panel_offers_choices_and_unlocks_continue() -> void:
	var p := AgentProgress.new("infiltrator")
	p.gain_xp(AgentProgress.xp_for_next(1))
	var panel: LevelUpPanel = add_child_autofree(LevelUpPanel.new(p))
	assert_true(panel._continue.disabled, "choices pending")
	p.take_talent("malice")
	p.choose_skill(str(p.current_offer()[0]))
	panel.refresh()
	assert_false(panel._continue.disabled, "all choices made")
