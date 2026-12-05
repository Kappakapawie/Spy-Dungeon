class_name AfterActionPanel
extends PanelContainer
## Shown after every fight in a run: what each agent did, the key moments in
## plain words, and what happened next (experience, loot, revives, losses).

signal finished

const ACCENT := Color("ffd23f")
const GOOD := Color("7fd17f")
const BAD := Color("ff6b5b")
## Best-moment portraits are the briefing's comic panel at this size.
const PORTRAIT_SCALE := 0.36

var report: Dictionary
var player_id: String


func _init(fight_report: Dictionary, player: String) -> void:
	report = fight_report
	player_id = player


func _ready() -> void:
	custom_minimum_size = Vector2(1300, 0)
	# The panel style comes from the comic theme (art/theme/comic_theme.tres).
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	add_child(column)

	var won := int(report["outcome"]) == Encounter.Outcome.VICTORY
	var summary: Dictionary = report["summary"]
	var title := "After-action report  ·  %s, fight %d of %d" % [str(report["mission"]), int(report["fight"]), int(report["fights"])]
	column.add_child(_label(title, 28, ACCENT))
	var verdict := "Won in %s" % FightLog.timestamp(roundi(float(summary["seconds"]) * Encounter.TICKS_PER_SECOND)) if won else "Lost"
	column.add_child(_label(verdict, 20, GOOD if won else BAD))

	column.add_child(_label("Key moments", 22, ACCENT))
	var moments: Array = summary["key_moments"]
	if moments.is_empty():
		column.add_child(_label("A clean fight: nothing went wrong.", 18, Color.WHITE))
	for m in moments:
		column.add_child(_label("•  " + str(m), 18, Color.WHITE))

	var best: Dictionary = summary.get("best_moments", {})
	if not best.is_empty():
		column.add_child(_label("Best moments", 22, ACCENT))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 18)
		for id in best:
			row.add_child(_best_moment_card(str(id), best[id], summary["agents"].get(id, {})))
		column.add_child(row)

	column.add_child(_label("Agents", 22, ACCENT))
	var grid := GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 28)
	for header in ["Agent", "Damage", "Healing", "Taken", "Interrupts", "Purges", ""]:
		grid.add_child(_label(header, 16, Color(1, 1, 1, 0.6), false))
	var agents: Dictionary = summary["agents"]
	for id in agents:
		var a: Dictionary = agents[id]
		var color := ACCENT if id == player_id else Color.WHITE
		grid.add_child(_label(str(a["name"]), 17, color, false))
		grid.add_child(_label(str(roundi(float(a["damage"]))), 17, color, false))
		grid.add_child(_label(str(roundi(float(a["healing"]))), 17, color, false))
		grid.add_child(_label(str(roundi(float(a["taken"]))), 17, color, false))
		grid.add_child(_label(str(int(a["interrupts"])), 17, color, false))
		grid.add_child(_label(str(int(a["dispels"])), 17, color, false))
		grid.add_child(_label("went down" if bool(a["downed"]) else "", 17, BAD, false))
	column.add_child(grid)

	var rules: Array = report.get("rules", [])
	if not rules.is_empty():
		column.add_child(_label("Your rules", 22, ACCENT))
		for row in rules:
			column.add_child(_label("•  " + str(row["text"]), 18, Color.WHITE if int(row["fired"]) > 0 else Color(1, 1, 1, 0.5)))

	if won:
		var notes: Array[String] = []
		notes.append("+%d experience" % int(report["xp"]))
		notes.append("+%d credits" % int(report.get("credits", 0)))
		if int(report["levels"]) > 0:
			notes.append("LEVEL UP!")
		var loot: Array = report["loot"]
		if not loot.is_empty():
			notes.append("%d item%s found (sort them out at a Safehouse, the Fence or after the boss)" % [loot.size(), "" if loot.size() == 1 else "s"])
		for id in report["revived"]:
			notes.append("%s was revived while resting" % str(agents.get(id, {}).get("name", id)))
		for fallen_name in report["fallen"]:
			notes.append("%s was left behind and is gone for good" % str(fallen_name))
		if bool(report.get("node_complete", false)) and not bool(report["operation_complete"]):
			notes.append("NODE CLEARED")
		if bool(report["operation_complete"]):
			notes.append("OPERATION COMPLETE: Heat rises, enemies get tougher and loot gets better")
		column.add_child(_label("   ".join(notes), 18, GOOD))

	var done := Button.new()
	done.text = "Continue"
	done.custom_minimum_size = Vector2(220, 46)
	done.pressed.connect(func() -> void: finished.emit())
	column.add_child(done)


## A small comic panel of the agent and their best moment in words.
func _best_moment_card(id: String, moment: Dictionary, agent: Dictionary) -> Control:
	var card := VBoxContainer.new()
	card.custom_minimum_size = Vector2(240, 0)
	var frame := Control.new()
	frame.custom_minimum_size = (ComicPortrait.PANEL_SIZE + Vector2(12, 12)) * PORTRAIT_SCALE
	var portrait := ComicPortrait.new(str(agent.get("class", "")), str(agent.get("name", id)), ACCENT if id == player_id else Color.WHITE)
	portrait.scale = Vector2(PORTRAIT_SCALE, PORTRAIT_SCALE)
	frame.add_child(portrait)
	card.add_child(frame)
	var text := _label(str(moment["text"]), 16, ACCENT if id == player_id else Color.WHITE, false)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(240, 0)
	card.add_child(text)
	return card


func _label(text: String, font_size: int, color: Color, wrap: bool = true) -> Label:
	var l := Label.new()
	l.text = text
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(1250, 0)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l
