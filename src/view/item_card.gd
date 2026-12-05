class_name ItemCard
extends Button
## An item as a card (spec 005): name in its rarity's colour, slot, and
## whether it beats what the agent wears; the full stats and comparison are
## in the item tooltip on mouse-over.

const BETTER := Color("7fd17f")
const WORSE := Color("ff6b5b")
const CARD := Vector2(300, 92)

var item: Dictionary
var agent: AgentProgress


func _init(the_item: Dictionary, the_agent: AgentProgress, note: String = "") -> void:
	item = the_item
	agent = the_agent
	custom_minimum_size = CARD
	clip_text = true
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	add_theme_font_size_override("font_size", 17)
	var rarity := str(item.get("rarity", "standard"))
	add_theme_color_override("font_color", Items.RARITY_COLORS.get(rarity, Color.WHITE))
	add_theme_color_override("font_hover_color", Items.RARITY_COLORS.get(rarity, Color.WHITE).lightened(0.3))
	var verdict := ""
	if agent != null:
		var score := agent.upgrade_score(item)
		verdict = "  ·  upgrade" if score > 0.0 else "  ·  not better"
	text = "  %s\n  %s%s" % [str(item.get("name", "")), Items.SLOT_NAMES.get(str(item.get("slot", "")), ""), verdict]
	if note != "":
		text += "\n  " + note
		custom_minimum_size.y += 24
	# Non-empty so Godot asks for the custom tooltip.
	tooltip_text = Items.describe(item)


func _make_custom_tooltip(_for_text: String) -> Object:
	return ItemTooltip.make(item, agent)


func _draw() -> void:
	var colour: Color = Items.RARITY_COLORS.get(str(item.get("rarity", "standard")), Color.WHITE)
	draw_rect(Rect2(Vector2(0, 0), Vector2(6, size.y)), colour)
	if agent != null:
		var up := agent.upgrade_score(item) > 0.0
		draw_rect(Rect2(Vector2(size.x - 14, 8), Vector2(6, size.y - 16)), BETTER if up else WORSE)
