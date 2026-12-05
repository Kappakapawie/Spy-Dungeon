class_name ScreenHeader
extends Control
## A choice screen's header (spec 005), in the comic style: a caption box
## saying what the screen is ("Level 4: pick a talent") over a strip saying
## why it came up now.

const INK := Color("0b0b0e")
const PAPER := Color("f4ecd8")
const ACCENT := Color("ffd23f")
const TITLE_SIZE := 38
const WHY_SIZE := 20

var title := ""
var why := ""
var _font: Font


func _init(the_title: String, the_why: String, width: float = 1400.0) -> void:
	_font = ThemeDB.fallback_font
	custom_minimum_size = Vector2(width, 104)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	show_text(the_title, the_why)


func show_text(the_title: String, the_why: String) -> void:
	title = the_title
	why = the_why
	queue_redraw()


func _draw() -> void:
	var tw := _font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_SIZE).x
	var box := Rect2(Vector2(0, 0), Vector2(minf(tw + 44.0, size.x - 8.0), 58))
	draw_rect(Rect2(box.position + Vector2(6, 6), box.size), INK)
	draw_rect(box, ACCENT)
	draw_rect(box, INK, false, 4.0)
	draw_string(_font, box.position + Vector2(22, 43), title, HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 30.0, TITLE_SIZE, INK)
	var ww := _font.get_string_size(why, HORIZONTAL_ALIGNMENT_LEFT, -1, WHY_SIZE).x
	var strip := Rect2(Vector2(18, 64), Vector2(minf(ww + 28.0, size.x - 26.0), 34))
	draw_rect(Rect2(strip.position + Vector2(4, 4), strip.size), INK)
	draw_rect(strip, PAPER)
	draw_rect(strip, INK, false, 2.0)
	draw_string(_font, strip.position + Vector2(14, 24), why, HORIZONTAL_ALIGNMENT_LEFT, strip.size.x - 20.0, WHY_SIZE, INK)
