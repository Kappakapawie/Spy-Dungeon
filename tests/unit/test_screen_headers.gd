extends GutTest
## Spec 005, ticket 01: every choice screen says what it is and why now.


func _shows_header(panel: Node, title: String) -> void:
	var headers := panel.find_children("*", "ScreenHeader", true, false)
	assert_eq(headers.size(), 1, "one header on %s" % panel.name)
	if headers.size() == 1:
		assert_eq((headers[0] as ScreenHeader).title, title)
		assert_ne((headers[0] as ScreenHeader).why, "", "says why it came up")


func test_level_up_names_the_level_and_the_choice() -> void:
	var p := AgentProgress.new("infiltrator", "dps", 1)
	p.gain_xp(100000)
	var panel = add_child_autofree(LevelUpPanel.new(p))
	await wait_process_frames(1)
	var title := "Level %d: pick a talent" % p.level
	if not p.current_offer().is_empty():
		title += " and a skill"
	_shows_header(panel, title)
	assert_string_contains(panel.header()["why"], "level %d" % p.level)


func test_rewards_after_a_mission_and_after_an_elite() -> void:
	var offers := [{"kind": "credits", "amount": 30, "reason": "Spend it at the Fence."}]
	var mission = add_child_autofree(RewardPanel.new(offers, false))
	var elite = add_child_autofree(RewardPanel.new(offers, true))
	await wait_process_frames(1)
	_shows_header(mission, "Mission cleared: pick a reward")
	_shows_header(elite, "Elite down: pick a reward")


func test_the_debrief_says_where_it_comes_from() -> void:
	var p := AgentProgress.new("infiltrator", "dps", 3)
	var expected := {
		DebriefPanel.Context.BOSS: "Boss down: loot",
		DebriefPanel.Context.SAFEHOUSE: "Safehouse: rest and rethink",
		DebriefPanel.Context.RULES: "Your plan: set your rules",
		DebriefPanel.Context.FIGHT: "Fight won: loot",
	}
	for context in expected:
		var panel = add_child_autofree(DebriefPanel.new(p, [], context))
		await wait_process_frames(1)
		_shows_header(panel, expected[context])


func test_the_fence_says_what_you_have_to_spend() -> void:
	var run := RunState.start("infiltrator", "dps", 1)
	run.credits = 120
	var panel = add_child_autofree(FencePanel.new(run))
	await wait_process_frames(1)
	_shows_header(panel, "The Fence: spend your credits")
	assert_string_contains(panel.header()["why"], "120 credits")
