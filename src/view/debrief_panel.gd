class_name DebriefPanel
extends PanelContainer
## Between fights: take a look at the loot, wear upgrades, and edit the
## agent's behaviour rules (condition -> skill, in priority order).

signal finished

const ACCENT := Color("ffd23f")
const BETTER := Color("7fd17f")
const WORSE := Color("ff6b5b")


var progress: AgentProgress
var loot: Array

var _loot_box: VBoxContainer
var _rules_box: VBoxContainer
var _add_rule: Button
var _supplies: Label


func _init(agent_progress: AgentProgress, new_loot: Array) -> void:
	progress = agent_progress
	loot = new_loot


func _ready() -> void:
	custom_minimum_size = Vector2(1500, 0)
	# The panel style comes from the comic theme (art/theme/comic_theme.tres).
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	add_child(column)
	column.add_child(_heading("Debrief: loot"))
	_loot_box = VBoxContainer.new()
	column.add_child(_loot_box)
	# The skill bar (spec 005): what the rules below can use.
	var bar := SkillBar.new(progress, true)
	bar.changed.connect(refresh)
	column.add_child(bar)
	column.add_child(_heading("Behaviour rules: checked top to bottom, the first that fits fires"))
	_supplies = Label.new()
	_supplies.add_theme_font_size_override("font_size", 18)
	column.add_child(_supplies)
	_rules_box = VBoxContainer.new()
	column.add_child(_rules_box)
	_add_rule = Button.new()
	_add_rule.custom_minimum_size = Vector2(220, 36)
	_add_rule.pressed.connect(_on_add_rule)
	column.add_child(_add_rule)
	var done := Button.new()
	done.text = "Continue"
	done.custom_minimum_size = Vector2(200, 44)
	done.pressed.connect(func() -> void: finished.emit())
	column.add_child(done)
	refresh()


func refresh() -> void:
	_rebuild_loot()
	_rebuild_rules()
	_supplies.text = _supplies_text()
	_add_rule.text = "Add a rule (%d/%d used)" % [progress.rules.size(), progress.rule_slots]
	_add_rule.disabled = progress.rules.size() >= progress.rule_slots


func _heading(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 24)
	label.add_theme_color_override("font_color", ACCENT)
	return label


func _rebuild_loot() -> void:
	for child in _loot_box.get_children():
		child.queue_free()
	var unclaimed: Array = []
	for item in loot:
		if progress.bag.has(item):
			unclaimed.append(item)
	if unclaimed.is_empty():
		var none := Label.new()
		none.text = "Nothing new to wear." if not loot.is_empty() else "No loot from this fight."
		_loot_box.add_child(none)
		return
	for item in unclaimed:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var name_label := Label.new()
		name_label.text = Items.describe(item)
		name_label.add_theme_color_override("font_color", Items.RARITY_COLORS[item["rarity"]])
		name_label.custom_minimum_size = Vector2(1050, 0)
		row.add_child(name_label)
		var delta := progress.upgrade_score(item)
		var verdict := Label.new()
		verdict.text = ("Upgrade +%d" % roundi(delta)) if delta > 0.0 else ("Worse %d" % roundi(delta))
		verdict.add_theme_color_override("font_color", BETTER if delta > 0.0 else WORSE)
		verdict.custom_minimum_size = Vector2(150, 0)
		row.add_child(verdict)
		var wear := Button.new()
		wear.text = "Equip"
		wear.pressed.connect(_on_equip.bind(str(item["id"])))
		row.add_child(wear)
		_loot_box.add_child(row)


## The conditions this agent's rules can use: the basics plus earned ones.
func conditions() -> Array[Dictionary]:
	return Behaviours.conditions_for(progress)


func _supplies_text() -> String:
	var parts: PackedStringArray = []
	var seen: Array = []
	for id in progress.consumables:
		if not seen.has(id):
			seen.append(id)
			parts.append("%s ×%d" % [Behaviours.use_name(progress.class_id, str(id)), progress.consumables.count(id)])
	var tactics := progress.behaviours.filter(func(b): return Behaviours.is_tactic(str(b)))
	var text := "Consumables (%d/%d): %s" % [progress.consumables.size(), progress.consumable_slots,
		", ".join(parts) if not parts.is_empty() else "none"]
	if not tactics.is_empty():
		text += "   ·   Tactics: " + ", ".join(PackedStringArray(tactics.map(func(t): return Behaviours.use_name(progress.class_id, str(t)))))
	return text


