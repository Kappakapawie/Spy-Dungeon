class_name ComicPortrait
extends Control
## An agent's comic-panel portrait for the briefing and death screens: a
## halftone burst, a silhouette that varies with the codename, the class badge
## and a caption box. A portrait texture on the class's UnitLook replaces the
## drawn figure.

const INK := Color("0b0b0e")
const PAPER := Color("f4ecd8")
const PANEL_SIZE := Vector2(320, 400)

var class_id := ""
var codename := ""
var accent := Color("ffd23f")
## Greys the panel out (for the death screen).
var fallen := false


func _init(p_class_id: String = "", p_codename: String = "", p_accent: Color = Color("ffd23f"), p_fallen: bool = false) -> void:
	class_id = p_class_id
	codename = p_codename
	accent = p_accent
	fallen = p_fallen
	custom_minimum_size = PANEL_SIZE + Vector2(12, 12)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var panel := Rect2(Vector2.ZERO, PANEL_SIZE)
	var back := accent if not fallen else Color("5a5a62")
	draw_rect(Rect2(panel.position + Vector2(10, 10), panel.size), INK)
	draw_rect(panel, back)
	_draw_burst(panel, back)
	_draw_dots(panel, back)
	var look := UnitLook.for_key(class_id)
	if look.portrait != null:
		draw_texture_rect(look.portrait, panel.grow(-6.0), false)
	else:
		_draw_figure(panel)
		_draw_badge(panel, look)
	draw_rect(panel, INK, false, 6.0)
	_draw_caption(panel)


## Rays from behind the figure's head.
func _draw_burst(panel: Rect2, back: Color) -> void:
	var center := panel.position + Vector2(panel.size.x * 0.5, panel.size.y * 0.36)
	var ray := back.lightened(0.25)
	for i in 18:
		if i % 2 == 1:
			continue
		var a := TAU * i / 18.0
		var b := TAU * (i + 1) / 18.0
		var pts := PackedVector2Array([center, center + Vector2.from_angle(a) * 600.0, center + Vector2.from_angle(b) * 600.0])
		draw_colored_polygon(_clip_to(panel, pts), ray)


func _clip_to(panel: Rect2, pts: PackedVector2Array) -> PackedVector2Array:
	var box := PackedVector2Array([panel.position, Vector2(panel.end.x, panel.position.y), panel.end, Vector2(panel.position.x, panel.end.y)])
	var clipped := Geometry2D.intersect_polygons(pts, box)
	return clipped[0] if not clipped.is_empty() else PackedVector2Array()


## Halftone dots that grow toward the bottom of the panel.
func _draw_dots(panel: Rect2, back: Color) -> void:
	var dot := back.darkened(0.3)
	var step := 12.0
	var y := panel.position.y + step / 2.0
	var row := 0
	while y < panel.end.y:
		var x := panel.position.x + step / 2.0 + (step / 2.0 if row % 2 == 1 else 0.0)
		var r := lerpf(0.6, 4.2, (y - panel.position.y) / panel.size.y)
		while x < panel.end.x:
			draw_circle(Vector2(x, y), r, dot)
			x += step
		y += step * 0.87
		row += 1


## A trench-coated silhouette; the hat and collar come from the codename.
func _draw_figure(panel: Rect2) -> void:
	var h := hash(codename + class_id)
	var cx := panel.position.x + panel.size.x * 0.5
	var head := Vector2(cx, panel.position.y + panel.size.y * 0.38)
	var rim := PAPER if not fallen else Color("9a9aa0")
	# Coat and shoulders.
	var coat := PackedVector2Array([
		Vector2(cx - 120, panel.end.y), Vector2(cx - 105, head.y + 95), Vector2(cx - 40, head.y + 60),
		Vector2(cx + 40, head.y + 60), Vector2(cx + 105, head.y + 95), Vector2(cx + 120, panel.end.y)])
	draw_colored_polygon(_clip_to(panel, coat), INK)
	# Collar: up or down.
	if h % 2 == 0:
		draw_colored_polygon(PackedVector2Array([Vector2(cx - 48, head.y + 58), Vector2(cx - 20, head.y + 30), Vector2(cx - 8, head.y + 95)]), rim.darkened(0.55))
		draw_colored_polygon(PackedVector2Array([Vector2(cx + 48, head.y + 58), Vector2(cx + 20, head.y + 30), Vector2(cx + 8, head.y + 95)]), rim.darkened(0.55))
	else:
		draw_line(Vector2(cx, head.y + 62), Vector2(cx - 30, head.y + 120), rim.darkened(0.5), 4.0)
		draw_line(Vector2(cx, head.y + 62), Vector2(cx + 30, head.y + 120), rim.darkened(0.5), 4.0)
	# Neck and head, with a rim light on one side.
	draw_rect(Rect2(head + Vector2(-18, 20), Vector2(36, 45)), INK)
	draw_circle(head, 46.0, INK)
	draw_arc(head, 43.0, -PI * 0.35, PI * 0.35, 16, rim, 4.0)
	# Hat: fedora, beret or none.
	match h % 3:
		0:
			draw_rect(Rect2(head + Vector2(-72, -30), Vector2(144, 14)), INK)
			draw_colored_polygon(PackedVector2Array([head + Vector2(-44, -28), head + Vector2(-36, -78), head + Vector2(36, -78), head + Vector2(44, -28)]), INK)
			draw_rect(Rect2(head + Vector2(-44, -40), Vector2(88, 9)), rim.darkened(0.5))
		1:
			draw_colored_polygon(PackedVector2Array([head + Vector2(-56, -18), head + Vector2(-30, -58), head + Vector2(40, -54), head + Vector2(58, -24)]), INK)
	# Eyes in shadow: one glint.
	draw_line(head + Vector2(8, -4), head + Vector2(24, -6), rim, 3.0)


func _draw_badge(panel: Rect2, look: UnitLook) -> void:
	var at := panel.position + Vector2(panel.size.x * 0.5 + 62, panel.size.y * 0.78)
	var outline := look.outline(20.0)
	var ink := PackedVector2Array()
	var body := PackedVector2Array()
	for p in outline:
		ink.append(at + p * 1.25)
		body.append(at + p)
	draw_colored_polygon(ink, INK)
	draw_colored_polygon(body, accent if not fallen else Color("8a8a90"))
	if look.glyph != "":
		var font := ThemeDB.fallback_font
		var w := font.get_string_size(look.glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		draw_string(font, at + Vector2(-w / 2.0, 5.0), look.glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, INK)


func _draw_caption(panel: Rect2) -> void:
	var font := ThemeDB.fallback_font
	var text := ("AGENT " + codename).to_upper()
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	var box := Rect2(panel.position + Vector2(-8, 14), Vector2(w + 28, 38))
	draw_rect(Rect2(box.position + Vector2(5, 5), box.size), INK)
	draw_rect(box, PAPER)
	draw_rect(box, INK, false, 3.0)
	draw_string(font, box.position + Vector2(14, 27), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, INK)
