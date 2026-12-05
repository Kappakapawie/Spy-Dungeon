class_name LairRoom
extends SubViewportContainer
## The 2.5D lair (spec 004, decision 0058): a 3D room with floor, walls,
## props and light, seen from an angled camera that zooms, Evil Genius-style.
## Characters are cutout puppets (CutoutRig) standing in it as flat cut-outs
## that always face the camera, so nearer ones are drawn in front. Until the
## creator's drawings arrive in art/cutouts/characters/ they are the little
## plain-shape stand-in men.
##
## The fight view stays the seam: it hands the room the fight each frame
## (sync), each event and its moments to act out (animate), animation time
## (advance), says what to frame (frame), and asks where things are on
## screen (screen_point) to draw its labels and captions on top. The room reads the
## encounter only; it never changes it.

## The room's floor in sim units (x across, y into the room): the fight's arena
## (Encounter.ARENA) with the walls a unit outside it.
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
## ...but never further than this, so a beat is a close-up.
const PUSH_DISTANCE := 11.0
## A character's height in sim units before its look's scale.
const AGENT_HEIGHT := 2.8
const ENEMY_HEIGHT := 3.0
const BOSS_HEIGHT := 1.15
const WALL_HEIGHT := 5.0
const PROP_HEIGHT := 1.2
## A puppet moving more than this (sim units) between frames is walking.
const WALK_STEP := 0.01
## How far a big hit knocks a puppet back, and a knockout slides it, in sim
## units; it shuffles back at this speed. Looks only: the sim position stays.
const KNOCKBACK := 1.4
const KNOCKOUT_SLIDE := 1.0
const KNOCK_RETURN := 1.5
## A body flung into the lair's reactive prop flies this fast (units/s).
const FLING_SPEED := 22.0
## Coins from a jackpot, and how they fall.
const JACKPOT_COINS := 36
const GRAVITY := 22.0
const JACKPOT_LIGHT := 1.8
## The sign drops off this long after the jackpot.
const SIGN_DROP := 1.6
## The runaway spotlight wanders to someone new this often, at this speed.
const SPOT_HOLD := 3.5
const SPOT_SPEED := 5.0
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
var _rigs: Dictionary = {}  # unit id -> CutoutRig
var _last_sim: Dictionary = {}  # unit id -> Vector2
var _knock: Dictionary = {}  # unit id -> Vector3
var _knock_home: Dictionary = {}  # unit id -> bool: shuffles back
var _fling: Dictionary = {}  # unit id -> Vector3: where a flung body lands
var _jobs: Dictionary = {}  # unit id -> job pose, until the agents burst in
var _pieces: Dictionary = {}  # dressing id -> Node3D
var _gag: Dictionary = {}  # {prop, t, coins: [{node, v}], light, sign}
var _spot_aim := Vector3.ZERO
var _spot_t := 0.0
var _gag_rng := RandomNumberGenerator.new()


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
	_rigs.clear()
	_knock.clear()
	_knock_home.clear()
	_last_sim.clear()
	_rings.clear()
	_zones.clear()
	_fling.clear()
	_jobs.clear()
	_gag = {}
	_spot_t = 0.0
	_gag_rng.seed = 7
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
	_pieces = LairDressing.build(world, art.map_id, art)
	if _pieces.is_empty():
		for r in art.props:
			_box(Vector3(r.get_center().x, PROP_HEIGHT / 2.0, r.get_center().y), Vector3(r.size.x, PROP_HEIGHT, r.size.y),
				art.color_for("prop"))
	if _pieces.has("spotlight"):
		_spot_aim = floor_point((LairDressing.piece(art.map_id, "spotlight")["at"] as Vector2) + Vector2(0, -7))
		_aim_spot()


## A piece of the lair's dressing by id, or null.
func prop(id: String) -> Node3D:
	return _pieces.get(id)


## Puts a henchman at their job (a job pose from the story bible) until the
## agents burst in.
func set_job(id: String, pose: String) -> void:
	_jobs[id] = pose
	if _rigs.has(id):
		(_rigs[id] as CutoutRig).state = pose


