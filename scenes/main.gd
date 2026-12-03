extends Control
## The HQ: start a new run, continue the saved one, or watch the test fight.

const RUN_SCENE := "res://scenes/run/run_screen.tscn"
const FIGHT_SCENE := "res://scenes/fight/fight_view.tscn"

@onready var title_label: Label = $TitleLabel
@onready var fight_button: Button = $FightButton
@onready var new_run_button: Button = $NewRunButton
@onready var continue_button: Button = $ContinueButton
@onready var codex_button: Button = $CodexButton
@onready var history_button: Button = $HistoryButton


func _ready() -> void:
	title_label.text = GameInfo.TITLE
	get_window().title = "%s %s" % [GameInfo.TITLE, GameInfo.VERSION]
	fight_button.pressed.connect(_on_fight_pressed)
	new_run_button.pressed.connect(_on_new_run_pressed)
	continue_button.pressed.connect(_on_continue_pressed)
	continue_button.visible = SaveGame.has_save()
	codex_button.pressed.connect(_open_page.bind("codex"))
	history_button.pressed.connect(_open_page.bind("history"))


func _open_page(page: String) -> void:
	RunScreen.start_page = page
	get_tree().change_scene_to_file(RUN_SCENE)


func _on_fight_pressed() -> void:
	get_tree().change_scene_to_file(FIGHT_SCENE)


func _on_new_run_pressed() -> void:
	RunScreen.resume = false
	SaveGame.clear()
	get_tree().change_scene_to_file(RUN_SCENE)


func _on_continue_pressed() -> void:
	RunScreen.resume = true
	get_tree().change_scene_to_file(RUN_SCENE)
