class_name ItemTooltip
extends PanelContainer
## The one item tooltip (spec 005), shown on mouse-over wherever an item
## appears: its stats and trick, then the change against what the agent wears
## in that slot, gains in green and losses in red ("empty slot" when nothing).

const BETTER := Color("7fd17f")
const WORSE := Color("ff6b5b")
const PLAIN := Color("f4ecd8")
const MUTED := Color(1, 1, 1, 0.6)
const ACCENT := Color("ffd23f")


## The tooltip for an item, compared against what this agent wears.
static func make(item: Dictionary, agent: AgentProgress) -> ItemTooltip:
	var tip := ItemTooltip.new()
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	tip.add_child(column)
	for line in lines(item, agent):
		var l := Label.new()
		l.text = str(line[0])
		l.add_theme_color_override("font_color", line[1])
		l.add_theme_font_size_override("font_size", int(line[2]))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(380, 0)
		column.add_child(l)
	return tip


## The tooltip as plain text, one line each.
static func text_for(item: Dictionary, agent: AgentProgress) -> String:
	var texts: PackedStringArray = []
	for line in lines(item, agent):
		texts.append(str(line[0]))
	return "\n".join(texts)


## [text, colour, font size] per line.
static func lines(item: Dictionary, agent: AgentProgress) -> Array:
	var out: Array = []
	var slot := str(item.get("slot", ""))
	out.append([str(item.get("name", "")), Items.RARITY_COLORS.get(item.get("rarity", "standard"), PLAIN), 22])
	out.append(["%s %s  ·  item level %d" % [Items.RARITY_NAMES.get(item.get("rarity", "standard"), ""),
		Items.SLOT_NAMES.get(slot, slot), int(item.get("item_level", 0))], MUTED, 15])
	var worn: Dictionary = agent.equipped.get(slot, {}) if agent != null else {}
	var cmp := Items.compare(item, worn)
	for line in cmp["lines"]:
		if int(line["value"]) > 0:
			var stat := str(line["stat"])
			out.append([("%d %s" if stat == "weapon_damage" else "+%d %s") % [int(line["value"]), Items.stat_name(stat)], PLAIN, 18])
	if cmp["trick"] != "":
		out.append(["Trick: " + str(cmp["trick"]), ACCENT, 17])
	if agent == null:
		return out
	if cmp["empty"]:
		out.append(["Against an empty slot: all gain", BETTER, 16])
	else:
		out.append(["Against your " + str(worn.get("name", "")), MUTED, 16])
	for line in cmp["lines"]:
		var change := int(line["change"])
		if change != 0:
			out.append(["%+d %s" % [change, Items.stat_name(str(line["stat"]))], BETTER if change > 0 else WORSE, 18])
	if cmp["worn_trick"] != "" and cmp["worn_trick"] != cmp["trick"]:
		out.append(["Loses trick: " + str(cmp["worn_trick"]), WORSE, 16])
	return out
