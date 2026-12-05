extends GutTest
## Spec 004, ticket 06: the casino dressed. Every prop in the story bible
## stands in the room, the Dancer's plan is in plain sight, nothing tall
## stands in the fight, the creator's drawings replace the shapes when they
## arrive, and every casino fight and the Dancer's play in the dressed room.

const CasinoFight := preload("res://tests/unit/test_barks.gd")


func _room() -> LairRoom:
	var room: LairRoom = add_child_autofree(LairRoom.new())
	room.size = Vector2(640, 360)
	room.build(MapArt.for_map("casino"))
	return room


func test_every_casino_prop_in_the_bible_stands_in_the_room() -> void:
	for p in StoryBible.lair("casino")["props"]:
		var piece := LairDressing.piece("casino", str(p["id"]))
		assert_false(piece.is_empty(), str(p["id"]) + " is placed")
		if not piece.is_empty():
			assert_true(LairRoom.ROOM.has_point(piece["at"]), str(p["id"]) + " stands inside the room")


func test_the_plan_is_in_plain_sight() -> void:
	var room := _room()
	assert_not_null(room.prop("sequin").get_node_or_null("Ball"), "the Sequin wears its disco ball")
	assert_not_null(room.prop("pneumatic_tube"), "the UP tube")
	assert_not_null(room.prop("chalkboard"), "the fund's chalkboard")
	assert_not_null(room.prop("lucky_lady").get_node_or_null("Sign"), "STILL OUT OF ORDER")


func test_nothing_tall_stands_in_the_fight() -> void:
	for p in LairDressing.pieces("casino"):
		var size: Vector3 = p["size"]
		var foot := Rect2(p["at"] - Vector2(size.x, size.z) / 2.0, Vector2(size.x, size.z))
		if size.y > LairDressing.LOW:
			assert_false(foot.intersects(LairDressing.FIGHT_BAND), str(p["id"]) + " stays out of the fight")


func test_a_drawing_of_a_prop_replaces_its_shapes() -> void:
	var root := "user://props_test"
	DirAccess.make_dir_recursive_absolute(root + "/lucky_lady")
	var img := Image.create(64, 128, false, Image.FORMAT_RGBA8)
	img.fill(Color.BLACK)
	img.save_png(root + "/lucky_lady/body.png")
	var parent: Node3D = add_child_autofree(Node3D.new())
	var built := LairDressing.build(parent, "casino", MapArt.for_map("casino"), root)
	var lady: Node3D = built["lucky_lady"]
	assert_eq(lady.get_child_count(), 1, "only the drawing")
	assert_true(lady.get_child(0) is Sprite3D)
	assert_gt((built["roulette_wheel"] as Node3D).get_child_count(), 1, "undrawn props keep their shapes")


func test_casino_fights_and_the_dancer_play_in_the_dressed_room() -> void:
	assert_eq(str(Missions.lair(0)["id"]), "casino", "the run's first lair, whose fights take its map id")
	var view: FightView = load("res://scenes/fight/fight_view.tscn").instantiate()
	view.boss_id = "dancer"
	add_child_autofree(view)
	assert_eq(view.map_art.map_id, "casino")
	assert_not_null(view._room.prop("lucky_lady"), "the Dancer fights in the dressed casino")
	var trash: FightView = load("res://scenes/fight/fight_view.tscn").instantiate()
	trash.map_id = "casino"
	add_child_autofree(trash)
	assert_not_null(trash._room.prop("dancers_stage"), "and so does a casino pack")


func test_the_jackpot_flings_the_heavy_and_sprays_coins() -> void:
	var room := _room()
	var enc := CasinoFight.casino_fight()
	room.sync(enc, {}, {}, "")
	var gag := LairGag.for_lair("casino")
	var heavy: SimUnit = enc.units.filter(func(u): return u.display_name == "Casino Heavy")[0]
	heavy.position = gag.at + Vector2(-4.0, -3.0)
	room.play_gag(gag, heavy.id, enc)
	assert_lt(room.gag_time(), 0.0, "the Heavy is in the air first")
	for i in 10:
		room.advance(0.05)
	var landed := heavy.position + Vector2(room.knock_offset(heavy.id).x, room.knock_offset(heavy.id).z)
	assert_lt(landed.distance_to(gag.at), 1.5, "he lands in her")
	assert_gte(room.gag_time(), 0.0, "JACKPOT")
	var sign_: Node3D = room.prop("lucky_lady").get_node("Sign")
	var sign_height := sign_.position.y
	for i in 60:
		room.advance(0.05)
	assert_lt(sign_.position.y, sign_height, "the STILL OUT OF ORDER sign drops off")
