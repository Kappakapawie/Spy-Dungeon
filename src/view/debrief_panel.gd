class_name DebriefPanel
extends PanelContainer
## Between fights: take a look at the loot, wear upgrades, and edit the
## agent's behaviour rules (condition -> skill, in priority order).

signal finished

const ACCENT := Color("ffd23f")
const BETTER := Color("7fd17f")
const WORSE := Color("ff6b5b")

## Conditions the editor offers. "kind" says what the number means.
const CONDITIONS: Array[Dictionary] = [
	{"when": "always", "label": "Always", "kind": "none"},
	{"when": "self_health_below", "label": "My health below", "kind": "percent"},
	{"when": "ally_health_below", "label": "An ally's health below", "kind": "percent"},
	{"when": "tank_health_below", "label": "The tank's health below", "kind": "percent"},
	{"when": "target_health_below", "label": "Target's health below", "kind": "percent"},
	{"when": "enemy_target_not_me", "label": "An enemy attacks a teammate", "kind": "none"},
	{"when": "enemy_casting", "label": "An enemy is casting", "kind": "none"},
	{"when": "ally_has_dispellable", "label": "An ally has a poison or curse", "kind": "none"},
	{"when": "ally_downed", "label": "An ally is down", "kind": "none"},
	{"when": "setups_at_least", "label": "Setups at least", "kind": "count"},
	{"when": "resource_at_least", "label": "My resource at least", "kind": "count"},
	{"when": "enemies_at_least", "label": "Enemies at least", "kind": "count"},
]

var progress: AgentProgress
var loot: Array

var _loot_box: VBoxContainer
var _rules_box: VBoxContainer
var _add_rule: Button


func _init(agent_progress: AgentProgress, new_loot: Array) -> void:
	progress = agent_progress
	loot = new_loot


func _ready() -> void:
	custom_minimum_size = Vector2(1500, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.06, 0.08, 0.96)
	style.border_color = ACCENT
	style.set_border_width_all(3)
	style.set_content_margin_all(20)
	add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	add_child(column)
	column.add_child(_heading("Debrief: loot"))
	_loot_box = VBoxContainer.new()
	column.add_child(_loot_box)
	column.add_child(_heading("Behaviour rules: checked top to bottom, the first that fits fires"))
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


func _rebuild_rules() -> void:
	for child in _rules_box.get_children():
		child.queue_free()
	var skills := progress.slotted
	var kit := ClassKits.kit(progress.class_id)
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
			use.add_item(str(kit["skills"][skills[k]].get("name", skills[k])), k)
			if skills[k] == rule.get("use", ""):
				use_index = k
		if use_index == -1:
			var missing := str(rule.get("use", ""))
			var missing_name := str(kit["skills"].get(missing, {}).get("name", missing))
			use.add_item("%s (not slotted: rule is skipped)" % missing_name, skills.size())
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
	var condition := CONDITIONS[index]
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
	if index >= progress.slotted.size():
		return
	var rule: Dictionary = (progress.rules[rule_index] as Dictionary).duplicate()
	rule["use"] = progress.slotted[index]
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
	var kit := ClassKits.kit(progress.class_id)
	var skill_name := str(kit["skills"].get(str(rule.get("use", "")), {}).get("name", rule.get("use", "")))
	for c in CONDITIONS:
		if c["when"] == rule.get("when", ""):
			match str(c["kind"]):
				"percent":
					return "%s: %s %d%%" % [skill_name, str(c["label"]).to_lower(), roundi(float(rule.get("below", 0.5)) * 100.0)]
				"count":
					return "%s: %s %d" % [skill_name, str(c["label"]).to_lower(), int(rule.get("at_least", 1))]
				_:
					return skill_name if c["when"] == "always" else "%s: %s" % [skill_name, str(c["label"]).to_lower()]
	return skill_name
