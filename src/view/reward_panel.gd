class_name RewardPanel
extends PanelContainer
## After a Mission or Elite: pick one of the offered rewards (spec 002).
## Each button names the reward and says why it suits the agent; gear shows
## as an item card with the comparison tooltip.

signal picked(index: int)

const ACCENT := Color("ffd23f")

var offers: Array
var elite: bool
## Whose gear a gear reward is compared against (may be null).
var agent: AgentProgress


func _init(the_offers: Array, after_elite: bool = false, the_agent: AgentProgress = null) -> void:
	offers = the_offers
	elite = after_elite
	agent = the_agent
	name = "RewardPanel"


func _ready() -> void:
	custom_minimum_size = Vector2(1500, 0)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	add_child(column)
	var h := header()
	column.add_child(ScreenHeader.new(str(h["title"]), str(h["why"])))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	column.add_child(row)
	for i in offers.size():
		if str(offers[i]["kind"]) == "gear":
			# Gear is a card with the item tooltip on mouse-over.
			var card := ItemCard.new(offers[i]["item"], agent, str(offers[i]["reason"]))
			card.custom_minimum_size = Vector2(340 if offers.size() > 3 else 460, 200)
			card.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			card.clip_text = false
			card.add_theme_font_size_override("font_size", 20)
			card.pressed.connect(func() -> void: picked.emit(i))
			row.add_child(card)
			continue
		var b := Button.new()
		b.text = "%s\n\n%s" % [Rewards.title(offers[i]), str(offers[i]["reason"])]
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(340 if offers.size() > 3 else 460, 200)
		b.add_theme_font_size_override("font_size", 20)
		b.pressed.connect(func() -> void: picked.emit(i))
		row.add_child(b)


## What this screen is and why it came up (spec 005): {title, why}.
func header() -> Dictionary:
	if elite:
		return {"title": "Elite down: pick a reward", "why": "You beat an Elite: four rewards on offer, take one."}
	return {"title": "Mission cleared: pick a reward", "why": "The Mission is done: take one reward before you move on."}
