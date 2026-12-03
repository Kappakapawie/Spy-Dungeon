@tool
class_name UnitLook
extends Resource
## How one class, boss or enemy type is drawn. Edit the .tres files in
## res://art/looks/ in the Godot editor: give one a texture to replace the
## drawn silhouette with a sprite. Nothing here touches the game rules.

enum Shape { ROUND, SQUARE, DIAMOND, HEXAGON, TRIANGLE, STAR }

const ART_DIR := "res://art/looks/"

@export var key := "default"
## Silhouette drawn when there's no texture.
@export var shape: Shape = Shape.ROUND
## One or two letters drawn on the token, so the class reads without colour.
@export var glyph := ""
## Size relative to a normal agent.
@export_range(0.5, 3.0) var scale := 1.0
## Optional sprite drawn instead of the silhouette, centred on the unit.
@export var texture: Texture2D
## Optional portrait for the briefing and death screens, instead of the
## drawn silhouette.
@export var portrait: Texture2D

static var _cache: Dictionary = {}


static func for_key(id: String) -> UnitLook:
	if _cache.has(id):
		return _cache[id]
	var path := ART_DIR + id + ".tres"
	var look: UnitLook = null
	if id != "" and ResourceLoader.exists(path):
		look = load(path) as UnitLook
	if look == null:
		look = load(ART_DIR + "default.tres") as UnitLook
	_cache[id] = look
	return look


## Agents are drawn by class; enemies by id without the slot number
## ("bruiser_2" is a bruiser), so every pack member of a kind looks alike.
static func key_for_enemy(unit_id: String) -> String:
	var parts := unit_id.split("_")
	if parts.size() > 1 and parts[parts.size() - 1].is_valid_int():
		parts.remove_at(parts.size() - 1)
	return "_".join(parts)


## Silhouette points around the origin, for a unit of the given radius.
func outline(radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	match shape:
		Shape.SQUARE:
			for a in [0.25, 0.75, 1.25, 1.75]:
				points.append(Vector2.from_angle(PI * a) * radius * 1.25)
		Shape.DIAMOND:
			for a in [0.0, 0.5, 1.0, 1.5]:
				points.append(Vector2.from_angle(PI * a) * radius * 1.3)
		Shape.HEXAGON:
			for i in 6:
				points.append(Vector2.from_angle(TAU * i / 6.0) * radius * 1.12)
		Shape.TRIANGLE:
			for i in 3:
				points.append(Vector2.from_angle(TAU * i / 3.0 - PI / 2.0) * radius * 1.4)
		Shape.STAR:
			for i in 10:
				var r := radius * (1.35 if i % 2 == 0 else 0.7)
				points.append(Vector2.from_angle(TAU * i / 10.0 - PI / 2.0) * r)
		_:
			for i in 24:
				points.append(Vector2.from_angle(TAU * i / 24.0) * radius)
	return points
