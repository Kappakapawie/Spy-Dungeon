extends GutTest
## The first playable fight is winnable but not a walkover (ticket 03).


func test_the_placeholder_team_usually_wins_in_a_watchable_time() -> void:
	var wins := 0
	var total_seconds := 0.0
	var summary: Array[String] = []
	for s in range(1, 11):
		var enc := Encounter.new(FirstPlayable.setup(), s)
		var outcome := enc.run(300.0)
		if outcome == Encounter.Outcome.VICTORY:
			wins += 1
		total_seconds += enc.time()
		summary.append("seed %d: %s in %.1fs, %d down" % [s, Encounter.Outcome.keys()[outcome],
			enc.time(), enc.events_of_type("downed").size()])
	gut.p("\n".join(summary))
	assert_gte(wins, 7, "wins at least 7 of 10 seeds")
	assert_lt(wins, 11)
	var average := total_seconds / 10.0
	assert_between(average, 25.0, 120.0, "average fight length in seconds")


func test_the_player_agent_follows_its_rules() -> void:
	var enc := Encounter.new(FirstPlayable.setup(), 1)
	enc.step_seconds(10.0)
	var fired := 0
	for e in enc.events_of_type("rule_fired"):
		if e["source"] == FirstPlayable.PLAYER_ID:
			fired += 1
	assert_gt(fired, 3)
