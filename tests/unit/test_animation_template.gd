extends GutTest
## Spec 004, ticket 04: the in-game animation template shows every animation
## on one puppet, and a character folder's drawings or what's wrong with them.


func _template() -> AnimationTemplate:
	var t: AnimationTemplate = add_child_autofree(load("res://scenes/art/animation_template.tscn").instantiate())
	await wait_process_frames(1)
	return t


func test_it_plays_every_animation_side_by_side() -> void:
	var t := await _template()
	assert_eq(t.rigs.size(), CutoutRig.ANIMS.size())
	t._process(0.3)
	assert_eq(t.rigs["punch"].current_anim(), "punch", "one-shots play")
	assert_eq(t.rigs["walk"].current_anim(), "walk", "loops loop")
	t._process(3.0)
	t._process(0.1)
	assert_eq(t.rigs["punch"].current_anim(), "punch", "and replay after a pause")


func test_the_stand_in_and_every_character_folder_can_be_picked() -> void:
	var names := AnimationTemplate.characters()
	assert_has(names, "Little man (agent)")
	for id in CutoutCheck.CASINO:
		assert_has(names, id, id + " can be previewed once drawn")


func test_an_unfinished_folder_shows_its_problems_and_the_stand_in() -> void:
	var t := await _template()
	t.pick("casino_heavy")
	assert_false(t.problems.is_empty(), "the empty folder says what's missing")
	assert_eq(t.rigs["idle"].parts.size(), 6, "the stand-in plays meanwhile")


func test_hq_opens_the_template() -> void:
	var main = add_child_autofree(load("res://scenes/main.tscn").instantiate())
	await wait_process_frames(1)
	assert_not_null(main.get_node_or_null("TemplateButton"))
