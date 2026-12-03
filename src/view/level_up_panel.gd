class_name LevelUpPanel
extends PanelContainer
## Shown between fights when the player's agent has choices to make: spend
## talent points in the three trees, pick one of two new skills, and choose
## which (at most six) skills are slotted.

signal finished

const ACCENT := Color("ffd23f")
const MUTED := Color(1, 1, 1, 0.45)
const TAKEN := Color("7fd17f")

var progress: AgentProgress

var _title: Label
var _trees_row: HBoxContainer
var _offer_box: VBoxContainer
var _slots_box: HFlowContainer
var _continue: Button


func _init(agent_progress: AgentProgress) -> void:
	progress = agent_progress


func _ready() -> void:
	custom_minimum_size = Vector2(1720, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.06, 0.08, 0.96)
	style.border_color = ACCENT
	style.set_border_width_all(3)
	style.set_content_margin_all(20)
	add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	add_child(column)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 30)
	_title.add_theme_color_override("font_color", ACCENT)
	column.add_child(_title)
	_trees_row = HBoxContainer.new()
	_trees_row.add_theme_constant_override("separation", 16)
	column.add_child(_trees_row)
	_offer_box = VBoxContainer.new()
	column.add_child(_offer_box)
	var slots_label := Label.new()
	slots_label.text = "Slotted skills (up to %d): click to slot or unslot" % AgentBuilder.MAX_SLOTTED
	column.add_child(slots_label)
	_slots_box = HFlowContainer.new()
	column.add_child(_slots_box)
	_continue = Button.new()
	_continue.text = "Continue"
	_continue.custom_minimum_size = Vector2(200, 44)
	_continue.pressed.connect(func() -> void: finished.emit())
	column.add_child(_continue)
	refresh()


func refresh() -> void:
	var kit := ClassKits.kit(progress.class_id)
	_title.text = "%s reaches level %d  ·  %d talent point%s to spend" % [
		str(kit.get("name", "")), progress.level, progress.talent_points, "" if progress.talent_points == 1 else "s"]
	_rebuild_trees(kit)
	_rebuild_offer(kit)
	_rebuild_slots(kit)
	_continue.disabled = progress.has_pending_choices()
	_continue.text = "Continue" if not _continue.disabled else "Make your choices to continue"


func _rebuild_trees(kit: Dictionary) -> void:
	for child in _trees_row.get_children():
		child.queue_free()
	for tree in kit.get("trees", []):
		var col := VBoxContainer.new()
		col.custom_minimum_size = Vector2(555, 0)
		var points := ClassKits.points_in_tree(progress.class_id, progress.talents, str(tree["id"]))
		var header := Label.new()
		header.text = "%s  (%d)" % [str(tree["name"]), points]
		header.add_theme_font_size_override("font_size", 22)
		col.add_child(header)
		for t in tree["talents"]:
			var talent_id := str(t["id"])
			var b := Button.new()
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.clip_text = true
			b.custom_minimum_size = Vector2(555, 32)
			b.add_theme_font_size_override("font_size", 14)
			var taken := progress.talents.has(talent_id)
			b.text = "%s %d · %s: %s" % ["✓" if taken else "Tier", int(t["tier"]), str(t["name"]), str(t["description"])]
			b.tooltip_text = str(t["description"])
			b.disabled = not progress.can_take_talent(talent_id)
			if taken:
				b.add_theme_color_override("font_disabled_color", TAKEN)
			b.pressed.connect(_on_talent.bind(talent_id))
			col.add_child(b)
		_trees_row.add_child(col)


func _rebuild_offer(kit: Dictionary) -> void:
	for child in _offer_box.get_children():
		child.queue_free()
	var offer := progress.current_offer()
	if offer.is_empty():
		return
	var label := Label.new()
	label.text = "Choose a new skill:"
	label.add_theme_font_size_override("font_size", 22)
	_offer_box.add_child(label)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	for skill_id in offer:
		var skill: Dictionary = kit["skills"][skill_id]
		var b := Button.new()
		b.text = "%s: %s" % [str(skill.get("name", skill_id)), str(skill.get("description", ""))]
		b.custom_minimum_size = Vector2(700, 44)
		b.add_theme_color_override("font_color", ACCENT)
		b.pressed.connect(_on_skill.bind(str(skill_id)))
		row.add_child(b)
	_offer_box.add_child(row)


func _rebuild_slots(kit: Dictionary) -> void:
	for child in _slots_box.get_children():
		child.queue_free()
	for skill_id in progress.known_skills():
		var skill: Dictionary = kit["skills"][skill_id]
		var b := Button.new()
		b.toggle_mode = true
		b.button_pressed = progress.slotted.has(skill_id)
		b.text = str(skill.get("name", skill_id))
		b.tooltip_text = str(skill.get("description", ""))
		b.custom_minimum_size = Vector2(180, 40)
		b.toggled.connect(_on_slot.bind(skill_id))
		_slots_box.add_child(b)


func _on_talent(talent_id: String) -> void:
	progress.take_talent(talent_id)
	refresh()


func _on_skill(skill_id: String) -> void:
	progress.choose_skill(skill_id)
	refresh()


func _on_slot(on: bool, skill_id: String) -> void:
	progress.set_slotted(skill_id, on)
	refresh()
