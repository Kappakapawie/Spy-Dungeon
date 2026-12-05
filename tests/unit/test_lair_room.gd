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


# --- Ticket 04: the puppets act out the fight ---------------------------------

func _fight_room() -> Array:
	var room := _room()
	var enc := Encounter.new(FirstPlayable.setup(), 1)
	var positions := {}
	for u in enc.units:
		positions[u.id] = u.position
	room.sync(enc, positions, {}, FirstPlayable.PLAYER_ID)
	return [room, enc]


func _pair(enc: Encounter) -> Array:
	var agent: SimUnit = enc.units[0]
	var enemy: SimUnit = null
	for u in enc.units:
		if u.team == SimUnit.Team.ENEMIES:
			enemy = u
	return [agent, enemy]


func test_every_unit_is_a_puppet() -> void:
	var r := _fight_room()
	for u in (r[1] as Encounter).units:
		assert_not_null((r[0] as LairRoom).rig(u.id), u.id + " is a puppet")


func test_up_close_they_punch_and_from_range_they_shoot() -> void:
	var r := _fight_room()
	var room: LairRoom = r[0]
	var p := _pair(r[1])
	var a: SimUnit = p[0]
	var b: SimUnit = p[1]
	a.position = b.position + Vector2(-2.0, 0.0)
	room.animate({"type": "damage", "source": a.id, "target": b.id, "ability": "attack", "amount": 10.0}, [], r[1])
	assert_eq(room.rig(a.id).action, "punch")
	assert_eq(room.rig(a.id).facing, 1, "facing the enemy")
	assert_eq(room.rig(b.id).action, "hurt", "the enemy flinches")
	room.advance(2.0)
	a.position = b.position + Vector2(20.0, 0.0)
	room.animate({"type": "ability_used", "source": a.id, "target": b.id, "ability": "no_such_ability"}, [], r[1])
	assert_eq(room.rig(a.id).action, "shoot")
	assert_eq(room.rig(a.id).facing, -1)


func test_a_big_hit_knocks_the_target_back_but_not_in_the_fight() -> void:
	var r := _fight_room()
	var room: LairRoom = r[0]
	var p := _pair(r[1])
	var a: SimUnit = p[0]
	var b: SimUnit = p[1]
	var where := b.position
	var big := {"kind": "big_hit", "target": b.id, "source": a.id}
	room.animate({"type": "damage", "source": a.id, "target": b.id, "ability": "x", "amount": 900.0}, [big], r[1])
	assert_eq(room.rig(b.id).action, "knockback")
	var away := Vector2(room.knock_offset(b.id).x, room.knock_offset(b.id).z)
	assert_gt(away.dot(b.position - a.position), 0.0, "thrown away from the hitter")
	assert_eq(b.position, where, "the fight's position doesn't move")
	room.advance(5.0)
	assert_eq(room.knock_offset(b.id), Vector3.ZERO, "and shuffles back")


func test_a_knockout_stays_down_and_a_revive_gets_up() -> void:
	var r := _fight_room()
	var room: LairRoom = r[0]
	var a: SimUnit = _pair(r[1])[0]
	room.animate({"type": "downed", "source": "", "target": a.id}, [], r[1])
	assert_eq(room.rig(a.id).action, "knockout")
	room.advance(3.0)
	assert_eq(room.rig(a.id).state, "down")
	room.animate({"type": "damage", "source": "", "target": a.id, "ability": "x", "amount": 5.0}, [], r[1])
	assert_eq(room.rig(a.id).state, "down", "no flinching on the floor")
	room.animate({"type": "revived", "source": "", "target": a.id}, [], r[1])
	room.advance(3.0)
	assert_eq(room.rig(a.id).state, "idle", "back up")


func test_a_boss_dies_hammily() -> void:
	var room := _room()
	var enc := Encounter.new(Bosses.fight("dancer", 5), 1)
	var positions := {}
	for u in enc.units:
		positions[u.id] = u.position
	room.sync(enc, positions, {}, "")
	room.animate({"type": "defeated", "source": "", "target": "dancer"}, [], enc)
	assert_eq(room.rig("dancer").action, "boss_death")


func test_the_creators_drawings_go_in_a_folder_named_after_the_character() -> void:
	var u := SimUnit.new()
	u.display_name = "Casino Heavy"
	assert_eq(LairRoom.art_folder(u), "casino_heavy")
	u.display_name = "The Dancer"
	assert_eq(LairRoom.art_folder(u), "dancer")


func test_burning_ground_is_an_inked_disc_on_the_floor() -> void:
	var r := _fight_room()
	var room: LairRoom = r[0]
	var enc: Encounter = r[1]
	enc.zones.append({"id": "fire", "position": Vector2(3, 4), "radius": 4.0, "dps": 10.0, "ticks_left": 50, "harms": []})
	room.sync(enc, {}, {}, "")
	var zone := room.zone(0)
	assert_true(zone.visible)
	assert_almost_eq(zone.position, LairRoom.floor_point(Vector2(3, 4), 0.03), Vector3.ONE * 0.001)
	assert_almost_eq((zone.get_node("Rim").mesh as CylinderMesh).top_radius, 4.25, 0.001, "an ink rim around it")
