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


## Spec 003, ticket 09: a beat slows the fight, shows the agents and no text.
func _view_with_beat(agents: Array) -> Node:
	var view = add_child_autofree(load("res://scenes/fight/fight_view.tscn").instantiate())
	view.speed = 1.0
	var enemy := ""
	for u in view.encounter.units:
		if u.team == SimUnit.Team.ENEMIES:
			enemy = u.id
	view._start_beat({"kind": "combo_kill", "special": true, "tick": 0, "agents": agents, "target": enemy,
		"seconds": CinematicDirector.SPECIAL_SECONDS, "priority": 4})
	return view


func test_a_beat_plays_the_fight_in_slow_motion() -> void:
	var agents: Array = []
	var view = _view_with_beat([])
	for u in view.encounter.units:
		if u.team == SimUnit.Team.AGENTS and agents.size() < 2:
			agents.append(u.id)
	view._beat["agents"] = agents
	var before: int = view.encounter.tick
	view._process(1.0)
	assert_false(view.cinematic_beat().is_empty(), "still playing after 1 s")
	assert_eq(view.cinematic_beat()["agents"].size(), 2, "the combo shows both agents")
	assert_lte(view.encounter.tick - before, roundi(CinematicDirector.SLOW * Encounter.TICKS_PER_SECOND) + 1, "slow motion")
	view._process(1.0)
	assert_true(view.cinematic_beat().is_empty(), "over in under 2 s")


func test_a_beat_shows_no_text_popup() -> void:
	var view = _view_with_beat([])
	var victim := ""
	for u in view.encounter.units:
		if u.team == SimUnit.Team.AGENTS:
			victim = u.id
	view.encounter.events.append({"type": "downed", "target": victim, "source": "", "tick": view.encounter.tick})
	view._consume_events()
	assert_false(view.has_caption("DOWN!"), "the beat replaces the caption")
	assert_eq(view.held_seconds(), 0.0, "and the held frame")


## Spec 004, ticket 03: the fight plays in the 2.5D room and still produces
## the same beats and best moments as reading its events whole.
func test_a_real_fight_in_the_room_plays_the_same_beats() -> void:
	var view: FightView = load("res://scenes/fight/fight_view.tscn").instantiate()
	view.boss_id = "dancer"
	add_child_autofree(view)
	view.speed = 4.0
	for i in 2000:
		if view.encounter.outcome != Encounter.Outcome.ONGOING:
			break
		view._process(0.25)
	assert_ne(view.encounter.outcome, Encounter.Outcome.ONGOING, "the fight ends")
	for u in view.encounter.units:
		assert_not_null(view._room.billboard(u.id), u.id + " stood in the room")
	var whole: Array = BalanceHarness.watch_fight(view.encounter)["reading"].moments
	assert_eq(view._director.reading.moments.size(), whole.size(), "the same moments")
	var expected := CinematicDirector.from_encounter(view.encounter)
	for e in view.encounter.events:
		expected.feed(e)
	assert_eq(view._director.beats.map(func(b): return [b["kind"], b["tick"]]),
		expected.beats.map(func(b): return [b["kind"], b["tick"]]), "the same beats")
	assert_false(FightReport.best_moments(view.encounter).is_empty(), "and best moments")


## Spec 004, ticket 06: a dressed lair opens on the henchmen at their jobs;
## the fight clock waits, then they jump and someone shouts a line.
func test_the_agents_burst_in_on_the_henchmen_at_work() -> void:
	var view: FightView = load("res://scenes/fight/fight_view.tscn").instantiate()
	view.boss_id = "dancer"
	add_child_autofree(view)
	view.speed = 1.0
	assert_eq(view.burst_in_seconds(), CinematicDirector.BURST_IN_SECONDS)
	var dancer: SimUnit = view.encounter.units.filter(func(u): return u.is_boss)[0]
	view._process(0.5)
	assert_eq(view.encounter.tick, 0, "the fight waits")
	assert_eq(view._room.rig(dancer.id).current_anim(), "rehearse", "the Dancer rehearses")
	while view.burst_in_seconds() > CinematicDirector.STARTLE_SECONDS - 0.1:
		view._process(0.05)
	assert_eq(view._room.rig(dancer.id).current_anim(), "startle", "then jumps")
	assert_eq(str(view.bark()["unit"]), dancer.id, "and opens her show")
	for i in 20:
		view._process(0.05)
	assert_gt(view.encounter.tick, 0, "and the fight starts")


func test_the_placeholder_fight_has_no_burst_in() -> void:
	var view = add_child_autofree(load("res://scenes/fight/fight_view.tscn").instantiate())
	assert_eq(view.burst_in_seconds(), 0.0, "nobody there has a job yet")
