extends GutTest
## The art pass (ticket 11): map palettes, key moments, and art kept apart
## from the game rules.


func _event(type: String, data: Dictionary) -> Dictionary:
	data["type"] = type
	data["tick"] = 0
	return data


func _fight() -> Encounter:
	return Encounter.new(FirstPlayable.setup(FirstPlayable.DIFFICULTY), 1)


# --- Palettes -------------------------------------------------------------------

func test_every_lair_has_its_own_map_art() -> void:
	var accents: Array = []
	for l in Missions.lairs():
		var art := MapArt.for_map(str(l["id"]))
		assert_eq(art.map_id, str(l["id"]), "a map art file for " + str(l["id"]))
		accents.append(art.accent)
	assert_eq(MapArt.for_map("test_fight").map_id, "test_fight", "the test fight has one too")
	assert_eq(MapArt.for_map("no_such_map").map_id, "default", "unknown maps fall back")


func test_only_agents_danger_and_loot_use_the_accent() -> void:
	for id in ["casino", "embassy", "mountain", "test_fight", "default"]:
		var art := MapArt.for_map(id)
		for kind in MapArt.ACCENT_KINDS:
			assert_eq(art.color_for(kind), art.accent, "%s: %s uses the accent" % [id, kind])
		for kind in ["floor", "pattern", "wall", "prop", "enemy", "boss", "pet_enemy"]:
			assert_ne(art.color_for(kind), art.accent, "%s: %s stays off the accent" % [id, kind])


func test_the_accent_stands_out_from_the_rest_of_the_map() -> void:
	for id in ["casino", "embassy", "mountain", "test_fight", "default"]:
		var art := MapArt.for_map(id)
		assert_gt(art.dominant.get_luminance(), -0.01)
		assert_gt(art.accent.get_luminance() - art.dominant.get_luminance(), 0.3,
			id + ": the accent is much brighter than the dominant colour")
		assert_gt(art.accent.s, art.dominant.s, id + ": and more saturated")
		for kind in ["enemy", "boss", "prop", "wall"]:
			var c := art.color_for(kind)
			var hue_gap := absf(c.h - art.accent.h)
			hue_gap = minf(hue_gap, 1.0 - hue_gap)
			assert_true(hue_gap > 0.06 or absf(c.s - art.accent.s) > 0.3,
				"%s: %s can't be mistaken for the accent" % [id, kind])


# --- Key moments ----------------------------------------------------------------

func test_crits_and_big_hits_are_key_moments() -> void:
	var enc := _fight()
	var tank := enc.units[0]
	var crit := KeyMoments.classify(_event("damage", {"target": tank.id, "amount": 10.0, "crit": true}), enc)
	assert_ne(str(crit.get("text", "")), "", "a crit gets a caption")
	assert_gt(float(crit["hold"]), 0.0, "and a held frame")
	var big := KeyMoments.classify(_event("damage", {"target": tank.id, "amount": tank.max_health * 0.3, "crit": false}), enc)
	assert_ne(str(big.get("text", "")), "", "a big hit gets a caption")
	assert_gt(float(big["hold"]), 0.0)
	var small := KeyMoments.classify(_event("damage", {"target": tank.id, "amount": 5.0, "crit": false}), enc)
	assert_true(small.is_empty(), "an ordinary hit is not a key moment")


func test_saves_and_deaths_are_key_moments() -> void:
	var enc := _fight()
	var tank := enc.units[0]
	var save := KeyMoments.classify(_event("heal", {"target": tank.id, "amount": 500.0, "before": tank.max_health * 0.1}), enc)
	assert_ne(str(save.get("text", "")), "", "a heal that pulls someone back from the brink is a save")
	assert_gt(float(save["hold"]), 0.0)
	var topped := KeyMoments.classify(_event("heal", {"target": tank.id, "amount": 500.0, "before": tank.max_health * 0.8}), enc)
	assert_true(topped.is_empty(), "topping someone up is not a save")
	var enemy := enc.units[enc.units.size() - 1]
	for type in ["revived", "downed", "defeated"]:
		var m := KeyMoments.classify(_event(type, {"target": enemy.id if type == "defeated" else tank.id}), enc)
		assert_ne(str(m.get("text", "")), "", type + " gets a caption")
		assert_gt(float(m["hold"]), 0.0, type + " gets a held frame")


