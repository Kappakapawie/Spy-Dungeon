class_name LairDressing
extends RefCounted
## How a lair is dressed (spec 004, ticket 06): where each of the story
## bible's props stands in the room, and the villain's plan in plain sight.
## Pieces are built from ink-outlined shapes until the creator's drawing of a
## prop arrives in art/cutouts/props/<id>/; then the drawing stands there
## instead, as a cut-out facing the camera.
##
## Sim positions: x runs left to right, y toward the camera (negative is the
## back wall). Fights happen in the middle, about x -32..10 and y -9..9, so
## tall pieces stand behind that band, beside it or right on its front edge
## (the camera looks down at 55 degrees, so a piece there hides less than two
## units of floor behind it), never inside it.
##
## Each piece: {id, kind, at (sim), size (x wide, y tall, z deep)}. Pieces
## whose id is a bible prop carry that prop's story.

const PROPS_ROOT := "res://art/cutouts/props"
## The fight's band: nothing taller than LOW stands in front of it.
const FIGHT_BAND := Rect2(-32.0, -9.0, 42.0, 18.0)
const LOW := 1.2
const INK := Color("0b0b0e")
const PAPER := Color("f4ecd8")
const BRASS := Color("9c7a3c")
const FELT := Color("1f5a3a")
const CHROME := Color("c9ced6")
const PINK := Color("ff7fb0")

const CASINO := [
	# The Lucky Lady stands alone at the front of the floor, by Mr. Pfennig's
	# stool, where the Heavies fall: measured over 76 casino fights, about one
	# in four knocks a Heavy out within her reach (the bible's "near").
	{"id": "lucky_lady", "kind": "slot", "at": Vector2(-6.0, 10.0), "size": Vector3(1.6, 2.6, 1.1)},
	{"id": "stool", "kind": "stool", "at": Vector2(-4.4, 10.6), "size": Vector3(0.9, 1.0, 0.9)},
	# A row of ordinary slots at the back of the floor.
	{"id": "slot_1", "kind": "slot", "at": Vector2(-14.0, -11.5), "size": Vector3(1.4, 2.4, 1.0)},
	{"id": "slot_2", "kind": "slot", "at": Vector2(-11.5, -11.5), "size": Vector3(1.4, 2.4, 1.0)},
	{"id": "slot_3", "kind": "slot", "at": Vector2(-9.0, -11.5), "size": Vector3(1.4, 2.4, 1.0)},
	{"id": "slot_4", "kind": "slot", "at": Vector2(-6.5, -11.5), "size": Vector3(1.4, 2.4, 1.0)},
	{"id": "slot_5", "kind": "slot", "at": Vector2(-4.0, -11.5), "size": Vector3(1.4, 2.4, 1.0)},
	# The Dancer's stage against the back, the curtain parted on the Sequin.
	{"id": "dancers_stage", "kind": "stage", "at": Vector2(-10.0, -18.0), "size": Vector3(22.0, 1.0, 8.0)},
	{"id": "curtain", "kind": "curtain", "at": Vector2(-10.0, -22.4), "size": Vector3(24.0, 7.5, 0.6)},
	{"id": "sequin", "kind": "sequin", "at": Vector2(-10.0, -26.0), "size": Vector3(4.6, 10.5, 4.6)},
	{"id": "spotlight", "kind": "spotlight", "at": Vector2(-10.0, -11.0), "size": Vector3(1.0, 11.0, 1.0)},
	{"id": "boa", "kind": "boa", "at": Vector2(0.4, -14.2), "size": Vector3(1.6, 0.4, 0.4)},
	# The counting room: the bent cage, the UP tube and the fund's chalkboard.
	{"id": "cashiers_cage", "kind": "cage", "at": Vector2(22.0, -20.0), "size": Vector3(9.0, 3.6, 5.0)},
	{"id": "pneumatic_tube", "kind": "tube", "at": Vector2(28.5, -24.5), "size": Vector3(1.1, 10.0, 1.1)},
	{"id": "chalkboard", "kind": "chalkboard", "at": Vector2(17.0, -33.2), "size": Vector3(8.0, 3.6, 0.3)},
	# The tables either side of the floor.
	{"id": "roulette_wheel", "kind": "roulette", "at": Vector2(20.0, 4.0), "size": Vector3(6.5, 1.0, 3.6)},
	{"id": "high_roller_table", "kind": "card_table", "at": Vector2(-46.0, 3.0), "size": Vector3(4.4, 1.0, 4.4)},
	{"id": "slot_6", "kind": "slot", "at": Vector2(-50.0, -16.0), "size": Vector3(1.4, 2.4, 1.0)},
	{"id": "slot_7", "kind": "slot", "at": Vector2(-47.5, -16.0), "size": Vector3(1.4, 2.4, 1.0)},
	{"id": "slot_8", "kind": "slot", "at": Vector2(-45.0, -16.0), "size": Vector3(1.4, 2.4, 1.0)},
]