## The agents burst in: everyone at a job jumps out of their skin.
func startle() -> void:
	for id in _jobs:
		if _rigs.has(id):
			var rig: CutoutRig = _rigs[id]
			rig.state = "idle"
			rig.play("startle")
	_jobs.clear()


## The lair's running joke: the fallen unit flies into the prop, and the prop
## plays its gag when the body lands. Looks only.
func play_gag(gag: LairGag, unit_id: String, enc: Encounter) -> void:
	var node := prop(gag.prop)
	if node == null:
		return
	var delay := 0.0
	var u := enc.unit(unit_id)
	if u != null and _rigs.has(unit_id):
		var to := gag.at + (u.position - gag.at).normalized() * 1.3
		_fling[unit_id] = floor_point(to - u.position)
		_knock_home[unit_id] = false
		delay = (to - u.position - Vector2(knock_offset(unit_id).x, knock_offset(unit_id).z)).length() / FLING_SPEED
	_gag = {"prop": gag.prop, "t": -delay, "coins": [], "light": null, "sign": node.get_node_or_null("Sign")}


## Seconds since the gag went off (negative while the body is in the air),
## or -INF when no gag is playing.
func gag_time() -> float:
	return float(_gag["t"]) if not _gag.is_empty() else -INF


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
		target_distance = minf(target_distance / BEAT_PUSH, PUSH_DISTANCE)
		centre = push_target
	# Look at chest height, so the fight sits in the middle of the screen.
	# The team frames step aside during a beat, so a close-up needs no raise.
	var raise := 0.0 if push_target is Vector2 else target_distance * FOCUS_RAISE
	var focus := floor_point(centre, AGENT_HEIGHT * 0.5) + Vector3(0.0, 0.0, raise)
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


## Places every unit of the fight at its (interpolated) sim position and sets
## each puppet's looping state: walking, winding up a cast, dizzy, down.
## flashes: unit id -> seconds of hit flash left.
func sync(enc: Encounter, positions: Dictionary, flashes: Dictionary, player_id: String) -> void:
	for u in enc.units:
		var b: Sprite3D = _billboards.get(u.id)
		if b == null:
			b = _add_unit(u, player_id)
		var sim: Vector2 = positions.get(u.id, u.position)
		var at := floor_point(sim)
		var rig: CutoutRig = _rigs[u.id]
		var alive := u.is_alive()
		if not alive and rig.state != "down" and not CutoutRig.FALLS.has(rig.action):
			rig.play("boss_death" if u.is_boss else "knockout")
		elif alive and rig.state == "down" and rig.action != "get_up":
			rig.play("get_up")
		if alive and _jobs.has(u.id):
			rig.state = str(_jobs[u.id])
		elif alive and rig.state != "down":
			var moved := sim.distance_to(_last_sim.get(u.id, sim)) > WALK_STEP
			if u.is_disabled():
				rig.state = "dizzy"
			elif u.casting != null:
				rig.state = "wind_up"
			else:
				rig.state = "walk" if moved else "idle"
			if u.current_target != null and absf(u.current_target.position.x - sim.x) > 0.3:
				rig.facing = 1 if u.current_target.position.x > sim.x else -1
		_last_sim[u.id] = sim
		# A knocked-back puppet stops at the wall too.
		var shown := sim + Vector2(knock_offset(u.id).x, knock_offset(u.id).z)
		b.position = floor_point(Encounter.inside_arena(shown))
		b.modulate = Color.WHITE.lerp(Color(1.8, 1.8, 1.8), 0.8) if flashes.has(u.id) else Color.WHITE
		rig.modulate = Color.WHITE if alive else Color(0.55, 0.55, 0.6)
		var ring: MeshInstance3D = _rings[u.id]
		ring.position = at + Vector3(0.0, 0.02, 0.0)
		ring.visible = alive
	_sync_zones(enc)


