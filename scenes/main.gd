extends Control
## The HQ: start a new run, continue the saved one, or watch the test fight.

const RUN_SCENE := "res://scenes/run/run_screen.tscn"
const FIGHT_SCENE := "res://scenes/fight/fight_view.tscn"
const TEMPLATE_SCENE := "res://scenes/art/animation_template.tscn"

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
	_show_unlock_track()
	_add_template_button()


## The animation template (spec 004): what every puppet layer has to do.
func _add_template_button() -> void:
	var b := Button.new()
	b.name = "TemplateButton"
	b.text = "Animation template"
	b.anchor_left = 1.0
	b.anchor_right = 1.0
	b.anchor_top = 1.0
	b.anchor_bottom = 1.0
	b.offset_left = -300.0
	b.offset_right = -30.0
	b.offset_top = -90.0
	b.offset_bottom = -40.0
	b.pressed.connect(func(): get_tree().change_scene_to_file(TEMPLATE_SCENE))
	add_child(b)


## The next carrot (ticket 002/06): the next unlock, the points still needed,
## and the challenge tier.
func _show_unlock_track() -> void:
	var legacy := Legacy.load_or_new()
	var label := Label.new()
	label.name = "UnlockTrack"
	var next := legacy.next_unlock()
	var text := "Every unlock on the track is yours." if next.is_empty() else 		"Next unlock: %s
%s
%d of %d legacy points: %d to go" % [str(next["name"]), str(next["description"]),
			legacy.points, int(next["cost"]), legacy.points_needed()]
	if legacy.tier > 0:
		text += "
Challenge tier %d open  ·  %d in the hall of fame" % [legacy.tier, legacy.hall_of_fame.size()]
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_color", Color("ffd23f"))
	add_child(label)
	# Centred near the top, clear of the title and the buttons.
	label.anchor_left = 0.5
	label.anchor_right = 0.5
	label.offset_left = -600.0
	label.offset_right = 600.0
	label.offset_top = 80.0
	label.offset_bottom = 260.0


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
