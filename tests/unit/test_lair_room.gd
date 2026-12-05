extends GutTest
## Spec 004, ticket 03: the 2.5D lair room. Sim positions stand on the floor,
## nearer characters are drawn in front, the angled camera zooms within its
## limits and the fight still reads (decision 0058).


func _room(map := "casino") -> LairRoom:
	var room: LairRoom = add_child_autofree(LairRoom.new())
	room.size = Vector2(1440, 810)
	room.build(MapArt.for_map(map))
	room.frame([Vector2(-20, -5), Vector2(10, 5)], null, 0.0, true)
	return room


func test_sim_positions_stand_on_the_floor() -> void:
	var p := LairRoom.floor_point(Vector2(3.0, -7.0))
	assert_eq(p, Vector3(3.0, 0.0, -7.0), "x stays x, the sim's y runs into the room, feet on the floor")


func test_the_camera_looks_down_at_an_angle() -> void:
	var room := _room()
	var pitch := rad_to_deg(-room.camera.rotation.x)
	assert_between(pitch, 40.0, 65.0, "angled like Evil Genius, not top-down and not side-on")


func test_nearer_characters_are_drawn_in_front_and_lower_on_screen() -> void:
	var room := _room()
	var far := Vector2(0.0, -6.0)
	var near := Vector2(0.0, 6.0)
	assert_lt(room.depth_of(near), room.depth_of(far), "nearer the camera")
	assert_gt(room.screen_point(near).y, room.screen_point(far).y, "and lower on screen")
	assert_lt(room.screen_point(far, 2.0).y, room.screen_point(far).y, "a head is above its feet")


func test_the_zoom_stays_within_its_limits() -> void:
	var room := _room()
	room.frame([Vector2(0, 0), Vector2(0.5, 0.5)], null, 0.0, true)
	assert_almost_eq(room.distance, LairRoom.MIN_DISTANCE, 0.01, "a tight cluster stops at the closest zoom")
	room.frame([Vector2(-200, -200), Vector2(200, 200)], null, 0.0, true)
	assert_almost_eq(room.distance, LairRoom.MAX_DISTANCE, 0.01, "a sprawl stops at the whole-lair view")
	room.user_zoom = 99.0
	room.frame([Vector2(0, 0)], null, 0.0, true)
	assert_lte(room.distance, LairRoom.MAX_DISTANCE, "the player's zoom is clamped too")


func test_the_framed_fight_is_on_screen() -> void:
	var room := _room()
	var points: Array = [Vector2(-25, -10), Vector2(12, 8), Vector2(-5, 0)]
	room.frame(points, null, 0.0, true)
	for p in points:
		assert_true(Rect2(Vector2.ZERO, room.size).has_point(room.screen_point(p)), "%s is on screen" % p)
		assert_true(Rect2(Vector2.ZERO, room.size).has_point(room.screen_point(p, 2.5)), "and so is its head")


func test_a_beat_pushes_in_on_its_target() -> void:
	var room := _room()
	var points: Array = [Vector2(-25, -10), Vector2(12, 8)]
	room.frame(points, null, 0.0, true)
	var wide := room.distance
	room.frame(points, Vector2(12, 8), 0.0, true)
	assert_lt(room.distance, wide, "closer")
	var centre := room.screen_point(Vector2(12, 8))
	assert_lt(centre.distance_to(room.size / 2.0), room.size.x * 0.3, "the target near the middle")


func test_a_real_fight_gets_a_billboard_for_every_unit_and_a_ring_by_team() -> void:
	var room := _room()
	var enc := Encounter.new(FirstPlayable.setup(), 1)
	var positions := {}
	for u in enc.units:
		positions[u.id] = u.position
	room.sync(enc, positions, {}, FirstPlayable.PLAYER_ID)
	for u in enc.units:
		var b := room.billboard(u.id)
		assert_not_null(b, u.id + " stands in the room")
		assert_eq(b.billboard, BaseMaterial3D.BILLBOARD_ENABLED, "facing the camera")
		assert_almost_eq(b.global_position.y, 0.0, 0.001, "feet on the floor")
	var agent := room.team_ring(enc.units[0].id)
	var enemy_id := ""
	for u in enc.units:
		if u.team == SimUnit.Team.ENEMIES:
			enemy_id = u.id
	assert_ne(agent, room.team_ring(enemy_id), "agents and enemies are told apart at a glance")


func test_bosses_stand_taller_than_their_henchmen() -> void:
	var room := _room()
	var enc := Encounter.new(Bosses.fight("dancer", 5), 1)
	var boss: SimUnit = null
	var henchman: SimUnit = null
	for u in enc.units:
		if u.is_boss:
			boss = u
		elif u.team == SimUnit.Team.ENEMIES:
			henchman = u
	assert_not_null(boss)
	assert_gt(room.height_of(boss), room.height_of(enc.units[0]) * 1.3, "the boss towers")
	if henchman != null:
		assert_gt(room.height_of(boss), room.height_of(henchman))


func test_every_lair_builds_a_room_and_unknown_maps_get_a_plain_one() -> void:
	for id in ["casino", "embassy", "mountain", "test_fight", "no_such_map"]:
		var room := _room(id)
		assert_not_null(room.camera, id)
		assert_gt(room.world.get_child_count(), 3, id + ": floor, walls, light and props")
