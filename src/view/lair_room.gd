class_name LairRoom
extends SubViewportContainer
## The 2.5D lair (spec 004, decision 0058): a 3D room with floor, walls,
## props and light, seen from an angled camera that zooms, Evil Genius-style.
## Characters are flat cut-outs standing in it, always facing the camera, so
## nearer ones are drawn in front. Until the creator's art arrives they are
## plain-shape stand-ins drawn from each unit's look.
##
## The fight view stays the seam: it hands the room the fight each frame
## (sync), says what to frame (frame), and asks where things are on screen
## (screen_point) to draw its labels and captions on top. The room reads the
## encounter only; it never changes it.

## The room's floor in sim units (x across, y into the room).
const ROOM := Rect2(-66.0, -34.0, 104.0, 68.0)
## How far the camera looks down, in degrees: between top-down and side-on.
const PITCH := 55.0
const FOV := 38.0
## Camera distance from the point it frames: closest and whole-lair.
const MIN_DISTANCE := 14.0
const MAX_DISTANCE := 90.0
## The player's zoom multiplies the framed distance, within these limits.
const USER_ZOOM_MIN := 0.6
const USER_ZOOM_MAX := 3.0
## Room around the framed fight.
const MARGIN := 1.3
## Head room above the framed fight, for the tallest boss and its bar.
const HEAD_ROOM := 7.0
const SMOOTHING := 3.0
## The team frames cover the bottom of the screen, so the fight is framed
## this share of the camera distance further back, higher on screen.
const FOCUS_RAISE := 0.06
## A cinematic beat moves the camera this much closer, toward its target.
const BEAT_PUSH := 1.4
## A character's height in sim units before its look's scale.
const AGENT_HEIGHT := 2.8
const ENEMY_HEIGHT := 3.0
const BOSS_HEIGHT := 1.15
const WALL_HEIGHT := 5.0
const PROP_HEIGHT := 1.2
## Stand-in images.
const STAND_IN := Vector2i(128, 256)
const INK := Color("0b0b0e")
const PAPER := Color("f4ecd8")

var viewport: SubViewport
var world: Node3D
var camera: Camera3D
## Current camera distance from what it frames.
var distance := 30.0
## The player's zoom (mouse wheel): above 1 is further out.
var user_zoom := 1.0
var _focus := Vector3.ZERO
var _art: MapArt
var _billboards: Dictionary = {}  # unit id -> Sprite3D
var _rings: Dictionary = {}  # unit id -> MeshInstance3D
var _ring_colors: Dictionary = {}  # unit id -> Color
var _heights: Dictionary = {}  # unit id -> float
var _zones: Array[MeshInstance3D] = []
static var _textures: Dictionary = {}


func _init() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewport = SubViewport.new()
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	add_child(viewport)
	world = Node3D.new()
	viewport.add_child(world)
	camera = Camera3D.new()
	camera.fov = FOV
	camera.rotation = Vector3(-deg_to_rad(PITCH), 0.0, 0.0)
	camera.far = 400.0
	viewport.add_child(camera)
	camera.current = true


## Where a sim position stands in the room: x stays x, the sim's y runs into
## the room, feet on the floor.
static func floor_point(sim: Vector2, height := 0.0) -> Vector3:
	return Vector3(sim.x, height, sim.y)


## Builds the room for a lair's art: floor, walls, props, light.
func build(art: MapArt) -> void:
	_art = art
	for child in world.get_children():
		child.free()
	_billboards.clear()
	_rings.clear()
	_zones.clear()
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = art.dominant.darkened(0.55)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = art.secondary.lerp(PAPER, 0.6)
	env.environment.ambient_light_energy = 0.55
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-62.0), deg_to_rad(28.0), 0.0)
	sun.light_energy = 0.9
	sun.shadow_enabled = true
	world.add_child(sun)
	_build_floor()
	_build_walls()
	for r in art.props:
		_box(Vector3(r.get_center().x, PROP_HEIGHT / 2.0, r.get_center().y), Vector3(r.size.x, PROP_HEIGHT, r.size.y),
			art.color_for("prop"))


