class_name CutoutRig
extends Node2D
## A cutout puppet (spec 004, decision 0058): part layers pinned where they
## overlap their parent, the way South Park is animated, playing one shared
## over-the-top animation set. The stand-in little men are built from the
## same layers the creator hands over (docs/art/HANDOFF.md), so their
## drawings swap in with no code change.
##
## A rig has a state that loops (idle, walk, wind_up while casting, dizzy
## while stunned, down when out) and plays one-shot actions over it (punch,
## shoot, support, hurt, knockback, knockout, get_up, boss_death). Poses are
## part rotations in degrees plus a root lean, hop and squash; the numbers
## below are the tuning. All of it is looks: nothing here touches the fight.

## The puppet's own canvas: room to fall over either way and to jump.
const CANVAS := Vector2i(640, 360)
## Where the feet stand on that canvas.
const FEET := Vector2(320, 340)
## A puppet is shown this many pixels tall, whatever size it was drawn at.
const FIGURE_HEIGHT := 256.0
## Stand-in layers.
const STAND_IN := Vector2i(128, 256)
const INK := Color("0b0b0e")
const PAPER := Color("f4ecd8")
const FLASH := Color("fff3b0")
## Draw order, back to front.
const ORDER := {"arm_back": -3, "leg_back": -2, "torso": 0, "leg_front": 1, "head": 2, "arm_front": 3, "prop": 4}
## Parts draw at absolute z from here up, so the back arm and leg stay above
## whatever the puppet stands on.
const Z_BASE := 10
const STATES := ["idle", "walk", "wind_up", "dizzy", "down", "read", "phone", "deal", "rehearse"]
## Henchmen's jobs when the agents burst in (the story bible's job poses),
## and what each holds: [arm, kind].
const JOBS := {"read": ["arm_front", "paper"], "phone": ["arm_back", "phone"], "deal": ["arm_front", "cards"], "rehearse": ["", ""]}
## Actions after which the puppet stays down.
const FALLS := ["knockout", "boss_death"]

