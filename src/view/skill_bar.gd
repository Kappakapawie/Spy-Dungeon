class_name SkillBar
extends Control
## The player's slotted skills as an action bar of icons (spec 005, ticket 02).
## One control, two places: between fights it is editable (known skills sit
## beside the bar; drag one onto a slot to slot it, a new skill on a full bar
## replaces the one it lands on, drag one off to unslot it); in the fight it
## shows what the agent does (an icon flashes when used, its cooldown sweeps
## back, and the rule that fired it shows over the bar).
##
## Icons are placeholders until the creator draws them: a symbol and a colour
## per skill, signature skills framed in gold. Reads the fight; never changes it.

signal changed

const SLOT := 64.0
const GAP := 8.0
const TRAY_GAP := 48.0
## Room above the slots for the rule (in the fight) or the labels (between fights).
const HEAD := 36.0
const FLASH_SECONDS := 0.45
const RULE_SECONDS := 1.6
const INK := Color("0b0b0e")
const PAPER := Color("f4ecd8")
const GOLD := Color("ffd23f")
const EMPTY := Color("15171d")
## Placeholder icon colours by what a skill does.
const KIND_COLORS := {
	"damage": Color("d9603b"), "control": Color("4a8fe0"), "healing": Color("4fbf6a"),
	"poison": Color("9b6fd6"), "buff": Color("3fb0a8"), "debuff": Color("e0a33b"), "trick": Color("8f7fd1"),
}

var progress: AgentProgress
var editable := false

var _unit: SimUnit
var _flash: Dictionary = {}  # skill id -> seconds left
var _rule := ""
var _rule_skill := ""
var _rule_left := 0.0
var _dragging := ""
var _font: Font


func _init(agent_progress: AgentProgress, can_edit: bool) -> void:
	progress = agent_progress
	editable = can_edit
	mouse_filter = Control.MOUSE_FILTER_STOP if editable else Control.MOUSE_FILTER_PASS
	_font = ThemeDB.fallback_font
	_fit()


# --- The bar's contents -------------------------------------------------------

## Skill ids on the bar, in order.
func slots() -> Array:
	return progress.slotted.duplicate()


## Known skills not on the bar, which sit beside it between fights.
func tray() -> Array:
	return progress.known_skills().filter(func(id): return not progress.slotted.has(id))


## Drops a known skill on a slot of the bar.
func drop_on_slot(skill_id: String, index: int) -> bool:
	var ok := progress.slot_at(skill_id, index)
	if ok:
		_changed()
	return ok


## Drags a skill off the bar. The agent keeps at least one.
func drop_off(skill_id: String) -> bool:
	var ok := progress.set_slotted(skill_id, false)
	if ok:
		_changed()
	return ok


# --- In the fight -------------------------------------------------------------

## The agent whose cooldowns the bar shows.
func watch(unit: SimUnit) -> void:
	_unit = unit


## Reads one fight event: the player's skill use and the rule that fired it.
func feed(e: Dictionary, player_id: String) -> void:
	if str(e.get("source", "")) != player_id:
		return
	match str(e["type"]):
		"ability_used":
			_flash[str(e["ability"])] = FLASH_SECONDS
			queue_redraw()
		"rule_fired":
			_rule = "Rule %d: %s" % [int(e["rule"]) + 1, str(e.get("label", ""))]
			_rule_skill = str(e.get("ability", ""))
			_rule_left = RULE_SECONDS
			queue_redraw()


## Real seconds passing: flashes and the rule fade.
func advance(delta: float) -> void:
	for id in _flash.keys():
		_flash[id] = maxf(0.0, float(_flash[id]) - delta)
	_rule_left = maxf(0.0, _rule_left - delta)
	queue_redraw()


## What the bar shows for a skill: {used (lit up now), cooldown (0..1 left)}.
func state(skill_id: String, unit: SimUnit = null) -> Dictionary:
	return {"used": float(_flash.get(skill_id, 0.0)) > 0.0, "cooldown": _cooldown(skill_id, unit if unit != null else _unit)}


## The rule showing over the bar now, or "".
func rule() -> String:
	return _rule if _rule_left > 0.0 else ""


# --- Icons and tooltips -------------------------------------------------------

## A skill's placeholder icon: {symbol, color, signature, name}.
static func icon(class_id: String, skill_id: String) -> Dictionary:
	var skill: Dictionary = ClassKits.kit(class_id).get("skills", {}).get(skill_id, {})
	var name := str(skill.get("name", skill_id))
	var words := name.split(" ", false)
	var symbol := name.left(2) if words.size() < 2 else str(words[0]).left(1) + str(words[1]).left(1)
	var signature := bool(skill.get("signature", false))
	for role in ClassKits.roles(class_id):
		signature = signature or ClassKits.signatures(class_id, str(role)).has(skill_id)
	return {"symbol": symbol.to_upper() if words.size() >= 2 else symbol, "name": name, "signature": signature,
		"color": KIND_COLORS[_kind_of(skill)]}