## Frames the given sim positions, pushing in on a beat's target if there is
## one (a Vector2, or null). Snap skips the easing.
func frame(points: Array, push_target, delta: float, snap: bool) -> void:
	_fit_viewport()
	if points.is_empty():
		return
	var bounds := Rect2(points[0], Vector2.ZERO)
	for p in points:
		bounds = bounds.expand(p)
	var aspect := maxf(size.x, 1.0) / maxf(size.y, 1.0)
	var half_v := tan(deg_to_rad(FOV) / 2.0)
	var wide := bounds.size.x * MARGIN / (2.0 * half_v * aspect)
	# The floor's depth shows foreshortened, and heads stick up above it.
	var deep := (bounds.size.y * sin(deg_to_rad(PITCH)) + HEAD_ROOM) * MARGIN / (2.0 * half_v)
	var target_distance := clampf(maxf(wide, deep) * user_zoom, MIN_DISTANCE, MAX_DISTANCE)
	var centre := bounds.get_center()
	if push_target is Vector2:
		target_distance = maxf(target_distance / BEAT_PUSH, MIN_DISTANCE / BEAT_PUSH)
		centre = centre.lerp(push_target, 0.6)
	# Look at chest height, so the fight sits in the middle of the screen.
	var focus := floor_point(centre, AGENT_HEIGHT * 0.5) + Vector3(0.0, 0.0, target_distance * FOCUS_RAISE)
	var weight := 1.0 if snap else clampf(delta * SMOOTHING * (2.0 if push_target is Vector2 else 1.0), 0.0, 1.0)
	distance = lerpf(distance, target_distance, weight)
	_focus = _focus.lerp(focus, weight)
	var back := Vector3(0.0, sin(deg_to_rad(PITCH)), cos(deg_to_rad(PITCH)))
	camera.position = _focus + back * distance


## Zooms by the player's wheel: steps out (positive) or in (negative).
func zoom_by(steps: float) -> void:
	user_zoom = clampf(user_zoom * pow(1.15, steps), USER_ZOOM_MIN, USER_ZOOM_MAX)


## Where a sim position is on screen, or a point that far up a cut-out
## standing there (cut-outs lean back to face the camera, so "up" is the
## camera's up).
func screen_point(sim: Vector2, height := 0.0) -> Vector2:
	_fit_viewport()
	var p := camera.unproject_position(floor_point(sim) + camera.basis.y * height)
	return p * size / Vector2(viewport.size).max(Vector2.ONE)


## How far a sim position is from the camera: smaller is nearer, in front.
func depth_of(sim: Vector2) -> float:
	return camera.position.distance_to(floor_point(sim))


## A unit's height in sim units: its look's scale, bosses towering.
func height_of(u: SimUnit) -> float:
	var base := AGENT_HEIGHT if u.team == SimUnit.Team.AGENTS else ENEMY_HEIGHT
	return base * _look_for(u).scale * (BOSS_HEIGHT if u.is_boss else 1.0)


## Places every unit of the fight at its (interpolated) sim position.
## flashes: unit id -> seconds of hit flash left.
func sync(enc: Encounter, positions: Dictionary, flashes: Dictionary, player_id: String) -> void:
	for u in enc.units:
		var b: Sprite3D = _billboards.get(u.id)
		if b == null:
			b = _add_unit(u, player_id)
		var at := floor_point(positions.get(u.id, u.position))
		b.position = at
		var alive := u.is_alive()
		b.texture = _stand_in(u, not alive)
		b.offset = Vector2(0.0, b.texture.get_height() / 2.0)
		b.pixel_size = height_of(u) / float(STAND_IN.y)
		b.modulate = Color.WHITE.lerp(Color(1.8, 1.8, 1.8), 0.8) if flashes.has(u.id) else Color.WHITE
		var ring: MeshInstance3D = _rings[u.id]
		ring.position = at + Vector3(0.0, 0.02, 0.0)
		ring.visible = alive
	_sync_zones(enc)


## A unit's cut-out, or null.
func billboard(id: String) -> Sprite3D:
	return _billboards.get(id)


## The colour of the ring on the floor under a unit: agents and enemies apart.
func team_ring(id: String) -> Color:
	return _ring_colors.get(id, Color.TRANSPARENT)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_fit_viewport()