## Each animation: its length, whether it loops, its key time (the moment
## that matters, for tests and timing) and keyframes [time, values]. Values
## left out are at rest. root_offset is in stand-in pixels, x toward the
## way the puppet faces.
const ANIMS := {
	"idle": {"length": 1.2, "loop": true, "key": 0.6, "keys": [
		[0.0, {}],
		[0.6, {"root_scale": Vector2(1.03, 0.97), "arm_front": 4.0, "arm_back": -4.0, "head": 3.0}],
		[1.2, {}]]},
	"walk": {"length": 0.5, "loop": true, "key": 0.0, "keys": [
		[0.0, {"leg_front": 28.0, "leg_back": -28.0, "arm_front": -22.0, "arm_back": 22.0}],
		[0.125, {"root_offset": Vector2(0, -6)}],
		[0.25, {"leg_front": -28.0, "leg_back": 28.0, "arm_front": 22.0, "arm_back": -22.0}],
		[0.375, {"root_offset": Vector2(0, -6)}],
		[0.5, {"leg_front": 28.0, "leg_back": -28.0, "arm_front": -22.0, "arm_back": 22.0}]]},
	"wind_up": {"length": 0.6, "loop": true, "key": 0.3, "keys": [
		[0.0, {"arm_front": -150.0, "arm_back": -140.0, "head": -10.0, "root_scale": Vector2(0.95, 1.05)}],
		[0.3, {"arm_front": -165.0, "arm_back": -125.0, "head": -14.0, "root_rot": -4.0}],
		[0.6, {"arm_front": -150.0, "arm_back": -140.0, "head": -10.0, "root_scale": Vector2(0.95, 1.05)}]]},
	"dizzy": {"length": 1.0, "loop": true, "key": 0.5, "keys": [
		[0.0, {"root_rot": -6.0, "head": -15.0, "arm_front": 20.0, "arm_back": -20.0, "face": "hurt"}],
		[0.5, {"root_rot": 6.0, "head": 15.0, "arm_front": -20.0, "arm_back": 20.0, "face": "hurt"}],
		[1.0, {"root_rot": -6.0, "head": -15.0, "arm_front": 20.0, "arm_back": -20.0, "face": "hurt"}]]},
	"down": {"length": 1.0, "loop": true, "key": 0.0, "keys": [
		[0.0, {"root_rot": -90.0, "root_offset": Vector2(-46, 0), "arm_front": -20.0, "leg_front": 15.0, "face": "ko"}],
		[1.0, {"root_rot": -90.0, "root_offset": Vector2(-46, 0), "arm_front": -20.0, "leg_front": 15.0, "face": "ko"}]]},
	"read": {"length": 1.6, "loop": true, "key": 0.8, "keys": [
		[0.0, {"arm_front": -75.0, "arm_back": -65.0, "head": 14.0}],
		[0.7, {"arm_front": -78.0, "arm_back": -62.0, "head": 18.0, "root_scale": Vector2(1.02, 0.98)}],
		[0.8, {"arm_front": -88.0, "arm_back": -62.0, "head": 8.0}],
		[0.9, {"arm_front": -78.0, "arm_back": -62.0, "head": 18.0}],
		[1.6, {"arm_front": -75.0, "arm_back": -65.0, "head": 14.0}]]},
	"phone": {"length": 1.4, "loop": true, "key": 0.35, "keys": [
		[0.0, {"arm_back": -165.0, "arm_front": -40.0, "head": -6.0}],
		[0.35, {"arm_back": -165.0, "arm_front": -120.0, "head": -14.0, "root_offset": Vector2(0, -8), "face": "angry"}],
		[0.7, {"arm_back": -165.0, "arm_front": -30.0, "head": 4.0}],
		[1.05, {"arm_back": -165.0, "arm_front": -110.0, "head": -12.0, "root_offset": Vector2(0, -6), "face": "angry"}],
		[1.4, {"arm_back": -165.0, "arm_front": -40.0, "head": -6.0}]]},
	"deal": {"length": 0.6, "loop": true, "key": 0.2, "keys": [
		[0.0, {"arm_front": -60.0, "arm_back": -55.0, "head": 6.0}],
		[0.2, {"arm_front": -100.0, "arm_back": -55.0, "head": 4.0, "root_rot": 3.0}],
		[0.35, {"arm_front": -60.0, "arm_back": -55.0, "head": 6.0}],
		[0.6, {"arm_front": -60.0, "arm_back": -55.0, "head": 6.0}]]},
	"rehearse": {"length": 1.2, "loop": true, "key": 0.3, "keys": [
		[0.0, {"root_rot": -8.0, "arm_front": -160.0, "arm_back": -30.0, "leg_front": -10.0}],
		[0.3, {"root_rot": 0.0, "root_offset": Vector2(0, -10), "arm_front": -90.0, "arm_back": -90.0, "leg_front": -60.0}],
		[0.6, {"root_rot": 8.0, "arm_front": -30.0, "arm_back": -160.0, "leg_back": 10.0}],
		[0.9, {"root_rot": 0.0, "root_offset": Vector2(0, -10), "arm_front": -90.0, "arm_back": -90.0, "leg_front": -60.0}],
		[1.2, {"root_rot": -8.0, "arm_front": -160.0, "arm_back": -30.0, "leg_front": -10.0}]]},
	"startle": {"length": 0.5, "loop": false, "key": 0.12, "keys": [
		[0.0, {"root_scale": Vector2(1.15, 0.85)}],
		[0.12, {"root_offset": Vector2(0, -60), "arm_front": -150.0, "arm_back": -140.0, "leg_front": 25.0, "leg_back": -25.0,
			"head": -10.0, "root_scale": Vector2(0.85, 1.2), "face": "hurt"}],
		[0.3, {"root_scale": Vector2(1.2, 0.82), "arm_front": -40.0, "arm_back": -40.0}],
		[0.5, {}]]},
	"punch": {"length": 0.45, "loop": false, "key": 0.2, "keys": [
		[0.0, {}],
		[0.12, {"arm_front": 70.0, "root_rot": -10.0, "root_offset": Vector2(-6, 0), "root_scale": Vector2(0.9, 1.1)}],
		[0.2, {"arm_front": -100.0, "arm_back": 30.0, "root_rot": 12.0, "root_offset": Vector2(16, 0), "root_scale": Vector2(1.15, 0.9)}],
		[0.45, {}]]},
	"shoot": {"length": 0.6, "loop": false, "key": 0.14, "keys": [
		[0.0, {}],
		[0.08, {"arm_front": -90.0, "arm_back": -60.0}],
		[0.14, {"arm_front": -105.0, "arm_back": -60.0, "root_rot": -6.0, "root_offset": Vector2(-10, 0), "flash": true}],
		[0.24, {"arm_front": -90.0, "arm_back": -60.0}],
		[0.45, {"arm_front": -90.0, "arm_back": -60.0}],
		[0.6, {}]]},
	"support": {"length": 0.5, "loop": false, "key": 0.12, "keys": [
		[0.0, {}],
		[0.12, {"arm_front": -160.0, "arm_back": -150.0, "root_offset": Vector2(0, -14), "root_scale": Vector2(0.92, 1.1)}],
		[0.3, {"arm_front": -150.0, "arm_back": -140.0}],
		[0.5, {}]]},
	"hurt": {"length": 0.35, "loop": false, "key": 0.05, "keys": [
		[0.0, {}],
		[0.05, {"root_rot": -12.0, "head": -18.0, "root_offset": Vector2(-10, 0), "root_scale": Vector2(0.9, 1.1), "face": "hurt"}],
		[0.35, {}]]},
	"knockback": {"length": 0.7, "loop": false, "key": 0.1, "keys": [
		[0.0, {}],
		[0.1, {"root_rot": -35.0, "root_offset": Vector2(-24, -36), "arm_front": -150.0, "arm_back": -130.0,
			"leg_front": 35.0, "leg_back": -25.0, "head": -25.0, "face": "hurt"}],
		[0.3, {"root_rot": -15.0, "root_offset": Vector2(-30, 0), "root_scale": Vector2(1.25, 0.75),
			"arm_front": 40.0, "arm_back": 50.0, "face": "hurt"}],
		[0.45, {"root_rot": 5.0, "root_scale": Vector2(0.95, 1.05)}],
		[0.7, {}]]},
	"knockout": {"length": 1.0, "loop": false, "key": 0.4, "keys": [
		[0.0, {}],
		[0.12, {"root_rot": -60.0, "root_offset": Vector2(-20, -70), "arm_front": -160.0, "arm_back": -140.0,
			"leg_front": 40.0, "leg_back": -30.0, "face": "ko"}],
		[0.4, {"root_rot": -90.0, "root_offset": Vector2(-40, 0), "root_scale": Vector2(1.2, 0.8), "face": "ko"}],
		[0.55, {"root_rot": -90.0, "root_offset": Vector2(-44, -14), "arm_front": -60.0, "face": "ko"}],
		[0.7, {"root_rot": -90.0, "root_offset": Vector2(-46, 0), "arm_front": -20.0, "leg_front": 15.0, "face": "ko"}],
		[1.0, {"root_rot": -90.0, "root_offset": Vector2(-46, 0), "arm_front": -20.0, "leg_front": 15.0, "face": "ko"}]]},
	"get_up": {"length": 0.6, "loop": false, "key": 0.3, "keys": [
		[0.0, {"root_rot": -90.0, "root_offset": Vector2(-46, 0), "face": "ko"}],
		[0.3, {"root_rot": -35.0, "root_offset": Vector2(-20, -20), "root_scale": Vector2(0.9, 1.1)}],
		[0.45, {"root_scale": Vector2(1.1, 0.9)}],
		[0.6, {}]]},
	"boss_death": {"length": 2.2, "loop": false, "key": 1.8, "keys": [
		[0.0, {}],
		[0.25, {"root_rot": 8.0, "arm_front": -170.0, "arm_back": -30.0, "head": 20.0, "face": "hurt"}],
		[0.55, {"root_rot": -12.0, "arm_back": -170.0, "arm_front": -20.0, "root_offset": Vector2(-10, 0), "face": "hurt"}],
		[0.85, {"root_rot": 14.0, "root_scale": Vector2(1.1, 0.9), "arm_front": -170.0, "arm_back": -170.0, "face": "hurt"}],
		[1.2, {"root_rot": -5.0, "leg_front": -40.0, "leg_back": 30.0, "root_scale": Vector2(0.9, 1.1), "head": -30.0, "face": "hurt"}],
		[1.5, {"root_rot": -30.0, "root_offset": Vector2(-10, -20), "arm_front": 120.0, "face": "ko"}],
		[1.8, {"root_rot": -90.0, "root_offset": Vector2(-46, 0), "root_scale": Vector2(1.15, 0.85), "face": "ko"}],
		[2.0, {"root_rot": -90.0, "root_offset": Vector2(-46, -8), "arm_front": -100.0, "face": "ko"}],
		[2.2, {"root_rot": -90.0, "root_offset": Vector2(-46, 0), "arm_front": -20.0, "leg_front": 15.0, "face": "ko"}]]},
}

