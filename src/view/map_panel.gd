class_name MapPanel
extends Control
## The operation map screen (spec 002): node types, the route so far, where
## the team is, and the nodes that can be chosen next. Rows run left to right
## and end at the boss.

signal node_chosen(node_id: String)

const ACCENT := Color("ffd23f")
const INK := Color("0e0f13")
const DIM := Color(1, 1, 1, 0.35)
const NODE_SIZE := Vector2(280, 96)
const COLUMN_GAP := 360.0
const ROW_GAP := 190.0
const ORIGIN := Vector2(60, 300)

const LABELS := {
	"mission": ["MISSION", "%d fights"],
	"elite": ["ELITE", "hunters · better loot"],
	"safehouse": ["SAFEHOUSE", "heal · revive · rules"],
	"fence": ["FENCE", "buy and sell gear"],
	"intel": ["INTEL", "reveal what's ahead"],
	"unknown": ["?", "unknown"],
}

var run: RunState
var _centres := {}


func _init(the_run: RunState) -> void:
	run = the_run
	name = "MapPanel"


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := run.op_map
	var choice_ids: Array = []
	for c in run.choices():
		choice_ids.append(c["id"])
	for r in m.rows.size():
		var row: Array = m.rows[r]
		for c in row.size():
			_add_node(row[c], _spot(r, c, row.size()), choice_ids)
	_add_node(m.boss, _spot(OperationMap.ROWS, 0, 1), choice_ids)
	queue_redraw()


func _spot(r: int, c: int, count: int) -> Vector2:
	return ORIGIN + Vector2(r * COLUMN_GAP, (c - (count - 1) / 2.0) * ROW_GAP + 260.0)


func _add_node(n: Dictionary, at: Vector2, choice_ids: Array) -> void:
	var b := Button.new()
	b.name = "Node_" + str(n["id"])
	b.position = at
	b.custom_minimum_size = NODE_SIZE
	b.size = NODE_SIZE
	b.text = _text(n)
	b.add_theme_font_size_override("font_size", 20)
	var open := choice_ids.has(n["id"])
	b.disabled = not open
	var visited := run.op_map.route.has(n["id"])
	if open:
		b.add_theme_color_override("font_color", ACCENT)
		b.pressed.connect(func() -> void: node_chosen.emit(str(n["id"])))
	elif visited:
		b.add_theme_color_override("font_disabled_color", Color.WHITE)
	if str(n["id"]) == position_id():
		b.text += "\n▲ YOU ARE HERE"
		b.add_theme_color_override("font_disabled_color", ACCENT)
	_centres[n["id"]] = at + NODE_SIZE / 2.0
	add_child(b)


func _text(n: Dictionary) -> String:
	var shown := run.op_map.shown_type(n)
	if n["type"] == "boss":
		if shown == "unknown":
			return "BOSS\nidentity unknown"
		var names: PackedStringArray = []
		for b in Missions.lair(run.op_map.lair_index)["bosses"]:
			names.append(str(Bosses.names().get(b, b)))
		return "BOSS\n" + " + ".join(names)
	var label: Array = LABELS.get(shown, LABELS["unknown"])
	var detail := str(label[1])
	if shown == "mission":
		detail = detail % int(n["fights"])
	elif shown == "elite" and run.hunters_file() != "":
		detail += "\nthey've read the file on " + run.agent_name(run.hunters_file())
	return "%s\n%s" % [label[0], detail]


func _draw() -> void:
	var m := run.op_map
	var walked := {}
	for i in m.route.size() - 1:
		walked[str(m.route[i]) + ">" + str(m.route[i + 1])] = true
	for r in m.rows.size():
		for n in m.rows[r]:
			var targets: Array = []
			if r == m.rows.size() - 1:
				targets.append(m.boss)
			else:
				for c in n["next"]:
					targets.append(m.rows[r + 1][int(c)])
			for t in targets:
				var on_route: bool = walked.has(str(n["id"]) + ">" + str(t["id"]))
				var from: Vector2 = _centres[n["id"]] + Vector2(NODE_SIZE.x / 2.0, 0)
				var to: Vector2 = _centres[t["id"]] - Vector2(NODE_SIZE.x / 2.0, 0)
				draw_line(from, to, ACCENT if on_route else DIM, 6.0 if on_route else 3.0, true)


## Node ids on the route so far.
func route_ids() -> Array:
	return run.op_map.route.duplicate()


## Where the team is ("" before the first choice).
func position_id() -> String:
	return str(run.op_map.position().get("id", ""))
