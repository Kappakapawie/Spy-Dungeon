class_name FencePanel
extends PanelContainer
## The Fence: buy gear with credits from fights, sell what you don't wear,
## and put on what you bought.

signal finished

const ACCENT := Color("ffd23f")

var run: RunState
var _box: VBoxContainer
var _header: ScreenHeader


func _init(the_run: RunState) -> void:
	run = the_run
	name = "FencePanel"


func _ready() -> void:
	custom_minimum_size = Vector2(1500, 0)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	add_child(column)
	_header = ScreenHeader.new("", "")
	column.add_child(_header)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 10)
	column.add_child(_box)
	refresh()


## What this screen is and why it came up (spec 005): {title, why}.
func header() -> Dictionary:
	return {"title": "The Fence: spend your credits", "why": "%d credits from your fights. Buy gear, sell what you don't wear, carry %d/%d consumables." % [
		run.credits, run.player.consumables.size(), run.player.consumable_slots]}


func refresh() -> void:
	for child in _box.get_children():
		child.queue_free()
	var h := header()
	_header.show_text(str(h["title"]), str(h["why"]))
	_box.add_child(_label("For sale", 24, ACCENT))
	if run.fence_stock.is_empty():
		_box.add_child(_label("Sold out.", 18, Color.WHITE))
	var stock := _flow()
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
		stock.add_child(row)
	_box.add_child(_label("Your bag", 24, ACCENT))
	if run.player.bag.is_empty():
		_box.add_child(_label("Nothing spare.", 18, Color.WHITE))
	var bag := _flow()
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
		bag.add_child(row)
	var done := Button.new()
	done.text = "Back to the map"
	done.custom_minimum_size = Vector2(240, 44)
	done.pressed.connect(func() -> void: finished.emit())
	_box.add_child(done)


func _flow() -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 16)
	flow.add_theme_constant_override("v_separation", 12)
	_box.add_child(flow)
	return flow


## An item as a card with its buttons underneath; consumables stay a line.
func _item_row(item: Dictionary) -> BoxContainer:
	if Fence.is_consumable(item):
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 12)
		var c := _label(Fence.describe(item), 18, Color.WHITE)
		c.custom_minimum_size = Vector2(620, 0)
		line.add_child(c)
		return line
	# The card, then the buttons the caller adds underneath.
	var card_column := VBoxContainer.new()
	card_column.add_child(ItemCard.new(item, run.player, _trick_reason(item)))
	return card_column


## Why an item's trick suits the agent, or "".
func _trick_reason(item: Dictionary) -> String:
	if not item.has("trick"):
		return ""
	var why := Tricks.reason(item["trick"], run.player)
	return "" if why == "" else "Trick " + why


func _label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(1400, 0)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l