## Part nodes by name (Sprite2D), and each part's pivot on its layer.
var parts: Dictionary = {}
var pivots: Dictionary = {}
## The node everything hangs from: it leans, hops and squashes.
var body: Node2D
## 1 faces right, -1 left.
var facing := 1
var state := "idle"
var action := ""
var _action_t := 0.0
var _state_t := 0.0
var _faces: Dictionary = {}  # "" / "hurt" / "ko" -> head texture
var _scale := 1.0
var _flash: Polygon2D
var _held: Dictionary = {}  # job pose -> Node2D held in a hand
static var _stand_ins: Dictionary = {}


func _init() -> void:
	body = Node2D.new()
	add_child(body)


static func length_of(anim: String) -> float:
	return float(ANIMS[anim]["length"])


static func key_time(anim: String) -> float:
	return float(ANIMS[anim]["key"])


## The pose of an animation at a time: every part's rotation and the root's
## lean, offset and squash, eased between keyframes.
static func pose_at(anim: String, t: float) -> Dictionary:
	var a: Dictionary = ANIMS[anim]
	var length := float(a["length"])
	t = fposmod(t, length) if bool(a["loop"]) and t < INF else clampf(t, 0.0, length)
	var keys: Array = a["keys"]
	var i := 0
	while i < keys.size() - 2 and t >= float(keys[i + 1][0]):
		i += 1
	var k0: Dictionary = keys[i][1]
	var k1: Dictionary = keys[mini(i + 1, keys.size() - 1)][1]
	var span := float(keys[mini(i + 1, keys.size() - 1)][0]) - float(keys[i][0])
	var w := smoothstep(0.0, 1.0, (t - float(keys[i][0])) / span) if span > 0.0 else 0.0
	if t >= float(keys[keys.size() - 1][0]):
		k0 = keys[keys.size() - 1][1]
		k1 = k0
		w = 0.0
	var pose := {}
	for part in CutoutCheck.PARTS:
		pose[part] = lerpf(float(k0.get(part, 0.0)), float(k1.get(part, 0.0)), w)
	pose["root_rot"] = lerpf(float(k0.get("root_rot", 0.0)), float(k1.get("root_rot", 0.0)), w)
	pose["root_offset"] = (k0.get("root_offset", Vector2.ZERO) as Vector2).lerp(k1.get("root_offset", Vector2.ZERO), w)
	pose["root_scale"] = (k0.get("root_scale", Vector2.ONE) as Vector2).lerp(k1.get("root_scale", Vector2.ONE), w)
	pose["flash"] = bool(k0.get("flash", false))
	pose["face"] = str(k0.get("face", ""))
	return pose


