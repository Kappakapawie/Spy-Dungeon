extends GutTest
## The lair has walls: fights drift (agents take their spots on one side of
## their target and enemies follow), and without walls the crowd walked out
## of the room in about one fight in ten. Every unit stays inside the arena,
## and the room is built around it.


func test_nobody_walks_through_the_wall() -> void:
	var enc := Encounter.new(FirstPlayable.setup(), 1)
	var agent: SimUnit = enc.units[0]
	agent.position = Encounter.ARENA.position - Vector2(30.0, 30.0)
	enc.step()
	assert_true(Encounter.ARENA.has_point(agent.position), "back inside the walls")


func test_whole_runs_stay_inside_the_room() -> void:
	# Seed 4's fourth fight drifted out of the room before there were walls.
	var run := RunState.start("enforcer", "tank", 4)
	var fights := 0
	while fights < 4 and run.phase != RunState.Phase.DEAD and run.phase != RunState.Phase.WON:
		if run.phase == RunState.Phase.BRIEFING:
			run.begin_operation()
			continue
		if run.phase == RunState.Phase.MAP:
			if not Autopilot.travel(run):
				break
			continue
		var enc := Encounter.new(run.next_fight_setup(), run.fight_seed())
		var outside := 0
		while enc.outcome == Encounter.Outcome.ONGOING and enc.time() < 300.0:
			enc.step()
			for u in enc.units:
				if not Encounter.ARENA.has_point(u.position):
					outside += 1
		assert_eq(outside, 0, "fight %d stays inside the walls" % fights)
		run.resolve_fight(enc)
		fights += 1
		Autopilot.choose(run.player, run.team_classes())


func test_the_room_is_built_around_the_arena() -> void:
	assert_true(LairRoom.ROOM.encloses(Encounter.ARENA), "the walls stand outside the arena")