func test_bigger_moments_hold_longer_than_crits() -> void:
	var enc := _fight()
	var tank := enc.units[0]
	var crit := KeyMoments.classify(_event("damage", {"target": tank.id, "amount": 10.0, "crit": true}), enc)
	var down := KeyMoments.classify(_event("downed", {"target": tank.id}), enc)
	assert_gt(float(down["hold"]), float(crit["hold"]))
	assert_gt(int(down["priority"]), int(crit["priority"]))


func test_the_fight_view_holds_the_frame_on_a_key_moment() -> void:
	var view: FightView = add_child_autofree(load("res://scenes/fight/fight_view.tscn").instantiate())
	await wait_process_frames(1)
	var tank := view.encounter.units[0]
	view.encounter.events.append(_event("downed", {"target": tank.id}))
	view._consume_events()
	assert_gt(view.held_seconds(), 0.0, "the frame is held")
	var tick := view.encounter.tick
	view._process(0.05)
	assert_eq(view.encounter.tick, tick, "the fight doesn't move while the frame is held")
	view._process(1.0)
	view._process(0.2)
	assert_gt(view.encounter.tick, tick, "and carries on after it")
	assert_true(view.has_caption("DOWN!"), "with a caption")


# --- Art apart from rules ---------------------------------------------------------

func test_unit_looks_come_from_editable_resources() -> void:
	for class_id in ClassKits.ALL:
		assert_eq(UnitLook.for_key(class_id).key, class_id, "a look file for " + class_id)
	for boss_id in Bosses.IDS:
		assert_eq(UnitLook.for_key(boss_id).key, boss_id, "a look file for " + boss_id)
	for kind in ["bruiser", "gunman", "specialist"]:
		assert_eq(UnitLook.for_key(kind).key, kind)
	assert_eq(UnitLook.for_key("nobody").key, "default")


func test_enemy_ids_map_to_their_look() -> void:
	assert_eq(UnitLook.key_for_enemy("bruiser_2"), "bruiser")
	assert_eq(UnitLook.key_for_enemy("old_boy_1"), "old_boy")
	assert_eq(UnitLook.key_for_enemy("dancer"), "dancer")
	assert_eq(UnitLook.key_for_enemy("decoy"), "decoy")


func test_changing_a_palette_changes_the_view_not_the_fight() -> void:
	var art := MapArt.for_map("casino").duplicate() as MapArt
	art.accent = Color("00ff88")
	var a := _fight()
	a.run(120.0)
	var view: FightView = load("res://scenes/fight/fight_view.tscn").instantiate()
	view.map_art = art
	add_child_autofree(view)
	await wait_process_frames(1)
	assert_eq(view.map_art.color_for("agent"), Color("00ff88"), "the view uses the edited palette")
	var b := _fight()
	b.run(120.0)
	assert_eq(a.events.size(), b.events.size(), "the fight plays out the same")


func test_game_rules_never_load_art() -> void:
	for dir in ["res://src/sim", "res://src/run", "res://data"]:
		for f in DirAccess.get_files_at(dir):
			if not f.ends_with(".gd"):
				continue
			var text := FileAccess.get_file_as_string(dir + "/" + f)
			assert_false(text.contains("res://art"), "%s/%s stays free of art" % [dir, f])
			assert_false(text.contains("MapArt") or text.contains("UnitLook"), "%s/%s stays free of art" % [dir, f])


func test_a_new_big_caption_replaces_the_last_one_on_the_same_unit() -> void:
	var view: FightView = add_child_autofree(load("res://scenes/fight/fight_view.tscn").instantiate())
	await wait_process_frames(1)
	var enemy := view.encounter.units[view.encounter.units.size() - 1]
	view.encounter.events.append(_event("damage", {"target": enemy.id, "amount": enemy.max_health, "crit": true}))
	view.encounter.events.append(_event("defeated", {"target": enemy.id}))
	view._consume_events()
	assert_false(view.has_caption("KA-POW!"), "the hit's burst gives way")
	assert_true(view.has_caption("OUT!"), "to the takedown")