## The lair's pieces, or [] for a lair not dressed yet.
static func pieces(lair_id: String) -> Array:
	match lair_id:
		"casino":
			return CASINO
	return []


static func piece(lair_id: String, id: String) -> Dictionary:
	for p in pieces(lair_id):
		if str(p["id"]) == id:
			return p
	return {}


## Builds every piece of a lair under parent, with the creator's drawings
## from props_root where they've arrived. Returns {id: Node3D}.
static func build(parent: Node3D, lair_id: String, art: MapArt, props_root := PROPS_ROOT) -> Dictionary:
	var built := {}
	for p in pieces(lair_id):
		var node := Node3D.new()
		node.name = str(p["id"])
		node.position = LairRoom.floor_point(p["at"])
		parent.add_child(node)
		var drawn := _drawing(node, props_root + "/" + str(p["id"]), p["size"])
		if not drawn:
			_build_piece(node, p, art)
		built[str(p["id"])] = node
	return built


## The creator's drawing of a prop, if it has arrived: every PNG in the
## prop's folder, stacked back to front by name, standing as a cut-out.
static func _drawing(node: Node3D, dir: String, size: Vector3) -> bool:
	if not DirAccess.dir_exists_absolute(dir):
		return false
	var files: Array = Array(DirAccess.get_files_at(dir)).filter(func(f): return str(f).ends_with(".png"))
	if files.is_empty():
		return false
	files.sort()
	var i := 0
	for f in files:
		var img := Image.load_from_file(dir + "/" + str(f))
		if img == null or img.is_empty():
			continue
		var s := Sprite3D.new()
		s.texture = ImageTexture.create_from_image(img)
		s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		s.shaded = false
		s.pixel_size = size.y / float(img.get_height())
		s.offset = Vector2(0.0, img.get_height() / 2.0)
		s.render_priority = i
		s.name = "Drawing%d" % i
		node.add_child(s)
		i += 1
	return i > 0


