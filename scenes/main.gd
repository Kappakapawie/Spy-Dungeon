extends Control
## Entry point. Shows the title and, for now, a way into the test fight.

const FIGHT_SCENE := "res://scenes/fight/fight_view.tscn"

@onready var title_label: Label = $TitleLabel
@onready var fight_button: Button = $FightButton


func _ready() -> void:
	title_label.text = GameInfo.TITLE
	get_window().title = "%s %s" % [GameInfo.TITLE, GameInfo.VERSION]
	fight_button.pressed.connect(_on_fight_pressed)


func _on_fight_pressed() -> void:
	get_tree().change_scene_to_file(FIGHT_SCENE)