## The creator's layers from a character folder, if it passes the check:
## {part: Image}, or {} while the folder is missing or incomplete.
static func folder_parts(dir: String) -> Dictionary:
	if not DirAccess.dir_exists_absolute(dir) or not (CutoutCheck.check(dir)["problems"] as Array).is_empty():
		return {}
	var out := {}
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".png"):
			out[f.get_basename()] = Image.load_from_file(dir + "/" + f)
	return out


## Builds the puppet from part layers ({part: Image}, all one canvas size).
func build(layers: Dictionary) -> void:
	for child in body.get_children():
		child.free()
	parts.clear()
	pivots.clear()
	_faces.clear()
	var torso: Image = layers["torso"]
	var canvas := Vector2(torso.get_size())
	_scale = FIGURE_HEIGHT / canvas.y
	var used := torso.get_used_rect()
	pivots["torso"] = Vector2(used.get_center().x, used.end.y - used.size.y * 0.1)
	var feet := Vector2(canvas.x / 2.0, canvas.y)
	var order := ["torso", "head", "arm_back", "arm_front", "leg_back", "leg_front",
		"arm_front_lower", "arm_back_lower", "leg_front_lower", "leg_back_lower", "prop"]
	for part in order:
		if not layers.has(part):
			continue
		var img: Image = layers[part]
		var parent := str(CutoutCheck.PARTS.get(part, CutoutCheck.OPTIONAL.get(part, "")))
		if part != "torso":
			var pivot := CutoutCheck.pivot_of(img, layers[parent], part == "head") if layers.has(parent) else Vector2(-1, -1)
			if pivot.x < 0.0:
				var r := img.get_used_rect()
				pivot = Vector2(r.get_center().x, r.position.y)
			pivots[part] = pivot
		var s := Sprite2D.new()
		s.name = part
		s.texture = ImageTexture.create_from_image(img)
		s.centered = false
		s.offset = -pivots[part]
		s.z_as_relative = false
		s.z_index = Z_BASE + int(ORDER.get(part.trim_suffix("_lower"), 0))
		if part == "torso":
			s.position = pivots[part] - feet
			body.add_child(s)
		else:
			s.position = pivots[part] - pivots[parent]
			parts[parent].add_child(s)
		parts[part] = s
	_faces[""] = parts["head"].texture
	for face in ["hurt", "ko", "angry"]:
		if layers.has("head_" + face):
			_faces[face] = ImageTexture.create_from_image(layers["head_" + face])
	# A muzzle flash at the front hand.
	var arm: Image = layers.get("arm_front_lower", layers["arm_front"])
	var arm_node: Node2D = parts.get("arm_front_lower", parts["arm_front"])
	var hand := Vector2(arm.get_used_rect().get_center().x, arm.get_used_rect().end.y)
	var arm_pivot: Vector2 = pivots.get("arm_front_lower", pivots["arm_front"])
	_flash = Polygon2D.new()
	var star := PackedVector2Array()
	for k in 14:
		star.append(Vector2.from_angle(TAU * k / 14.0) * (30.0 if k % 2 == 0 else 12.0) / _scale)
	_flash.polygon = star
	_flash.color = FLASH
	_flash.position = hand - arm_pivot + Vector2(0, 14.0 / _scale)
	_flash.z_as_relative = false
	_flash.z_index = Z_BASE + 5
	_flash.visible = false
	arm_node.add_child(_flash)
	_held.clear()
	for job in JOBS:
		var arm_name := str(JOBS[job][0])
		if arm_name == "":
			continue
		var held_arm: Image = layers[arm_name]
		var held_hand := Vector2(held_arm.get_used_rect().get_center().x, held_arm.get_used_rect().end.y)
		var item := _item(str(JOBS[job][1]))
		item.position = held_hand - pivots[arm_name]
		item.visible = false
		parts[arm_name].add_child(item)
		_held[job] = item
	advance(0.0)


