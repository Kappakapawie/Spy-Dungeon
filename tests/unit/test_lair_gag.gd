extends GutTest
## Spec 004, ticket 06 (decision 0060): the lair's running joke. The Lucky
## Lady hits the jackpot when a Casino Heavy is knocked out into her, once a
## fight, and the fight plays out exactly as it would without her.

const CasinoFight := preload("res://tests/unit/test_barks.gd")


func _kill(enc: Encounter, u: SimUnit) -> Array:
	return [{"kind": "kill", "tick": enc.tick, "source": "", "actor": "", "target": u.id}]


func _named(enc: Encounter, name: String) -> SimUnit:
	for u in enc.units:
		if u.display_name == name:
			return u
	return null


func test_the_casino_gag_is_the_lucky_lady_where_she_stands() -> void:
	var gag := LairGag.for_lair("casino")
	assert_eq(gag.prop, "lucky_lady")
	assert_eq(gag.at, LairDressing.piece("casino", "lucky_lady")["at"])
	assert_eq(gag.target, "Casino Heavy")
	assert_null(LairGag.for_lair("nowhere"))


func test_only_a_heavy_falling_near_her_sets_it_off_and_only_once() -> void:
	var enc := CasinoFight.casino_fight()
	var gag := LairGag.for_lair("casino")
	var heavy := _named(enc, "Casino Heavy")
	var sharp := _named(enc, "Card Sharp")
	heavy.position = gag.at + Vector2(gag.near + 1.0, 0)
	assert_eq(gag.feed(_kill(enc, heavy), enc), "", "too far away")
	sharp.position = gag.at + Vector2(1.0, 0)
	assert_eq(gag.feed(_kill(enc, sharp), enc), "", "a Card Sharp isn't heavy enough")
	heavy.position = gag.at + Vector2(gag.near - 0.5, 0)
	assert_eq(gag.feed(_kill(enc, heavy), enc), heavy.id, "JACKPOT")
	assert_eq(gag.feed(_kill(enc, heavy), enc), "", "once a fight")


## The acceptance test: the gag fires on its trigger, room and all, and the
## encounter's outcome and events are identical to a run without it.
func test_the_gag_never_changes_the_fight() -> void:
	var seed_ := 2
	var plain := CasinoFight.casino_fight(seed_)
	plain.run(300.0)
	var fall := Vector2.INF
	for e in plain.events_of_type("defeated"):
		var u := plain.unit(str(e["target"]))
		if u.display_name == "Casino Heavy":
			fall = u.position
			break
	assert_ne(fall, Vector2.INF, "a Heavy falls in this fight")
	var room: LairRoom = add_child_autofree(LairRoom.new())
	room.size = Vector2(640, 360)
	room.build(MapArt.for_map("casino"))
	var enc := CasinoFight.casino_fight(seed_)
	var reading := FightReading.new({}, enc)
	var gag := LairGag.new("lucky_lady", fall + Vector2(1.0, 0.0), StoryBible.lair("casino")["props"][0]["reactive"])
	var fired := ""
	var cursor := 0
	while enc.outcome == Encounter.Outcome.ONGOING and enc.time() < 300.0:
		enc.step()
		while cursor < enc.events.size():
			var e := enc.events[cursor]
			cursor += 1
			var made := reading.feed(e)
			room.animate(e, made, enc)
			var fallen := gag.feed(made, enc)
			if fallen != "":
				fired = fallen
				room.play_gag(gag, fallen, enc)
		room.sync(enc, {}, {}, "")
		room.advance(Encounter.TICK)
	assert_ne(fired, "", "the gag went off")
	assert_gt(room.gag_time(), LairRoom.SIGN_DROP, "and played through")
	assert_eq(enc.outcome, plain.outcome, "the same outcome")
	assert_eq(enc.events, plain.events, "the same events, every one")
