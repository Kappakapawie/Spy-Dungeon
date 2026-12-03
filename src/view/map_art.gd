@tool
class_name MapArt
extends Resource
## How one map looks: a 60/30/10 palette and a floor. Edit the .tres files in
## res://art/maps/ in the Godot editor; nothing here touches the game rules.
##
## 60%: the dominant colour (floor and walls). 30%: the secondary colour
## (floor pattern, furniture, enemies). 10%: the accent, kept for what the
## player must always read: agents, danger and loot.

enum Floor { PLAIN, CHECKER, PARQUET, CONCRETE }

## Things drawn in the accent. Everything else must stay off it.
const ACCENT_KINDS: Array[String] = ["agent", "danger", "loot"]
const ART_DIR := "res://art/maps/"

@export var map_id := "default"
@export var display_name := ""
## 60%: floor and walls.
@export var dominant := Color("1d2029")
## 30%: floor pattern, props and enemies.
@export var secondary := Color("4a5163")
## 10%: agents, danger and loot only.
@export var accent := Color("ffd23f")
## Outlines and shadows.
@export var ink := Color("0b0b0e")
@export var floor_pattern: Floor = Floor.PLAIN
## Optional floor texture, tiled over the room instead of the pattern.
@export var floor_texture: Texture2D
## Optional props drawn on the floor, in world units (a rect each).
@export var props: Array[Rect2] = []
## How strongly the floor pattern shows (secondary mixed into dominant).
@export_range(0.0, 1.0) var pattern_strength := 0.2
## Strength of the halftone dots in the comic shader (0 = off).
@export_range(0.0, 1.0) var halftone := 0.35


static func for_map(id: String) -> MapArt:
	var path := ART_DIR + id + ".tres"
	if ResourceLoader.exists(path):
		return load(path) as MapArt
	return load(ART_DIR + "default.tres") as MapArt


## The colour for one kind of thing on the map.
func color_for(kind: String) -> Color:
	if ACCENT_KINDS.has(kind):
		return accent
	match kind:
		"floor":
			return dominant
		"wall":
			return dominant.lightened(0.12)
		"pattern":
			return dominant.lerp(secondary, pattern_strength)
		"prop":
			return secondary.darkened(0.15)
		"enemy", "pet_enemy":
			return secondary.lightened(0.25)
		"boss":
			return secondary.lightened(0.45)
		"ink":
			return ink
	return secondary
