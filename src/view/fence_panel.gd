class_name FencePanel
extends PanelContainer
## The Fence: buy gear with credits from fights, sell what you don't wear,
## and put on what you bought.

signal finished

const ACCENT := Color("ffd23f")
const BETTER := Color("7fd17f")
const WORSE := Color("ff6b5b")

var run: RunState
var _box: VBoxContainer


func _init(the_run: RunState) -> void:
	run = the_run
	name = "FencePanel"


func _ready() -> void:
	custom_minimum_size = Vector2(1500, 0)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 10)
	add_child(_box)
	refresh()


func refresh() -> void:
	for child in _box.get_children():
		child.queue_free()
	_box.add_child(_label("The Fence  ·  %d credits  ·  consumables %d/%d" % [run.credits,
		run.player.consumables.size(), run.player.consumable_slots], 36, ACCENT))
	_box.add_child(_label("For sale", 24, ACCENT))
	if run.fence_stock.is_empty():
		_box.add_child(_label("Sold out.", 18, Color.WHITE))
	for item in run.fence_stock:
		var row := _item_row(item)
		var buy := Button.new()
		buy.text = "Buy  %d" % Fence.price(item)
		buy.custom_minimum_size = Vector2(160, 36)
		buy.disabled = run.credits < Fence.price(item) or (Fence.is_consumable(item)
			and run.player.consumables.size() >= run.player.consumable_slots)
		buy.pressed.connect(func() -> void:
			run.buy(str(item["id"]))
			refresh())
		row.add_child(buy)
		_box.add_child(row)
	_box.add_child(_label("Your bag", 24, ACCENT))
	if run.player.bag.is_empty():
		_box.add_child(_label("Nothing spare.", 18, Color.WHITE))
	for item in run.player.bag:
		var row := _item_row(item)
		var wear := Button.new()
		wear.text = "Wear"
		wear.custom_minimum_size = Vector2(110, 36)
		wear.pressed.connect(func() -> void:
			run.player.equip(str(item["id"]))
			refresh())
		row.add_child(wear)
		var sell := Button.new()
		sell.text = "Sell  %d" % Fence.sell_price(item)
		sell.custom_minimum_size = Vector2(140, 36)
		sell.pressed.connect(func() -> void:
			run.sell(str(item["id"]))
			refresh())
		row.add_child(sell)
		_box.add_child(row)
	var done := Button.new()
	done.text = "Back to the map"
	done.custom_minimum_size = Vector2(240, 44)
	done.pressed.connect(func() -> void: finished.emit())
	_box.add_child(done)


func _item_row(item: Dictionary) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	if Fence.is_consumable(item):
		var c := _label(Fence.describe(item), 18, Color.WHITE)
		c.custom_minimum_size = Vector2(1050, 0)
		row.add_child(c)
		return row
	var score := run.player.upgrade_score(item)
	var verdict := "upgrade" if score > 0.0 else "not better"
	if item.has("trick"):
		var why := Tricks.reason(item["trick"], run.player)
		if why != "":
			verdict += "; trick " + why
	var l := _label("%s  (%s)" % [Items.describe(item), verdict], 18, BETTER if score > 0.0 else WORSE)
	l.custom_minimum_size = Vector2(1050, 0)
	row.add_child(l)
	return row


func _label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(1400, 0)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l
