extends GutTest
## Smoke test: the game's entry scene loads and shows the game's title.


func test_main_scene_shows_the_title() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	assert_not_null(scene, "main scene should load")
	var main: Control = add_child_autofree(scene.instantiate())
	var label: Label = main.get_node("TitleLabel")
	assert_eq(label.text, "DEAD DROP")