static func _build_piece(node: Node3D, p: Dictionary, art: MapArt) -> void:
	var size: Vector3 = p["size"]
	match str(p["kind"]):
		"slot":
			_slot(node, size, art, str(p["id"]) == "lucky_lady")
		"stage":
			box(node, Vector3(0, size.y / 2.0, 0), size, art.secondary.darkened(0.35))
			box(node, Vector3(0, size.y + 0.02, 0), Vector3(size.x - 0.6, 0.04, size.z - 0.6), Color("3a2a1c"))
			# Footlights along the front edge.
			for k in 9:
				var x := -size.x / 2.0 + 1.5 + k * (size.x - 3.0) / 8.0
				sphere(node, Vector3(x, size.y + 0.2, size.z / 2.0 - 0.3), 0.22, PAPER, true)
		"curtain":
			var half := (size.x - 7.0) / 2.0
			for side in [-1.0, 1.0]:
				var c := box(node, Vector3(side * (size.x - half) / 2.0, size.y / 2.0, 0), Vector3(half, size.y, size.z), art.secondary)
				c.name = "Curtain"
			box(node, Vector3(0, size.y - 0.5, 0), Vector3(size.x, 1.0, size.z + 0.2), art.secondary.darkened(0.2))
		"sequin":
			_sequin(node, size, art)
		"spotlight":
			# The rig hangs over the stage; Lenny's bottle sits on it.
			box(node, Vector3(0, size.y, -3.0), Vector3(3.0, 0.4, 1.0), INK.lightened(0.2))
			cylinder(node, Vector3(0.9, size.y + 0.45, -3.0), 0.18, 0.5, Color("3b6b2a"))
			var lamp := cylinder(node, Vector3(0, size.y - 0.5, -3.0), 0.5, 1.0, CHROME)
			lamp.name = "Lamp"
			var light := SpotLight3D.new()
			light.name = "Spot"
			light.position = Vector3(0, size.y - 0.8, -3.0)
			light.light_color = Color("fff1c4")
			light.light_energy = 6.0
			light.spot_range = 30.0
			light.spot_angle = 9.0
			light.spot_attenuation = 0.4
			light.shadow_enabled = false
			node.add_child(light)
		"stool":
			cylinder(node, Vector3(0, size.y / 2.0, 0), 0.12, size.y, CHROME)
			cylinder(node, Vector3(0, size.y, 0), size.x / 2.0, 0.2, art.secondary.lightened(0.15))
		"boa":
			for k in 7:
				sphere(node, Vector3(-size.x / 2.0 + k * size.x / 6.0, 1.15 - absf(k - 3) * 0.12, 0), 0.24, PINK)
			box(node, Vector3(-size.x / 2.0 - 0.1, 1.3, 0), Vector3(0.12, 0.5, 0.12), CHROME)
		"cage":
			_cage(node, size, art)
		"tube":
			cylinder(node, Vector3(0, size.y / 2.0, 0), size.x / 2.0, size.y, BRASS)
			for k in 4:
				cylinder(node, Vector3(0, 1.0 + k * 3.5, 0), size.x / 2.0 + 0.12, 0.25, BRASS.darkened(0.3))
			label(node, "UP ↑", Vector3(0, 3.2, size.z / 2.0 + 0.1), 140, PAPER, INK)
		"chalkboard":
			box(node, Vector3(0, 2.8, 0), size, Color("1c2620"))
			box(node, Vector3(0, 2.8 - size.y / 2.0 - 0.1, 0.1), Vector3(size.x, 0.2, 0.4), Color("6b4a2c"))
			label(node, "SEQUIN FUND\n41 MILLION OF 50", Vector3(0, 2.8, size.z / 2.0 + 0.05), 88, PAPER.darkened(0.05), Color(0, 0, 0, 0))
		"roulette":
			box(node, Vector3(0, size.y / 2.0, 0), size, art.secondary.darkened(0.25))
			box(node, Vector3(0, size.y + 0.02, 0), Vector3(size.x - 0.5, 0.04, size.z - 0.5), FELT)
			var wheel := cylinder(node, Vector3(size.x / 2.0 - 1.6, size.y + 0.15, 0), 1.2, 0.3, Color("5a3a22"))
			wheel.name = "Wheel"
			for k in 8:
				var a := TAU * k / 8.0
				box(wheel, Vector3(cos(a) * 0.8, 0.17, sin(a) * 0.8), Vector3(0.35, 0.04, 0.35),
					art.secondary if k % 2 == 0 else INK.lightened(0.1))
			# The wire to the croupier's shoe, and the scuff at 17.
			box(node, Vector3(size.x / 2.0 - 1.6, 0.01, size.z / 2.0 + 1.0), Vector3(0.06, 0.02, 2.0), INK)
		"card_table":
			cylinder(node, Vector3(0, size.y / 2.0, 0), size.x / 2.0, size.y, art.secondary.darkened(0.25))
			cylinder(node, Vector3(0, size.y + 0.02, 0), size.x / 2.0 - 0.3, 0.04, FELT)
			cylinder(node, Vector3(0.6, size.y + 0.3, 0.4), 0.18, 0.5, CHROME.lerp(PAPER, 0.5), true)
			box(node, Vector3(-0.5, size.y + 0.06, -0.3), Vector3(0.6, 0.08, 0.9), PAPER)
			box(node, Vector3(-size.x / 2.0 - 0.8, 1.1, 0), Vector3(1.0, 2.2, 1.2), art.secondary)
			label(node, "RESERVED", Vector3(0, size.y + 0.9, 0), 110, PAPER, INK)