## What a skill does, for its icon's colour: damage, control, healing,
## poison, buff, debuff or trick.
static func _kind_of(skill: Dictionary) -> String:
	var effect := str(skill.get("effect", "damage"))
	var applied := str(skill.get("apply", {}).get("kind", ""))
	var on_us := str(skill.get("target", "")) in ["self", "ally", "tank"] or bool(skill.get("apply_to_self", false))
	if effect in ["interrupt", "taunt"] or applied in ["stun", "incapacitate"]:
		return "control"
	if effect in ["heal", "revive", "dispel"] or applied in ["hot", "absorb", "revive_on_down"]:
		return "healing"
	if applied == "dot":
		return "poison"
	if applied in ["damage_done", "damage_taken"]:
		return "buff" if on_us else "debuff"
	if effect == "damage":
		return "damage"
	return "trick"


## What a skill does, its cooldown and the openings it sets or cashes in.
static func tooltip(class_id: String, skill_id: String) -> String:
	var skill: Dictionary = ClassKits.kit(class_id).get("skills", {}).get(skill_id, {})
	var lines: Array[String] = [str(skill.get("name", skill_id))]
	if icon(class_id, skill_id)["signature"]:
		lines[0] += "  (signature)"
	lines.append(str(skill.get("description", "")))
	var facts: Array[String] = []
	if float(skill.get("cooldown", 0.0)) > 0.0:
		facts.append("%s s cooldown" % _number(skill["cooldown"]))
	if float(skill.get("cast", 0.0)) > 0.0:
		facts.append("%s s cast" % _number(skill["cast"]))
	if float(skill.get("cost", 0.0)) > 0.0:
		facts.append("costs %s" % _number(skill["cost"]))
	if not facts.is_empty():
		lines.append(" · ".join(facts))
	return "\n".join(lines)


static func _number(v: Variant) -> String:
	return ("%.1f" % float(v)).trim_suffix(".0")


# --- Layout, drawing and dragging ----------------------------------------------

func _bar_width() -> float:
	return AgentBuilder.MAX_SLOTTED * (SLOT + GAP) - GAP


func _slot_rect(i: int) -> Rect2:
	return Rect2(Vector2(i * (SLOT + GAP), HEAD), Vector2(SLOT, SLOT))


func _tray_rect(j: int) -> Rect2:
	return Rect2(Vector2(_bar_width() + TRAY_GAP + j * (SLOT + GAP), HEAD), Vector2(SLOT, SLOT))


func _fit() -> void:
	var w := _bar_width()
	if editable:
		w += TRAY_GAP + maxf(4.0, progress.known_skills().size() - 1.0) * (SLOT + GAP)
	custom_minimum_size = Vector2(w, HEAD + SLOT + 6.0)
	size = custom_minimum_size


func _changed() -> void:
	_fit()
	queue_redraw()
	changed.emit()


## The skill under a point and whether it's on the bar: [id, on_bar, index].
func _at(point: Vector2) -> Array:
	for i in AgentBuilder.MAX_SLOTTED:
		if _slot_rect(i).has_point(point):
			return [str(progress.slotted[i]) if i < progress.slotted.size() else "", true, i]
	var spare := tray()
	for j in spare.size():
		if _tray_rect(j).has_point(point):
			return [str(spare[j]), false, j]
	return ["", false, -1]


func _get_tooltip(at_position: Vector2) -> String:
	var id := str(_at(at_position)[0])
	return "" if id == "" else tooltip(progress.class_id, id)


func _get_drag_data(at_position: Vector2) -> Variant:
	if not editable:
		return null
	var hit := _at(at_position)
	if str(hit[0]) == "":
		return null
	_dragging = str(hit[0]) if bool(hit[1]) else ""
	set_drag_preview(_icon_control(str(hit[0])))
	return {"skill": str(hit[0]), "from_bar": bool(hit[1])}


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return editable and data is Dictionary and (data as Dictionary).has("skill")


func _drop_data(at_position: Vector2, data: Variant) -> void:
	var id := str(data["skill"])
	_dragging = ""
	if at_position.x < _bar_width() + TRAY_GAP * 0.5:
		var index := clampi(int(at_position.x / (SLOT + GAP)), 0, AgentBuilder.MAX_SLOTTED - 1)
		drop_on_slot(id, index)
	elif bool(data["from_bar"]):
		drop_off(id)


func _notification(what: int) -> void:
	# Dragged off the bar and let go anywhere else: unslotted.
	if what == NOTIFICATION_DRAG_END and _dragging != "":
		if not get_viewport().gui_is_drag_successful():
			drop_off(_dragging)
		_dragging = ""