## Plays a one-shot action. A puppet that's down only gets up (or falls
## again); nothing else interrupts lying on the floor.
func play(anim: String) -> void:
	if state == "down" and anim != "get_up":
		return
	if FALLS.has(action) and anim != "get_up":
		return
	action = anim
	_action_t = 0.0


## The animation showing now.
func current_anim() -> String:
	return action if action != "" else state


func advance(dt: float) -> void:
	_state_t += dt
	if action != "":
		_action_t += dt
		if _action_t >= length_of(action):
			if FALLS.has(action):
				state = "down"
			elif action == "get_up":
				state = "idle"
			action = ""
	var anim := current_anim()
	_apply(pose_at(anim, _action_t if action != "" else _state_t))


func _apply(pose: Dictionary) -> void:
	for part in parts:
		var base := str(part).trim_suffix("_lower")
		(parts[part] as Node2D).rotation_degrees = float(pose.get(base, 0.0)) if part == base else 0.0
	var offset: Vector2 = pose["root_offset"]
	body.position = FEET + Vector2(offset.x * facing, offset.y)
	body.rotation_degrees = float(pose["root_rot"]) * facing
	var squash: Vector2 = pose["root_scale"]
	body.scale = Vector2(squash.x * facing, squash.y) * _scale
	var face := str(pose["face"])
	if parts.has("head"):
		parts["head"].texture = _faces.get(face, _faces[""])
	if _flash != null:
		_flash.visible = bool(pose["flash"])
	var anim := current_anim()
	for job in _held:
		(_held[job] as Node2D).visible = job == anim


## What a henchman holds at their job, drawn in ink and paper at the hand.
func _item(kind: String) -> Node2D:
	var root := Node2D.new()
	root.name = "Held_" + kind
	root.z_as_relative = false
	root.z_index = Z_BASE + 6
	var shapes: Array = []
	match kind:
		"paper":  # a folded newspaper with a crossword
			shapes = [[Rect2(-34, -30, 68, 46), PAPER], [Rect2(-26, -22, 22, 22), INK], [Rect2(4, -22, 22, 4), INK], [Rect2(4, -12, 18, 4), INK]]
		"phone":  # the house phone's receiver
			shapes = [[Rect2(-10, -34, 20, 68), INK.lightened(0.15)], [Rect2(-16, -40, 32, 14), INK.lightened(0.15)], [Rect2(-16, 26, 32, 14), INK.lightened(0.15)]]
		"cards":  # a fan of cards
			shapes = [[Rect2(-20, -30, 26, 36), PAPER], [Rect2(-6, -34, 26, 36), PAPER], [Rect2(8, -30, 26, 36), PAPER]]
	for sh in shapes:
		var r: Rect2 = sh[0]
		r = Rect2(r.position / _scale, r.size / _scale)
		var ink := Polygon2D.new()
		ink.polygon = _rect_points(r.grow(3.0 / _scale))
		ink.color = INK
		root.add_child(ink)
		var fill := Polygon2D.new()
		fill.polygon = _rect_points(r)
		fill.color = sh[1]
		root.add_child(fill)
	return root


