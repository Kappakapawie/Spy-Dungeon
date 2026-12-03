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


## Not a pass/fail check: prints how the fight goes at several enemy strengths
## so the default can be tuned (wins, fights where someone went down, length).
func test_balance_probe() -> void:
	var lines: Array[String] = []
	for difficulty in [2.5, FirstPlayable.DIFFICULTY, 3.0]:
		var wins := 0
		var fights_with_downs := 0
		var seconds := 0.0
		for s in range(1, 21):
			var enc := Encounter.new(FirstPlayable.setup(difficulty), s)
			if enc.run(300.0) == Encounter.Outcome.VICTORY:
				wins += 1
			if enc.events_of_type("downed").size() > 0:
				fights_with_downs += 1
			seconds += enc.time()
		lines.append("PROBE difficulty %.1f: %d/20 wins, %d/20 with someone down, %.1fs average" % [
			difficulty, wins, fights_with_downs, seconds / 20.0])
	gut.p("\n".join(lines))
	pass_test("probe only")


## Not a pass/fail check: whole runs at several trash strengths, to tune
## missions. Prints how far runs get and how long they take.
func test_run_balance_probe() -> void:
	var original := Missions.trash_difficulty
	var lines: Array[String] = []
	for difficulty in [1.2, 1.35, 1.5]:
		Missions.trash_difficulty = difficulty
		var missions := 0
		var operations := 0
		var minutes := 0.0
		var first_mission_cleared := 0
		var dead := 0
		var runs := 6
		for s in range(1, runs + 1):
			var r := BalanceHarness.simulate_run("infiltrator", "dps", s, 40)
			missions += int(r["missions_won"])
			operations += int(r["operation"]) - 1
			minutes += float(r["real_minutes"])
			if int(r["missions_won"]) > 0:
				first_mission_cleared += 1
			if bool(r["dead"]):
				dead += 1
		lines.append("RUNPROBE trash %.2f: first mission cleared %d/%d, died within 40 fights %d/%d, %.1f missions, %.1f operations, %.1f real minutes on average" % [
			difficulty, first_mission_cleared, runs, dead, runs, float(missions) / runs, float(operations) / runs, minutes / runs])
	Missions.trash_difficulty = original
	gut.p("\n".join(lines))
	pass_test("probe only")
