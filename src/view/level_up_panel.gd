class_name LevelUpPanel
extends PanelContainer
## Shown between fights when the player's agent has choices to make: spend
## talent points in the three trees, pick one of two new skills, and choose
## which (at most six) skills are on the skill bar.

signal finished

const ACCENT := Color("ffd23f")
const MUTED := Color(1, 1, 1, 0.45)
const TAKEN := Color("7fd17f")

var progress: AgentProgress

var _header: ScreenHeader
var _trees_row: HBoxContainer
var _offer_box: VBoxContainer
var _skill_bar: SkillBar
var _continue: Button


func _init(agent_progress: AgentProgress) -> void:
	progress = agent_progress


func _ready() -> void:
	custom_minimum_size = Vector2(1720, 0)
	# The panel style comes from the comic theme (art/theme/comic_theme.tres).
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	add_child(column)
	_header = ScreenHeader.new("", "", 1700.0)
	column.add_child(_header)
	_trees_row = HBoxContainer.new()
	_trees_row.add_theme_constant_override("separation", 16)
	column.add_child(_trees_row)
	_offer_box = VBoxContainer.new()
	column.add_child(_offer_box)
	# The skill bar (spec 005): drag known skills on and off.
	_skill_bar = SkillBar.new(progress, true)
	_skill_bar.changed.connect(refresh)
	column.add_child(_skill_bar)
	_continue = Button.new()
	_continue.text = "Continue"
	_continue.custom_minimum_size = Vector2(200, 44)
	_continue.pressed.connect(func() -> void: finished.emit())
	column.add_child(_continue)
	refresh()


func refresh() -> void:
	var kit := ClassKits.kit(progress.class_id)
	var h := header()
	_header.show_text(str(h["title"]), str(h["why"]))
	_rebuild_trees(kit)
	_rebuild_offer(kit)
	_skill_bar.queue_redraw()
	_continue.disabled = progress.has_pending_choices()
	_continue.text = "Continue" if not _continue.disabled else "Make your choices to continue"


## What this screen is and why it came up (spec 005): {title, why}.
func header() -> Dictionary:
	var kit := ClassKits.kit(progress.class_id)
	var title := "Level %d: pick a talent" % progress.level
	if not progress.current_offer().is_empty():
		title += " and a skill"
	var points := progress.talent_points
	return {"title": title, "why": "Your %s reached level %d: %d talent point%s to spend%s." % [
		str(kit.get("name", "")), progress.level, points, "" if points == 1 else "s",
		", and a new skill to learn" if not progress.current_offer().is_empty() else ""]}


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


func _on_talent(talent_id: String) -> void:
	progress.take_talent(talent_id)
	refresh()


func _on_skill(skill_id: String) -> void:
	progress.choose_skill(skill_id)
	refresh()