static func _rect_points(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])


## Stand-in layers for the little men: legs, arms, body with the look's shape
## as a badge, a head, and hurt and knocked-out faces. Each layer is a full
## canvas with its own ink outline, the way the creator hands layers over.
static func stand_in_parts(color: Color, look: UnitLook) -> Dictionary:
	var key := "%s|%s" % [look.key, color.to_html()]
	if _stand_ins.has(key):
		return _stand_ins[key]
	var shapes := {
		"leg_back": [Rect2i(34, 168, 26, 82)], "leg_front": [Rect2i(68, 168, 26, 82)],
		"arm_back": [Rect2i(4, 84, 22, 80), Rect2i(16, 80, 26, 16)],
		"arm_front": [Rect2i(102, 84, 22, 80), Rect2i(86, 80, 26, 16)],
		"torso": [Rect2i(32, 76, 64, 100)]}
	var layers := {}
	for part in shapes:
		var img := Image.create(STAND_IN.x, STAND_IN.y, false, Image.FORMAT_RGBA8)
		var fill := color.darkened(0.15) if part.begins_with("arm") or part.ends_with("back") else color
		for r in shapes[part]:
			_rect(img, r.grow(5), INK)
		for r in shapes[part]:
			_rect(img, r, fill)
		layers[part] = img
	var badge := look.outline(18.0)
	var torso: Image = layers["torso"]
	for y in range(94, 150):
		for x in range(38, 90):
			if Geometry2D.is_point_in_polygon(Vector2(x, y) - Vector2(64, 120), badge):
				torso.set_pixel(x, y, color.lightened(0.45))
	for face in ["", "hurt", "ko", "angry"]:
		var head := Image.create(STAND_IN.x, STAND_IN.y, false, Image.FORMAT_RGBA8)
		_circle(head, Vector2(64, 46), 39, INK)
		_circle(head, Vector2(64, 46), 34, color)
		match face:
			"hurt":  # squeezed-shut eyes: > <
				for eye in [Vector2(62, 40), Vector2(82, 40)]:
					var dir := 1.0 if eye.x < 70 else -1.0
					_line(head, eye + Vector2(-5 * dir, -5), eye + Vector2(4 * dir, 0), INK)
					_line(head, eye + Vector2(4 * dir, 0), eye + Vector2(-5 * dir, 5), INK)
			"angry":  # brows down: \ /
				_line(head, Vector2(56, 30), Vector2(68, 36), INK)
				_line(head, Vector2(88, 30), Vector2(76, 36), INK)
			"ko":  # X eyes
				for eye in [Vector2(62, 40), Vector2(82, 40)]:
					_line(head, eye + Vector2(-5, -5), eye + Vector2(5, 5), INK)
					_line(head, eye + Vector2(-5, 5), eye + Vector2(5, -5), INK)
		layers["head" if face == "" else "head_" + face] = head
	_stand_ins[key] = layers
	return layers


static func _rect(img: Image, r: Rect2i, c: Color) -> void:
	img.fill_rect(r.intersection(Rect2i(Vector2i.ZERO, img.get_size())), c)


static func _circle(img: Image, centre: Vector2, radius: float, c: Color) -> void:
	for y in range(int(centre.y - radius), int(centre.y + radius) + 1):
		for x in range(int(centre.x - radius), int(centre.x + radius) + 1):
			if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height() and Vector2(x, y).distance_to(centre) <= radius:
				img.set_pixel(x, y, c)


static func _line(img: Image, a: Vector2, b: Vector2, c: Color) -> void:
	for s in 12:
		var p := a.lerp(b, s / 11.0)
		_rect(img, Rect2i(int(p.x) - 1, int(p.y) - 1, 3, 3), c)
