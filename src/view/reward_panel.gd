class_name RewardPanel
extends PanelContainer
## After a Mission or Elite: pick one of the offered rewards (spec 002).
## Each button names the reward and says why it suits the agent.

signal picked(index: int)

const ACCENT := Color("ffd23f")

var offers: Array
var elite: bool


func _init(the_offers: Array, after_elite: bool = false) -> void:
	offers = the_offers
	elite = after_elite
	name = "RewardPanel"


func _ready() -> void:
	custom_minimum_size = Vector2(1500, 0)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	add_child(column)
	var heading := Label.new()
	heading.text = "Elite reward: take one of four" if elite else "Reward: take one"
	heading.add_theme_font_size_override("font_size", 40)
	heading.add_theme_color_override("font_color", ACCENT)
	column.add_child(heading)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	column.add_child(row)
	for i in offers.size():
		var b := Button.new()
		b.text = "%s\n\n%s" % [Rewards.title(offers[i]), str(offers[i]["reason"])]
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(340 if offers.size() > 3 else 460, 200)
		b.add_theme_font_size_override("font_size", 20)
		b.pressed.connect(func() -> void: picked.emit(i))
		row.add_child(b)