## Plays the over-the-top reactions to one fight event and the moments the
## fight reading made of it: attacks (a punch up close, a shot from range),
## support casts, flinches, knockbacks on big hits, slapstick knockouts and
## hammy boss deaths, getting back up. Looks only: the fight never waits.
func animate(e: Dictionary, made: Array, enc: Encounter) -> void:
	var src := enc.unit(str(e.get("source", "")))
	var dst := enc.unit(str(e.get("target", "")))
	match str(e.get("type", "")):
		"ability_used":
			if src == null or not _rigs.has(src.id):
				return
			var ab := _ability(src, str(e.get("ability", "")))
			if ab != null and ab.cast_time > 0.0:
				return  # the wind-up loops while it casts; the release plays on its hit
			if dst == null or dst == src or dst.team == src.team:
				_rigs[src.id].play("support")
			else:
				_attack(src, dst)
		"damage":
			if dst == null or not _rigs.has(dst.id):
				return
			if src != null and src != dst and _rigs.has(src.id):
				var ab := _ability(src, str(e.get("ability", "")))
				if str(e.get("ability", "")) == "attack" or (ab != null and ab.cast_time > 0.0):
					_attack(src, dst)
			var big := made.any(func(m): return str(m["kind"]) == "big_hit" and str(m["target"]) == dst.id)
			if big:
				_rigs[dst.id].play("knockback")
				_knock_back(dst, src, KNOCKBACK)
			elif _rigs[dst.id].action == "" or _rigs[dst.id].action == "idle":
				_rigs[dst.id].play("hurt")
		"heal":
			if src != null and dst != null and src != dst and _rigs.has(src.id):
				var ab := _ability(src, str(e.get("ability", "")))
				if ab != null and ab.cast_time > 0.0:
					_rigs[src.id].play("support")
		"downed", "defeated":
			if dst != null and _rigs.has(dst.id):
				_rigs[dst.id].play("boss_death" if dst.is_boss else "knockout")
				_knock_back(dst, src, KNOCKOUT_SLIDE)
				_knock_home.erase(dst.id)
		"revived":
			if dst != null and _rigs.has(dst.id):
				_rigs[dst.id].play("get_up")
				_knock_home[dst.id] = true


## Moves the puppets on: dt is animation time (the view slows it in beats and
## stops it on pause). Knocked-back puppets shuffle back to where they stand.
func advance(dt: float) -> void:
	for id in _rigs:
		(_rigs[id] as CutoutRig).advance(dt)
	for id in _fling.keys():
		_knock[id] = knock_offset(id).move_toward(_fling[id], dt * FLING_SPEED)
		if (_knock[id] as Vector3).is_equal_approx(_fling[id]):
			_fling.erase(id)
	_advance_gag(dt)
	_advance_spot(dt)
	for id in _knock.keys():
		if _knock_home.get(id, true):
			_knock[id] = (_knock[id] as Vector3).move_toward(Vector3.ZERO, dt * KNOCK_RETURN)
			if (_knock[id] as Vector3).is_zero_approx():
				_knock.erase(id)


## A unit's puppet, or null.
func rig(id: String) -> CutoutRig:
	return _rigs.get(id)


## How far a unit's puppet has been knocked from where it stands.
func knock_offset(id: String) -> Vector3:
	return _knock.get(id, Vector3.ZERO)