func _fit_viewport() -> void:
	var want := Vector2i(maxi(int(size.x), 1), maxi(int(size.y), 1))
	if viewport.size != want:
		viewport.size = want


func _look_for(u: SimUnit) -> UnitLook:
	if u.class_id != "":
		return UnitLook.for_key(u.class_id)
	return UnitLook.for_key(UnitLook.key_for_enemy(u.id))


func _team_color(u: SimUnit) -> Color:
	if u.team == SimUnit.Team.AGENTS:
		return _art.color_for("agent")
	if u.is_boss:
		return _art.color_for("boss")
	return _art.color_for("enemy")


func _add_unit(u: SimUnit, player_id: String) -> Sprite3D:
	var b := Sprite3D.new()
	b.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	b.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	b.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	b.shaded = false
	world.add_child(b)
	_billboards[u.id] = b
	var color := _team_color(u)
	_ring_colors[u.id] = color
	var radius := 0.55 * _look_for(u).scale
	var ring := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = 0.02
	ring.mesh = disc
	ring.material_override = _flat(Color(color, 0.55))
	world.add_child(ring)
	if u.id == player_id:
		# The player's agent gets a paper halo under the ring.
		var halo := MeshInstance3D.new()
		var big := CylinderMesh.new()
		big.top_radius = radius + 0.3
		big.bottom_radius = radius + 0.3
		big.height = 0.01
		halo.mesh = big
		halo.material_override = _flat(PAPER)
		halo.position.y = -0.01
		ring.add_child(halo)
	_rings[u.id] = ring
	return b


## A plain-shape stand-in: legs, body, arms and head in the team colour with
## an ink outline, the look's shape as a badge on the chest. Lying down when
## out of the fight.
func _stand_in(u: SimUnit, down: bool) -> Texture2D:
	var look := _look_for(u)
	var color := _team_color(u)
	if down:
		color = color.darkened(0.6)
	var key := "%s|%s|%s" % [look.key, color.to_html(), down]
	if _textures.has(key):
		return _textures[key]
	var img := Image.create(STAND_IN.x, STAND_IN.y, false, Image.FORMAT_RGBA8)
	for pass_ in 2:
		var grow := 5 if pass_ == 0 else 0
		var c := INK if pass_ == 0 else color
		_rect(img, Rect2i(34, 168, 26, 82), grow, c)  # legs
		_rect(img, Rect2i(68, 168, 26, 82), grow, c)
		_rect(img, Rect2i(10, 84, 22, 80), grow, c.darkened(0.15) if pass_ else c)  # arms
		_rect(img, Rect2i(96, 84, 22, 80), grow, c.darkened(0.15) if pass_ else c)
		_rect(img, Rect2i(28, 76, 72, 100), grow, c)  # body
		_circle(img, Vector2(64, 42), 34 + grow, c)  # head
	var badge := look.outline(18.0)
	for y in range(94, 150):
		for x in range(36, 92):
			if Geometry2D.is_point_in_polygon(Vector2(x, y) - Vector2(64, 120), badge):
				img.set_pixel(x, y, color.lightened(0.45))
	if down:
		img.rotate_90(CLOCKWISE)
	var tex := ImageTexture.create_from_image(img)
	_textures[key] = tex
	return tex


func _rect(img: Image, r: Rect2i, grow: int, c: Color) -> void:
	img.fill_rect(r.grow(grow).intersection(Rect2i(Vector2i.ZERO, img.get_size())), c)


func _circle(img: Image, centre: Vector2, radius: float, c: Color) -> void:
	for y in range(int(centre.y - radius), int(centre.y + radius) + 1):
		for x in range(int(centre.x - radius), int(centre.x + radius) + 1):
			if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height() and Vector2(x, y).distance_to(centre) <= radius:
				img.set_pixel(x, y, c)


func _sync_zones(enc: Encounter) -> void:
	while _zones.size() < enc.zones.size():
		var z := MeshInstance3D.new()
		var disc := CylinderMesh.new()
		disc.height = 0.03
		z.mesh = disc
		z.material_override = _flat(Color(_art.color_for("danger"), 0.35))
		world.add_child(z)
		_zones.append(z)
	for i in _zones.size():
		var z := _zones[i]
		z.visible = i < enc.zones.size()
		if z.visible:
			var radius := float(enc.zones[i]["radius"])
			(z.mesh as CylinderMesh).top_radius = radius
			(z.mesh as CylinderMesh).bottom_radius = radius
			z.position = floor_point(enc.zones[i]["position"], 0.03)


