extends GutTest
## Spec 004, ticket 06: voice lines. The story bible's lines, said by the
## characters who own them: a start line as the agents burst in, a gloat when
## an enemy knocks an agent down, last words for the last henchman and the
## boss. Never two in the same breath.


## A casino trash fight: the placeholder team against a casino pack.
static func casino_fight(seed_ := 1) -> Encounter:
	var setup := FirstPlayable.setup()
	var units: Array = (setup["units"] as Array).filter(func(u): return str(u.get("team", "")) == "agents")
	units.append_array(Missions.trash(0, 0, FirstPlayable.TEAM_LEVEL, 0))
	setup["units"] = units
	setup.erase("targets")
	setup.erase("threat")
	return Encounter.new(setup, seed_)


func _first(enc: Encounter, team: SimUnit.Team) -> SimUnit:
	for u in enc.units:
		if u.team == team:
			return u
	return null


func _named(enc: Encounter, name: String) -> SimUnit:
	for u in enc.units:
		if u.display_name == name:
			return u
	return null


func _downed(enc: Encounter, by: SimUnit) -> Array:
	var agent := _first(enc, SimUnit.Team.AGENTS)
	return [{"kind": "downed", "tick": enc.tick, "source": by.id, "actor": by.id, "target": agent.id}]


func _killed(enc: Encounter, u: SimUnit) -> Array:
	var agent := _first(enc, SimUnit.Team.AGENTS)
	return [{"kind": "kill", "tick": enc.tick, "source": agent.id, "actor": agent.id, "target": u.id, "boss": u.is_boss}]


func test_a_casino_henchman_shouts_a_start_line_from_the_bible() -> void:
	var enc := casino_fight()
	var line := Barks.new().opening(enc)
	assert_false(line.is_empty())
	var who := enc.unit(str(line["unit"]))
	var lines: Array = StoryBible.voice(who.display_name)["lines"]["start"]
	assert_has(lines, str(line["text"]), "a start line of " + who.display_name)


func test_the_dancer_opens_her_own_show() -> void:
	var enc := Encounter.new(Bosses.fight("dancer"), 1)
	var line := Barks.new().opening(enc)
	assert_eq(enc.unit(str(line["unit"])).display_name, "The Dancer")


func test_unvoiced_characters_say_nothing() -> void:
	var enc := Encounter.new(FirstPlayable.setup(), 1)
	assert_eq(Barks.new().opening(enc), {}, "the Syndicate's placeholder pack has no voices")


func test_an_enemy_who_downs_an_agent_gloats() -> void:
	var enc := casino_fight()
	var heavy := _named(enc, "Casino Heavy")
	var line := Barks.new().feed(_downed(enc, heavy), enc)
	assert_eq(str(line["unit"]), heavy.id)
	assert_has(StoryBible.voice("Casino Heavy")["lines"]["kill"], str(line["text"]))


func test_never_two_lines_in_the_same_breath() -> void:
	var enc := casino_fight()
	var barks := Barks.new()
	var heavy := _named(enc, "Casino Heavy")
	assert_false(barks.feed(_downed(enc, heavy), enc).is_empty())
	enc.tick += int((Barks.BREATH - 1.0) * Encounter.TICKS_PER_SECOND)
	assert_eq(barks.feed(_downed(enc, heavy), enc), {}, "too soon after the last line")
	enc.tick += int(2.0 * Encounter.TICKS_PER_SECOND)
	assert_false(barks.feed(_downed(enc, heavy), enc).is_empty(), "a breath later")


func test_the_last_henchman_and_the_boss_get_last_words() -> void:
	var enc := casino_fight()
	var barks := Barks.new()
	var enemies := enc.units.filter(func(u): return u.team == SimUnit.Team.ENEMIES)
	assert_eq(barks.feed(_killed(enc, enemies[0]), enc), {}, "not while the others still stand")
	for u in enemies:
		u.downed = true
	enc.tick += 100
	var last: SimUnit = enemies[enemies.size() - 1]
	var line := barks.feed(_killed(enc, last), enc)
	assert_has(StoryBible.voice(last.display_name)["lines"]["death"], str(line["text"]))
	var boss_fight := Encounter.new(Bosses.fight("dancer"), 1)
	var boss_barks := Barks.new()
	var dancer := _named(boss_fight, "The Dancer")
	boss_barks.opening(boss_fight)
	var death := boss_barks.feed(_killed(boss_fight, dancer), boss_fight)
	assert_has(StoryBible.voice("The Dancer")["lines"]["death"], str(death["text"]), "a boss's lines always play")


func test_a_real_casino_fight_keeps_its_breath() -> void:
	var enc := casino_fight(3)
	var reading := FightReading.new({}, enc)
	var barks := Barks.new(3)
	var said: Array = [barks.opening(enc)]
	var cursor := 0
	while enc.outcome == Encounter.Outcome.ONGOING and enc.tick < 3000:
		enc.step()
		while cursor < enc.events.size():
			var line := barks.feed(reading.feed(enc.events[cursor]), enc)
			cursor += 1
			if not line.is_empty():
				line["time"] = enc.time()
				line["boss"] = enc.unit(str(line["unit"])).is_boss
				said.append(line)
	assert_gt(said.size(), 1, "someone talks during the fight")
	for i in range(2, said.size()):
		if not bool(said[i]["boss"]):
			assert_gte(float(said[i]["time"]) - float(said[i - 1]["time"]), Barks.BREATH, "a breath between lines")