func _icon_control(skill_id: String) -> Control:
	var c := Control.new()
	c.size = Vector2(SLOT, SLOT)
	c.draw.connect(func() -> void: _draw_icon(c, Rect2(Vector2.ZERO, c.size), skill_id, 0.0, 0.0))
	return c


func _draw() -> void:
	if editable:
		draw_string(_font, Vector2(0, 24), "Skill bar: drag skills on and off", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, PAPER)
		if not tray().is_empty():
			draw_string(_font, Vector2(_bar_width() + TRAY_GAP, 24), "Known skills", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(PAPER, 0.7))
	for i in AgentBuilder.MAX_SLOTTED:
		var rect := _slot_rect(i)
		if i >= progress.slotted.size():
			draw_rect(Rect2(rect.position + Vector2(4, 4), rect.size), INK)
			draw_rect(rect, EMPTY)
			draw_rect(rect, Color(PAPER, 0.3), false, 2.0)
			continue
		var id := str(progress.slotted[i])
		var s := state(id)
		_draw_icon(self, rect, id, float(_flash.get(id, 0.0)) / FLASH_SECONDS, float(s["cooldown"]))
	var spare := tray()
	if editable:
		for j in spare.size():
			_draw_icon(self, _tray_rect(j), str(spare[j]), 0.0, 0.0, true)
	var line := rule()
	if line != "":
		var w := _font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 20.0
		var i := progress.slotted.find(_rule_skill)
		var centre := _slot_rect(i).get_center().x if i >= 0 else _bar_width() * 0.5
		var box := Rect2(Vector2(clampf(centre - w * 0.5, 0.0, _bar_width() - w), 2), Vector2(w, 28))
		draw_rect(Rect2(box.position + Vector2(3, 3), box.size), INK)
		draw_rect(box, PAPER)
		draw_rect(box, INK, false, 2.0)
		draw_string(_font, box.position + Vector2(10, 20), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, INK)


## One icon: colour and symbol, gold frame for a signature, a white flash
## when used and a dark sweep for the cooldown left.
func _draw_icon(canvas: CanvasItem, rect: Rect2, skill_id: String, flash: float, cooldown: float, dim := false) -> void:
	var look := icon(progress.class_id, skill_id)
	var fill: Color = look["color"]
	if dim:
		fill = fill.darkened(0.35)
	canvas.draw_rect(Rect2(rect.position + Vector2(4, 4), rect.size), INK)
	canvas.draw_rect(rect, fill.lerp(Color.WHITE, 0.6 * flash))
	var font_size := 26
	var sym := str(look["symbol"])
	var text_w := _font.get_string_size(sym, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	canvas.draw_string_outline(_font, rect.position + Vector2((rect.size.x - text_w) * 0.5, rect.size.y * 0.5 + 9), sym, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 6, INK)
	canvas.draw_string(_font, rect.position + Vector2((rect.size.x - text_w) * 0.5, rect.size.y * 0.5 + 9), sym, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, PAPER)
	if cooldown > 0.0:
		canvas.draw_colored_polygon(_sweep(rect, cooldown), Color(INK, 0.65))
	if bool(look["signature"]):
		canvas.draw_rect(rect, GOLD, false, 4.0)
		canvas.draw_rect(rect.grow(-6.0), Color(GOLD, 0.7), false, 1.5)
	else:
		canvas.draw_rect(rect, INK, false, 3.0)
	if flash > 0.0:
		canvas.draw_rect(rect.grow(3.0), Color(Color.WHITE, flash), false, 3.0)


## The part of an icon still cooling down: a pie from twelve o'clock,
## clockwise, shrinking as the cooldown runs out.
static func _sweep(rect: Rect2, left: float) -> PackedVector2Array:
	var c := rect.get_center()
	var r := rect.size.length()
	var points := PackedVector2Array([c])
	var steps := maxi(2, ceili(left * 48.0))
	var start := -PI * 0.5 + TAU * (1.0 - left)
	for k in steps + 1:
		var a := start + TAU * left * float(k) / steps
		var p := c + Vector2(cos(a), sin(a)) * r
		points.append(Vector2(clampf(p.x, rect.position.x, rect.end.x), clampf(p.y, rect.position.y, rect.end.y)))
	return points


func _cooldown(skill_id: String, unit: SimUnit) -> float:
	if unit == null:
		return 0.0
	var ab := unit.ability(skill_id)
	if ab == null or ab.cooldown <= 0.0:
		return 0.0
	return clampf(float(unit.cooldown_ticks.get(skill_id, 0)) / (ab.cooldown * Encounter.TICKS_PER_SECOND), 0.0, 1.0)