func _build_floor() -> void:
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = ROOM.size
	floor_mesh.mesh = plane
	floor_mesh.position = floor_point(ROOM.get_center())
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _art.floor_texture if _art.floor_texture != null else _floor_texture()
	mat.roughness = 0.9
	floor_mesh.material_override = mat
	world.add_child(floor_mesh)


## The lair's floor pattern as an image: casino carpet checks, ballroom
## parquet, mountain concrete, or a plain grid.
func _floor_texture() -> Texture2D:
	var per := 8
	var img := Image.create(int(ROOM.size.x) * per, int(ROOM.size.y) * per, false, Image.FORMAT_RGBA8)
	img.fill(_art.color_for("floor"))
	var pattern := _art.color_for("pattern")
	var w := img.get_width()
	var h := img.get_height()
	match _art.floor_pattern:
		MapArt.Floor.CHECKER:
			for i in range(0, w, per * 2):
				for j in range(0, h, per * 2):
					if (i / (per * 2) + j / (per * 2)) % 2 == 0:
						img.fill_rect(Rect2i(i, j, per * 2, per * 2), pattern)
		MapArt.Floor.PARQUET:
			var block := per * 4
			for i in range(0, w, block):
				for j in range(0, h, block):
					for k in 4:
						if (i / block + j / block) % 2 == 0:
							img.fill_rect(Rect2i(i, j + k * per, block, 2), pattern)
						else:
							img.fill_rect(Rect2i(i + k * per, j, 2, block), pattern)
		MapArt.Floor.CONCRETE:
			_grid(img, pattern, per * 6)
			var rng := RandomNumberGenerator.new()
			rng.seed = 7
			for i in 30:
				var at := Vector2(rng.randf() * w, rng.randf() * h)
				var dir := Vector2.from_angle(rng.randf() * TAU)
				for s in 12:
					var p := at + dir * s * 1.5
					img.fill_rect(Rect2i(int(p.x), int(p.y), 2, 2).intersection(Rect2i(0, 0, w, h)), pattern)
		_:
			_grid(img, pattern, per * 4)
	return ImageTexture.create_from_image(img)


func _grid(img: Image, color: Color, step: int) -> void:
	for x in range(0, img.get_width(), step):
		img.fill_rect(Rect2i(x, 0, 1, img.get_height()), color)
	for y in range(0, img.get_height(), step):
		img.fill_rect(Rect2i(0, y, img.get_width(), 1), color)


## Back and side walls; the front stays open, like a doll's house.
func _build_walls() -> void:
	var wall := _art.color_for("wall")
	var t := 1.0
	var mid := ROOM.get_center()
	_box(Vector3(mid.x, WALL_HEIGHT / 2.0, ROOM.position.y - t / 2.0), Vector3(ROOM.size.x + t * 2.0, WALL_HEIGHT, t), wall)
	_box(Vector3(ROOM.position.x - t / 2.0, WALL_HEIGHT / 2.0, mid.y), Vector3(t, WALL_HEIGHT, ROOM.size.y), wall)
	_box(Vector3(ROOM.end.x + t / 2.0, WALL_HEIGHT / 2.0, mid.y), Vector3(t, WALL_HEIGHT, ROOM.size.y), wall)
	# A trim along the top of the back wall in the secondary colour.
	_box(Vector3(mid.x, WALL_HEIGHT - 0.4, ROOM.position.y + 0.05), Vector3(ROOM.size.x, 0.5, 0.2), _art.secondary)


## A box with a comic ink outline.
func _box(at: Vector3, box_size: Vector3, color: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = box_size
	m.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.85
	var outline := StandardMaterial3D.new()
	outline.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	outline.albedo_color = INK
	outline.cull_mode = BaseMaterial3D.CULL_FRONT
	outline.grow = true
	outline.grow_amount = 0.08
	mat.next_pass = outline
	m.material_override = mat
	m.position = at
	world.add_child(m)
	return m


func _flat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	if color.a < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return mat