static func _slot(node: Node3D, size: Vector3, art: MapArt, lucky: bool) -> void:
	var cabinet := art.secondary if not lucky else art.secondary.lightened(0.1)
	box(node, Vector3(0, size.y / 2.0, 0), size, cabinet)
	box(node, Vector3(0, size.y + 0.15, 0), Vector3(size.x * 0.8, 0.3, size.z * 0.8), BRASS)
	# The window and its three reels: lemons.
	box(node, Vector3(0, size.y * 0.62, size.z / 2.0 + 0.02), Vector3(size.x * 0.8, size.y * 0.25, 0.04), PAPER)
	var reels := Node3D.new()
	reels.name = "Reels"
	reels.position = Vector3(0, size.y * 0.62, size.z / 2.0 + 0.06)
	node.add_child(reels)
	for k in 3:
		sphere(reels, Vector3((k - 1) * size.x * 0.25, 0, 0), size.x * 0.09, Color("f2e14b"), true)
	# The coin tray, and the handle.
	box(node, Vector3(0, size.y * 0.18, size.z / 2.0 + 0.15), Vector3(size.x * 0.7, 0.15, 0.3), BRASS.lightened(0.25 if lucky else 0.0))
	cylinder(node, Vector3(size.x / 2.0 + 0.12, size.y * 0.6, 0), 0.07, size.y * 0.4, CHROME)
	sphere(node, Vector3(size.x / 2.0 + 0.12, size.y * 0.82, 0), 0.16, art.secondary.lightened(0.3))
	if lucky:
		label(node, "THE LUCKY LADY", Vector3(0, size.y + 1.1, 0), 110, PAPER, INK)
		var sign_ := Node3D.new()
		sign_.name = "Sign"
		sign_.position = Vector3(0, size.y * 0.35, size.z / 2.0 + 0.1)
		node.add_child(sign_)
		box(sign_, Vector3.ZERO, Vector3(size.x * 1.1, 0.55, 0.05), PAPER)
		label(sign_, "OUT OF ORDER", Vector3(0, 0.1, 0.05), 40, INK, Color(0, 0, 0, 0), true)
		box(sign_, Vector3(0, 0.1, 0.06), Vector3(size.x * 0.95, 0.04, 0.01), Color("c0392b"))
		label(sign_, "STILL OUT OF ORDER", Vector3(0, -0.12, 0.05), 32, Color("c0392b"), Color(0, 0, 0, 0), true)


