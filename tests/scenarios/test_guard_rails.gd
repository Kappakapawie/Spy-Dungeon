extends GutTest
## Guard rails for pace and run length (spec 002, ticket 07): whole uncapped
## runs with autopilot route, reward and shop choices, for one build per
## role. They protect the pace and the "every run ends" promise (goal G2),
## not the tuning, which stays postponed (decision 0036).

const SEEDS := [1, 2, 3, 4, 5, 6]
## Spec 002's guard rails.
const MAX_TRASH_SECONDS := 20.0
const MAX_RUN_MINUTES := 45.0

static var _report: Dictionary = {}


func _runs() -> Dictionary:
	if _report.is_empty():
		_report = BalanceHarness.run_report(SEEDS)
		for line in _report["lines"]:
			gut.p("RUN " + str(line))
		gut.p("GUARD %d runs: %.1f min on average (longest %.1f), operation %.1f reached on average, %d won (%.0f%%), deaths by operation %s, a loss before operation 3 in %d, trash %.1f s" % [
			_report["runs"], _report["average_minutes"], _report["longest_minutes"], _report["average_operation"],
			_report["wins"], 100.0 * float(_report["win_rate"]), _report["deaths_by_operation"],
			_report["early_losses"], _report["trash_watch_seconds"]])
		gut.p("LOOT %.1f pieces rolled a run, the player won %.0f%%" % [_report["gear_per_run"], 100.0 * float(_report["player_gear_share"])])
		gut.p("PIECES %.2f combos a fight; %.2f cinematic beats a fight, %.1f%% of watching time" % [_report["combos_per_fight"],
			_report["beats_per_fight"], 100.0 * float(_report["cinematic_share"])])
		for line in BalanceHarness.report_lines(_report["pieces"]):
			gut.p("PIECE " + str(line))
	return _report


func test_the_report_covers_run_length_operation_and_win_rate() -> void:
	var r := _runs()
	assert_eq(int(r["runs"]), SEEDS.size() * BalanceHarness.BUILDS.size())
	for key in ["average_minutes", "longest_minutes", "average_operation", "win_rate", "deaths_by_operation", "player_gear_share"]:
		assert_true(r.has(key), key)
	assert_between(float(r["average_operation"]), 1.0, float(RunState.OPERATIONS))


func test_every_run_ends() -> void:
	assert_eq(int(_runs()["unfinished"]), 0, "every run ends in a death or a win")


func test_the_average_trash_fight_stays_under_20_seconds() -> void:
	assert_lt(float(_runs()["trash_watch_seconds"]), MAX_TRASH_SECONDS)


func test_no_run_takes_over_45_minutes() -> void:
	assert_lt(float(_runs()["longest_minutes"]), MAX_RUN_MINUTES)


## Spec 002: "at least one death before operation 3 in most seeds" (the
## player or a teammate lost for good).
func test_most_runs_lose_an_agent_before_operation_3() -> void:
	var r := _runs()
	assert_gt(int(r["early_losses"]) * 2, int(r["runs"]), "%d of %d" % [r["early_losses"], r["runs"]])


## Spec 003, ticket 10: the same runs report which pieces carry them.
func test_the_report_lists_pieces_for_every_build() -> void:
	var classes: Dictionary = _runs()["pieces"]["classes"]
	for build in BalanceHarness.BUILDS:
		assert_true(classes.has(build[0]), str(build[0]))
