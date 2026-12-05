extends GutTest
## Spec 004, ticket 02: the check that tells the creator what's missing or
## wrong in a character folder before it goes into the game, and finds each
## part's pivot from where it overlaps its parent.

const DIR := "user://cutout_check_test"


func before_each() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	for f in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(DIR + "/" + f)


## A layer: a full canvas, transparent except one opaque rectangle.
func _layer(part: String, rect: Rect2i, size := Vector2i(512, 512)) -> void:
	var img := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	img.fill_rect(rect, Color.BLACK)
	img.save_png("%s/%s.png" % [DIR, part])


## A whole puppet standing on the bottom edge, facing right.
func _puppet() -> void:
	_layer("torso", Rect2i(200, 150, 112, 200))
	_layer("head", Rect2i(206, 40, 100, 120))
	_layer("arm_front", Rect2i(250, 160, 40, 160))
	_layer("arm_back", Rect2i(220, 160, 40, 160))
	_layer("leg_front", Rect2i(260, 330, 45, 182))
	_layer("leg_back", Rect2i(210, 330, 45, 182))


func test_a_complete_puppet_has_no_problems_and_pivots_where_parts_overlap() -> void:
	_puppet()
	var result := CutoutCheck.check(DIR)
	assert_eq(result["problems"], [], "a complete puppet passes")
	var pivot: Vector2 = result["pivots"]["head"]
	assert_almost_eq(pivot.y, 155.0, 6.0, "the head turns where it overlaps the torso, at the neck")
	assert_almost_eq((result["pivots"]["leg_front"] as Vector2).y, 340.0, 6.0, "a leg turns at the hip")


func test_missing_parts_are_named() -> void:
	_puppet()
	DirAccess.remove_absolute(DIR + "/arm_back.png")
	var problems: Array = CutoutCheck.check(DIR)["problems"]
	assert_eq(problems.size(), 1)
	assert_string_contains(str(problems[0]), "arm_back")


func test_layers_of_different_sizes_are_flagged() -> void:
	_puppet()
	_layer("head", Rect2i(206, 40, 100, 120), Vector2i(600, 512))
	var problems: Array = CutoutCheck.check(DIR)["problems"]
	assert_eq(problems.size(), 1)
	assert_string_contains(str(problems[0]), "head")
	assert_string_contains(str(problems[0]), "size")


func test_a_part_that_does_not_touch_its_parent_is_flagged() -> void:
	_puppet()
	_layer("arm_front", Rect2i(400, 10, 30, 60))
	var problems: Array = CutoutCheck.check(DIR)["problems"]
	assert_eq(problems.size(), 1)
	assert_string_contains(str(problems[0]), "arm_front")
	assert_string_contains(str(problems[0]), "overlap")


func test_a_puppet_must_stand_on_the_bottom_edge_and_be_big_enough() -> void:
	_layer("torso", Rect2i(10, 10, 40, 40), Vector2i(256, 256))
	for part in ["head", "arm_front", "arm_back", "leg_front", "leg_back"]:
		_layer(part, Rect2i(20, 20, 20, 20), Vector2i(256, 256))
	var text := " ".join(CutoutCheck.check(DIR)["problems"])
	assert_string_contains(text, "tall")
	assert_string_contains(text, "bottom edge")


func test_optional_layers_are_checked_only_when_present() -> void:
	_puppet()
	_layer("head_ko", Rect2i(206, 40, 100, 120))
	assert_eq(CutoutCheck.check(DIR)["problems"], [])
	_layer("prop", Rect2i(0, 0, 10, 10), Vector2i(100, 100))
	assert_eq((CutoutCheck.check(DIR)["problems"] as Array).size(), 1, "an optional layer must match the canvas too")


func test_every_casino_character_has_a_folder_waiting() -> void:
	for id in CutoutCheck.CASINO:
		assert_true(DirAccess.dir_exists_absolute(CutoutCheck.ROOT + "/" + id), id + " has a drop folder")