static func _sequin(node: Node3D, size: Vector3, art: MapArt) -> void:
	# A rocket on a gantry, wearing a disco ball the size of a bus.
	var rocket_h := size.y - size.x
	cylinder(node, Vector3(0, rocket_h / 2.0, 0), 1.4, rocket_h, CHROME.darkened(0.1))
	for side in [-1.0, 1.0]:
		box(node, Vector3(side * 1.6, 1.0, 0), Vector3(0.9, 2.0, 0.25), art.secondary)
	label(node, "SEQUIN", Vector3(0, rocket_h * 0.5, 1.45), 160, INK, Color(0, 0, 0, 0), true)
	var ball := MeshInstance3D.new()
	ball.name = "Ball"
	var mesh := SphereMesh.new()
	mesh.radius = size.x / 2.0
	mesh.height = size.x
	mesh.radial_segments = 24
	mesh.rings = 12
	ball.mesh = mesh
	ball.material_override = _disco_material()
	ball.position = Vector3(0, rocket_h + size.x / 2.0, 0)
	node.add_child(ball)
	# The gantry beside it.
	for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		box(node, Vector3(4.2 + corner.x * 0.7, size.y * 0.45, corner.y * 0.7), Vector3(0.2, size.y * 0.9, 0.2), INK.lightened(0.25))
	for k in 6:
		box(node, Vector3(4.2, 1.5 + k * 2.0, 0), Vector3(1.6, 0.15, 1.6), INK.lightened(0.25))
	box(node, Vector3(2.6, rocket_h * 0.7, 0), Vector3(1.6, 0.25, 0.4), INK.lightened(0.25))


## Mirror tiles: a checker of bright and dark squares that glints.
static func _disco_material() -> StandardMaterial3D:
	var img := Image.create(64, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 64:
			var tile := (x / 4 + y / 4) % 2 == 0
			img.set_pixel(x, y, CHROME.lightened(0.3) if tile else CHROME.darkened(0.35))
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.metallic = 0.9
	mat.roughness = 0.15
	mat.next_pass = _outline()
	return mat


static func _cage(node: Node3D, size: Vector3, art: MapArt) -> void:
	box(node, Vector3(0, 0.6, 0), Vector3(size.x, 1.2, size.z), art.secondary.darkened(0.3))
	box(node, Vector3(0, size.y, 0), Vector3(size.x, 0.25, size.z), BRASS)
	label(node, "CASHIER", Vector3(0, size.y + 0.7, size.z / 2.0), 120, PAPER, INK)
	# Bars along the front: the middle ones bent outward. Something got out.
	var bars := 12
	for k in bars:
		var x := -size.x / 2.0 + 0.4 + k * (size.x - 0.8) / float(bars - 1)
		var bar := cylinder(node, Vector3(x, 1.2 + (size.y - 1.2) / 2.0, size.z / 2.0), 0.05, size.y - 1.2, BRASS)
		if k >= 5 and k <= 7:
			var lean := (k - 6) * 0.25
			bar.rotation = Vector3(-0.45, 0.0, lean)
			bar.position.z += 0.35


## A box with a comic ink outline.
static func box(parent: Node3D, at: Vector3, box_size: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = box_size
	return _add(parent, mesh, at, color)


static func cylinder(parent: Node3D, at: Vector3, radius: float, height: float, color: Color, glow := false) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	return _add(parent, mesh, at, color, glow)


static func sphere(parent: Node3D, at: Vector3, radius: float, color: Color, glow := false) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 12
	mesh.rings = 6
	return _add(parent, mesh, at, color, glow)


## Lettering in the room: signs face the camera; lettering painted on a
## board (painted = true) stays flat on it.
static func label(parent: Node3D, text: String, at: Vector3, font_size: int, color: Color, outline: Color, painted := false) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.position = at
	l.font_size = font_size
	l.pixel_size = 0.006
	l.modulate = color
	l.outline_modulate = outline
	l.outline_size = 14 if outline.a > 0.0 else 0
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED if painted else BaseMaterial3D.BILLBOARD_ENABLED
	l.double_sided = true
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(l)
	return l


static func _add(parent: Node3D, mesh: Mesh, at: Vector3, color: Color, glow := false) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.85
	if glow:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 0.6
	mat.next_pass = _outline()
	m.material_override = mat
	m.position = at
	parent.add_child(m)
	return m


static func _outline() -> StandardMaterial3D:
	var outline := StandardMaterial3D.new()
	outline.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	outline.albedo_color = INK
	outline.cull_mode = BaseMaterial3D.CULL_FRONT
	outline.grow = true
	outline.grow_amount = 0.06
	return outline
