extends GutTest
## Spec 004, ticket 04: the cutout rig. A puppet built from part layers (the
## little stand-in men now, the creator's drawings later) plays one shared,
## over-the-top animation set: idle, walk, wind-up, punch, shoot, support,
## hurt, knockback, knockout, get up, dizzy and a hammy boss death.


func _rig() -> CutoutRig:
	var rig: CutoutRig = add_child_autofree(CutoutRig.new())
	rig.build(CutoutRig.stand_in_parts(Color("ffcf33"), UnitLook.for_key("enforcer")))
	return rig


func test_a_stand_in_has_every_part_pinned_to_its_parent() -> void:
	var rig := _rig()
	for part in CutoutCheck.PARTS:
		assert_true(rig.parts.has(part), part + " is a part")
		if CutoutCheck.PARTS[part] != "":
			assert_eq(rig.parts[part].get_parent(), rig.parts[CutoutCheck.PARTS[part]], part + " hangs from its parent")
	assert_lt(rig.pivots["head"].y, rig.pivots["leg_front"].y, "the neck is above the hips")
	for arm in ["arm_front", "arm_back"]:
		assert_lt(rig.pivots[arm].y, 110.0, arm + " turns at the shoulder, not the hip")
	assert_gt(rig.pivots["head"].y, 70.0, "the head turns at the neck")
	assert_lt(rig.pivots["leg_front"].y, 185.0, "a leg turns at the hip")


func test_every_animation_plays_through_with_a_pose_for_every_part() -> void:
	for anim in CutoutRig.ANIMS:
		var length := CutoutRig.length_of(anim)
		assert_gt(length, 0.0, anim)
		for t in [0.0, length * 0.3, length * 0.7, length]:
			var pose := CutoutRig.pose_at(anim, t)
			for part in CutoutCheck.PARTS:
				assert_true(pose.has(part), "%s at %.2f poses %s" % [anim, t, part])
			assert_true(pose.has("root_rot") and pose.has("root_offset") and pose.has("root_scale"), anim)


func test_key_poses_land_at_their_key_times() -> void:
	var shoot := CutoutRig.pose_at("shoot", CutoutRig.key_time("shoot"))
	assert_lt(float(shoot["arm_front"]), -80.0, "the gun arm points at the target")
	assert_true(bool(shoot["flash"]), "with a muzzle flash")
	var punch_back := CutoutRig.pose_at("punch", CutoutRig.key_time("punch") - 0.08)
	var punch := CutoutRig.pose_at("punch", CutoutRig.key_time("punch"))
	assert_gt(float(punch_back["arm_front"]), 30.0, "a big wind-up behind")
	assert_lt(float(punch["arm_front"]), -70.0, "then the swing")
	var knocked := CutoutRig.pose_at("knockback", CutoutRig.key_time("knockback"))
	assert_lt(float(knocked["root_rot"]), -20.0, "thrown backwards")
	var squash := CutoutRig.pose_at("knockback", 0.35)
	assert_gt((squash["root_scale"] as Vector2).x, 1.1, "squashed on landing")
	var out := CutoutRig.pose_at("knockout", CutoutRig.length_of("knockout"))
	assert_almost_eq(float(out["root_rot"]), -90.0, 0.01, "flat on the floor")
	var boss := CutoutRig.pose_at("boss_death", CutoutRig.length_of("boss_death"))
	assert_almost_eq(float(boss["root_rot"]), -90.0, 0.01)
	assert_gt(CutoutRig.length_of("boss_death"), CutoutRig.length_of("knockout") * 1.5, "bosses take their time dying")


func test_actions_play_once_then_fall_back_to_the_state() -> void:
	var rig := _rig()
	rig.state = "walk"
	rig.play("punch")
	assert_eq(rig.action, "punch")
	rig.advance(CutoutRig.length_of("punch") + 0.05)
	assert_eq(rig.action, "", "the punch is over")
	assert_eq(rig.current_anim(), "walk", "back to walking")


func test_a_knockout_stays_down_until_revived() -> void:
	var rig := _rig()
	rig.play("knockout")
	rig.advance(5.0)
	assert_eq(rig.state, "down", "stays down")
	assert_almost_eq(rig.body.rotation_degrees, -90.0, 0.5, "lying flat")
	rig.play("get_up")
	rig.advance(5.0)
	assert_eq(rig.state, "idle", "back on their feet")
	assert_almost_eq(rig.body.rotation_degrees, 0.0, 0.5)


func test_facing_left_mirrors_the_puppet() -> void:
	var rig := _rig()
	rig.facing = -1
	rig.advance(0.01)
	assert_lt(rig.body.scale.x, 0.0)


func test_the_creators_layers_swap_in_and_play_the_same_animations() -> void:
	var dir := "user://rig_test_art"
	DirAccess.make_dir_recursive_absolute(dir)
	var rects := {"torso": Rect2i(200, 150, 112, 200), "head": Rect2i(206, 40, 100, 120),
		"arm_front": Rect2i(250, 160, 40, 160), "arm_back": Rect2i(220, 160, 40, 160),
		"leg_front": Rect2i(260, 330, 45, 182), "leg_back": Rect2i(210, 330, 45, 182)}
	for part in rects:
		var img := Image.create(512, 512, false, Image.FORMAT_RGBA8)
		img.fill_rect(rects[part], Color.BLACK)
		img.save_png("%s/%s.png" % [dir, part])
	var parts := CutoutRig.folder_parts(dir)
	assert_eq(parts.size(), 6, "all six layers load")
	var rig: CutoutRig = add_child_autofree(CutoutRig.new())
	rig.build(parts)
	rig.play("shoot")
	rig.advance(CutoutRig.key_time("shoot"))
	assert_lt(rig.parts["arm_front"].rotation_degrees, -80.0, "the creator's arm aims the same way")
	assert_eq(CutoutRig.folder_parts("user://no_such_folder"), {}, "no art yet: no parts")


## Ticket 06: henchmen at their jobs when the agents burst in, holding what
## the job needs, then a startled jump.
func test_job_poses_loop_and_hold_the_job() -> void:
	var rig := _rig()
	for job in CutoutRig.JOBS:
		rig.state = job
		rig.advance(0.01)
		assert_eq(rig.current_anim(), job)
		var held := rig.find_children("Held_*", "", true, false)
		var showing := held.filter(func(n): return (n as Node2D).visible)
		assert_eq(showing.size(), 1 if str(CutoutRig.JOBS[job][1]) != "" else 0, job + " holds its thing")
	rig.state = "idle"
	rig.advance(0.01)
	assert_true(rig.find_children("Held_*", "", true, false).all(func(n): return not (n as Node2D).visible), "and puts it away")


func test_a_startled_henchman_jumps() -> void:
	var jump := CutoutRig.pose_at("startle", CutoutRig.key_time("startle"))
	assert_lt((jump["root_offset"] as Vector2).y, -40.0, "off the floor")
	assert_lt(float(jump["arm_front"]), -120.0, "arms up")