func _advance_gag(dt: float) -> void:
	if _gag.is_empty():
		return
	var before := float(_gag["t"])
	_gag["t"] = before + dt
	var t := float(_gag["t"])
	var node := prop(str(_gag["prop"]))
	if before < 0.0 and t >= 0.0:
		_jackpot(node)
	if t < 0.0:
		return
	for c in _gag["coins"]:
		var coin: MeshInstance3D = c["node"]
		if coin.position.y <= 0.04 and (c["v"] as Vector3).y <= 0.0:
			continue
		c["v"] = (c["v"] as Vector3) + Vector3(0, -GRAVITY * dt, 0)
		coin.position += (c["v"] as Vector3) * dt
		coin.rotation.x += dt * 9.0
		if coin.position.y <= 0.04:
			coin.position.y = 0.04
			coin.rotation = Vector3(0, coin.rotation.y, 0)
			var v: Vector3 = c["v"]
			c["v"] = Vector3(v.x * 0.4, -v.y * 0.3, v.z * 0.4) if absf(v.y) > 3.0 else Vector3.ZERO
	var light: OmniLight3D = _gag["light"]
	if light != null:
		light.visible = t < JACKPOT_LIGHT
		light.light_energy = 4.0 if int(t * 10.0) % 2 == 0 else 0.5
	var reels := node.get_node_or_null("Reels") if node != null else null
	if reels != null:
		var spinning := t < JACKPOT_LIGHT
		for k in reels.get_child_count():
			var lemon := (reels.get_child(k) as MeshInstance3D).material_override as StandardMaterial3D
			var colors := [Color("e74c3c"), Color("f4ecd8"), Color("9b59b6")]
			lemon.albedo_color = colors[(int(t * 14.0) + k) % 3] if spinning else Color("f2e14b")
	var sign_: Node3D = _gag["sign"]
	if sign_ != null and t >= SIGN_DROP:
		sign_.position.y = move_toward(sign_.position.y, 0.05, dt * 9.0)
		sign_.rotation.x = move_toward(sign_.rotation.x, -PI / 2.0, dt * 8.0)
		sign_.position.z = move_toward(sign_.position.z, 1.4, dt * 4.0)
	var word: Label3D = _gag.get("word")
	if word != null:
		word.visible = t < JACKPOT_LIGHT + 0.6
		var pop := 1.0 + 0.6 * clampf(1.0 - t / 0.15, 0.0, 1.0)
		word.scale = Vector3.ONE * pop
		word.position.y = 4.2 + t * 0.4


## JACKPOT: bells, lights and a fountain of coins.
func _jackpot(node: Node3D) -> void:
	if node == null:
		return
	var light := OmniLight3D.new()
	light.light_color = Color("ffd23f")
	light.omni_range = 9.0
	light.position = Vector3(0, 2.6, 1.0)
	node.add_child(light)
	_gag["light"] = light
	var word := LairDressing.label(node, "JACKPOT!", Vector3(0, 4.2, 0.6), 260, _art.color_for("loot"), INK)
	word.outline_size = 40
	word.no_depth_test = true
	word.render_priority = 10
	word.outline_render_priority = 9
	_gag["word"] = word
	var coins: Array = []
	for k in JACKPOT_COINS:
		var coin := LairDressing.cylinder(world, node.position + Vector3(0, 1.0, 0.7), 0.17, 0.05, _art.color_for("loot"), true)
		# Up and out to the sides, so the coins land around her, not on the camera.
		var side := _gag_rng.randf_range(-7.0, 7.0)
		coins.append({"node": coin, "v": Vector3(side, _gag_rng.randf_range(7.0, 13.0), _gag_rng.randf_range(-3.5, 1.5))})
	_gag["coins"] = coins


## The runaway spotlight: Lenny is asleep, so it wanders from one person to
## the next, never the one it's meant to follow.
func _advance_spot(dt: float) -> void:
	if not _pieces.has("spotlight"):
		return
	_spot_t += dt
	var targets: Array = []
	for id in _last_sim:
		if _rigs.has(id) and (_rigs[id] as CutoutRig).state != "down" and not _is_boss_rig(id):
			targets.append(id)
	if targets.is_empty():
		return
	targets.sort()
	var who := str(targets[int(_spot_t / SPOT_HOLD) % targets.size()])
	var goal := floor_point(_last_sim[who]) + knock_offset(who)
	_spot_aim = _spot_aim.move_toward(goal, dt * SPOT_SPEED)
	_aim_spot()


func _is_boss_rig(id: String) -> bool:
	var b: Sprite3D = _billboards.get(id)
	return b != null and b.has_meta("boss")


