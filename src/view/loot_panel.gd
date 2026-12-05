class_name LootPanel
extends PanelContainer
## The loot screen (spec 005, decision 0063): the team rolls on what dropped,
## like a WoW group. Each drop is an item card with the comparison tooltip for
## the player, and a line per teammate saying what it will roll and why. The
## player picks need, greed or pass on each; the roll shows at once, every
## roll with its reason, the winner on top.

signal finished

const ACCENT := Color("ffd23f")
const MUTED := Color(1, 1, 1, 0.65)
const WON := Color("7fd17f")
const CHOICES: Array[String] = [Loot.NEED, Loot.GREED, Loot.PASS]

var run: RunState
var context := "Mission cleared"
## What the player won here, for the debrief.
var won: Array = []

var _drops_box: HFlowContainer
var _done: Button
## One entry per drop shown: {item, box (the drop's column), result}.
var _shown: Array = []
var _count := 0


func _init(the_run: RunState, why: String = "Mission cleared") -> void:
	run = the_run
	context = why
	_count = run.drops.size()
	name = "LootPanel"


func _ready() -> void:
	custom_minimum_size = Vector2(1700, 0)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	add_child(column)
	var h := header()
	column.add_child(ScreenHeader.new(str(h["title"]), str(h["why"]), 1680.0))
	_drops_box = HFlowContainer.new()
	_drops_box.add_theme_constant_override("h_separation", 18)
	_drops_box.add_theme_constant_override("v_separation", 18)
	column.add_child(_drops_box)
	_done = Button.new()
	_done.custom_minimum_size = Vector2(240, 44)
	_done.pressed.connect(func() -> void: finished.emit())
	column.add_child(_done)
	for item in run.drops:
		_shown.append({"item": item, "box": null, "result": {}})
	for entry in _shown:
		entry["box"] = VBoxContainer.new()
		_drops_box.add_child(entry["box"])
		_fill(entry)
	_refresh_done()


## What this screen is and why it came up (spec 005): {title, why}.
func header() -> Dictionary:
	return {"title": "%s: loot" % context,
		"why": "%d piece%s dropped. The whole team rolls: need beats greed, the highest roll wins." % [
			_count, "" if _count == 1 else "s"]}


## Rolls one drop with the player's choice (need, greed or pass).
func choose(drop_index: int, choice: String) -> Dictionary:
	var entry: Dictionary = _shown[drop_index]
	if not (entry["result"] as Dictionary).is_empty():
		return entry["result"]
	var at := run.drops.find(entry["item"])
	if at < 0:
		return {}
	var result := run.roll_drop(at, choice)
	entry["result"] = result
	if str(result["winner"]) == RunState.PLAYER_ID:
		won.append(entry["item"])
	if entry["box"] != null:
		_fill(entry)
	_refresh_done()
	return result


## Whether every drop has been rolled.
func all_rolled() -> bool:
	for entry in _shown:
		if (entry["result"] as Dictionary).is_empty():
			return false
	return true


func _refresh_done() -> void:
	_done.disabled = not all_rolled()
	_done.text = "Continue" if all_rolled() else "Roll on every piece to continue"


func _fill(entry: Dictionary) -> void:
	var box: VBoxContainer = entry["box"]
	for child in box.get_children():
		child.queue_free()
	box.custom_minimum_size = Vector2(320, 0)
	var item: Dictionary = entry["item"]
	box.add_child(ItemCard.new(item, run.player))
	var result: Dictionary = entry["result"]
	if result.is_empty():
		var buttons := HBoxContainer.new()
		var index := _shown.find(entry)
		for choice in CHOICES:
			var b := Button.new()
			b.text = choice.capitalize()
			b.custom_minimum_size = Vector2(100, 36)
			b.pressed.connect(func() -> void: choose(index, choice))
			buttons.add_child(b)
		box.add_child(buttons)
		# What each teammate will roll, and why: the comparison against them.
		for mate in run.teammates:
			var p := run.teammate_progress(mate)
			var c := Loot.choice_for(p, item)
			box.add_child(_line("%s: %s" % [str(mate["name"]), Loot.reason_for(p, item, c)], MUTED))
		return
	var winner := str(result["winner"])
	box.add_child(_line(("%s wins it" % str(result["winner_name"])) if winner != "" else "Nobody wanted it",
		ACCENT if winner == RunState.PLAYER_ID else WON))
	var rolls: Array = (result["rolls"] as Array).duplicate()
	rolls.sort_custom(func(a, b): return _rank(a) > _rank(b))
	for r in rolls:
		box.add_child(_line(Loot.line(r), WON if str(r["id"]) == winner else MUTED))


## Need rolls above greed rolls above passes.
static func _rank(r: Dictionary) -> int:
	var base := {Loot.NEED: 200, Loot.GREED: 100, Loot.PASS: 0}
	return int(base.get(str(r["choice"]), 0)) + int(r["roll"])


func _line(text: String, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(320, 0)
	return l