func _rebuild_rules() -> void:
	for child in _rules_box.get_children():
		child.queue_free()
	var skills := Behaviours.uses_for(progress)
	var CONDITIONS := conditions()
	for i in progress.rules.size():
		var rule: Dictionary = progress.rules[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var number := Label.new()
		number.text = "%d." % (i + 1)
		number.custom_minimum_size = Vector2(30, 0)
		row.add_child(number)
		var when := OptionButton.new()
		var condition_index := 0
		for c in CONDITIONS.size():
			when.add_item(str(CONDITIONS[c]["label"]), c)
			if CONDITIONS[c]["when"] == rule.get("when", "always"):
				condition_index = c
		when.select(condition_index)
		when.custom_minimum_size = Vector2(320, 36)
		when.item_selected.connect(_on_condition.bind(i))
		row.add_child(when)
		var kind := str(CONDITIONS[condition_index]["kind"])
		if kind != "none":
			var amount := SpinBox.new()
			if kind == "percent":
				amount.min_value = 5
				amount.max_value = 95
				amount.step = 5
				amount.suffix = "%"
				amount.value = roundi(float(rule.get("below", 0.5)) * 100.0)
			else:
				amount.min_value = 1
				amount.max_value = 100
				amount.value = float(rule.get("at_least", 1))
			amount.value_changed.connect(_on_amount.bind(i))
			row.add_child(amount)
		var then_label := Label.new()
		then_label.text = "then use"
		row.add_child(then_label)
		var use := OptionButton.new()
		var use_index := -1
		for k in skills.size():
			use.add_item(Behaviours.use_name(progress.class_id, skills[k]), k)
			if skills[k] == rule.get("use", ""):
				use_index = k
		if use_index == -1:
			var missing := str(rule.get("use", ""))
			var missing_name := Behaviours.use_name(progress.class_id, missing)
			use.add_item("%s (not carried or slotted: rule is skipped)" % missing_name, skills.size())
			use_index = skills.size()
		use.select(use_index)
		use.custom_minimum_size = Vector2(240, 36)
		use.item_selected.connect(_on_skill.bind(i))
		row.add_child(use)
		for move in [[-1, "Up"], [1, "Down"]]:
			var b := Button.new()
			b.text = str(move[1])
			b.custom_minimum_size = Vector2(70, 36)
			b.pressed.connect(_on_move.bind(i, int(move[0])))
			row.add_child(b)
		var remove := Button.new()
		remove.text = "Remove"
		remove.pressed.connect(_on_remove.bind(i))
		row.add_child(remove)
		_rules_box.add_child(row)


func _on_equip(item_id: String) -> void:
	progress.equip(item_id)
	refresh()


func _on_condition(index: int, rule_index: int) -> void:
	var rule: Dictionary = (progress.rules[rule_index] as Dictionary).duplicate()
	var condition: Dictionary = conditions()[index]
	rule["when"] = condition["when"]
	rule.erase("below")
	rule.erase("at_least")
	if condition["kind"] == "percent":
		rule["below"] = 0.5
	elif condition["kind"] == "count":
		rule["at_least"] = 1
	rule["label"] = _label_for(rule)
	progress.set_rule(rule_index, rule)
	refresh()


func _on_amount(value: float, rule_index: int) -> void:
	var rule: Dictionary = (progress.rules[rule_index] as Dictionary).duplicate()
	if rule.has("below"):
		rule["below"] = value / 100.0
	else:
		rule["at_least"] = value
	rule["label"] = _label_for(rule)
	progress.set_rule(rule_index, rule)


func _on_skill(index: int, rule_index: int) -> void:
	var uses := Behaviours.uses_for(progress)
	if index >= uses.size():
		return
	var rule: Dictionary = (progress.rules[rule_index] as Dictionary).duplicate()
	rule["use"] = uses[index]
	rule["label"] = _label_for(rule)
	progress.set_rule(rule_index, rule)
	refresh()


func _on_move(rule_index: int, direction: int) -> void:
	progress.move_rule(rule_index, direction)
	refresh()


func _on_remove(rule_index: int) -> void:
	progress.remove_rule(rule_index)
	refresh()


func _on_add_rule() -> void:
	var first_skill := progress.slotted[0] if not progress.slotted.is_empty() else ""
	var rule := {"when": "always", "use": first_skill}
	rule["label"] = _label_for(rule)
	progress.add_rule(rule)
	refresh()


## Plain words for the on-screen caption, e.g. "Mend when an ally's health is below 85%".
func _label_for(rule: Dictionary) -> String:
	var skill_name := Behaviours.use_name(progress.class_id, str(rule.get("use", "")))
	for c in conditions():
		if c["when"] == rule.get("when", ""):
			match str(c["kind"]):
				"percent":
					return "%s: %s %d%%" % [skill_name, str(c["label"]).to_lower(), roundi(float(rule.get("below", 0.5)) * 100.0)]
				"count":
					return "%s: %s %d" % [skill_name, str(c["label"]).to_lower(), int(rule.get("at_least", 1))]
				_:
					return skill_name if c["when"] == "always" else "%s: %s" % [skill_name, str(c["label"]).to_lower()]
	return skill_name