func _aim_spot() -> void:
	var spot := _pieces["spotlight"].get_node_or_null("Spot") as SpotLight3D
	if spot != null and spot.is_inside_tree() and not spot.global_position.is_equal_approx(_spot_aim):
		spot.look_at(_spot_aim)


func _attack(src: SimUnit, dst: SimUnit) -> void:
	var rig: CutoutRig = _rigs[src.id]
	if rig.action == "punch" or rig.action == "shoot":
		return
	if absf(dst.position.x - src.position.x) > 0.3:
		rig.facing = 1 if dst.position.x > src.position.x else -1
	rig.play("shoot" if src.distance_to(dst) > Encounter.MELEE_RANGE + 0.5 else "punch")


func _knock_back(dst: SimUnit, src: SimUnit, distance_: float) -> void:
	var away := Vector2.LEFT * float(_rigs[dst.id].facing)
	if src != null and src != dst and src.position.distance_to(dst.position) > 0.01:
		away = (dst.position - src.position).normalized()
	_knock[dst.id] = knock_offset(dst.id) + floor_point(away * distance_)
	if not _knock_home.has(dst.id):
		_knock_home[dst.id] = true


func _ability(u: SimUnit, id: String) -> SimAbility:
	for ab in u.abilities:
		if ab.id == id:
			return ab
	return null


## The folder the creator's drawings for a unit go in: its name in snake
## case without "The" ("Casino Heavy" -> casino_heavy, "The Dancer" -> dancer).
static func art_folder(u: SimUnit) -> String:
	var name := u.display_name.to_lower().trim_prefix("the ")
	var out := ""
	for c in name:
		out += c if (c >= "a" and c <= "z") or (c >= "0" and c <= "9") else "_"
	return out.strip_edges().trim_suffix("_")


## A burning-ground disc on the floor, by zone index.
func zone(i: int) -> MeshInstance3D:
	return _zones[i] if i < _zones.size() else null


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
	if u.is_boss:
		b.set_meta("boss", true)
	var color := _team_color(u)
	# The puppet plays in its own small canvas, shown on the cut-out.
	var stage := SubViewport.new()
	stage.size = CutoutRig.CANVAS
	stage.transparent_bg = true
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	world.add_child(stage)
	var rig := CutoutRig.new()
	var drawn := CutoutRig.folder_parts(CutoutCheck.ROOT + "/" + art_folder(u))
	rig.build(drawn if not drawn.is_empty() else CutoutRig.stand_in_parts(color, _look_for(u)))
	stage.add_child(rig)
	_rigs[u.id] = rig
	b.texture = stage.get_texture()
	b.pixel_size = height_of(u) / CutoutRig.FIGURE_HEIGHT
	b.offset = Vector2(0.0, CutoutRig.CANVAS.y / 2.0 - (CutoutRig.CANVAS.y - CutoutRig.FEET.y))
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


func _sync_zones(enc: Encounter) -> void:
	while _zones.size() < enc.zones.size():
		var z := MeshInstance3D.new()
		var disc := CylinderMesh.new()
		disc.height = 0.03
		z.mesh = disc
		z.material_override = _flat(Color(_art.color_for("danger"), 0.4))
		# An ink rim, the comic outline of burning ground.
		var rim := MeshInstance3D.new()
		rim.name = "Rim"
		rim.mesh = CylinderMesh.new()
		(rim.mesh as CylinderMesh).height = 0.02
		rim.material_override = _flat(INK)
		rim.position.y = -0.01
		z.add_child(rim)
		world.add_child(z)
		_zones.append(z)
	for i in _zones.size():
		var z := _zones[i]
		z.visible = i < enc.zones.size()
		if z.visible:
			var radius := float(enc.zones[i]["radius"])
			(z.mesh as CylinderMesh).top_radius = radius
			(z.mesh as CylinderMesh).bottom_radius = radius
			var rim := z.get_node("Rim") as MeshInstance3D
			(rim.mesh as CylinderMesh).top_radius = radius + 0.25
			(rim.mesh as CylinderMesh).bottom_radius = radius + 0.25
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
