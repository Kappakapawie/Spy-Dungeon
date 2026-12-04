extends GutTest
## Smoke tests for the fight view and the fight log.


func test_the_fight_view_plays_the_fight_and_fills_the_log() -> void:
	var view = add_child_autofree(load("res://scenes/fight/fight_view.tscn").instantiate())
	view.speed = 4.0
	for i in 60:
		view._process(0.25)
	assert_true(view.encounter.tick > 300 or view.encounter.outcome != Encounter.Outcome.ONGOING,
		"over 30 s of game time at 4x in 15 real seconds (held frames pause it), or the fight is over")
	assert_gt(view._log.get_parsed_text().length(), 100, "log has lines")


func test_log_lines_are_plain_language() -> void:
	var enc := Encounter.new(FirstPlayable.setup(), 1)
	enc.step()
	var hit := {}
	for e in enc.events_of_type("damage"):
		hit = e
		break
	assert_false(hit.is_empty(), "someone hits on the first tick")
	var line := FightLog.line(hit, enc)
	assert_string_starts_with(line, "[0:00.0] ")
	assert_string_contains(line, " hits ")


func test_timestamps_read_minutes_and_seconds() -> void:
	assert_eq(FightLog.timestamp(0), "0:00.0")
	assert_eq(FightLog.timestamp(615), "1:01.5")
