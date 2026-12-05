class_name FightView
extends Control
## Emitted in run mode when the fight is over, a moment after the banner.
signal fight_finished(enc: Encounter)
## Watches one encounter play out, top-down. Draws only what the simulation
## says; it holds no game rules.
##
## Looks come from editable resources: the map's palette and floor from
## res://art/maps/ (MapArt), each unit's silhouette or sprite from
## res://art/looks/ (UnitLook), and the comic ink shader on the ComicInk node.
## Captions and the HUD are drawn on the Overlay node, above the ink.
##
## Command-line options (after "--"): --speed=N, --seed=N, --log, --level=N
## (start the player's agent at level N with its choices open), --debrief
## (open the debrief with sample loot), --boss=<id from Bosses.IDS>.

## The camera keeps the fight in this screen area and zooms to fit it.
const VIEW_AREA := Rect2(40.0, 80.0, 1380.0, 680.0)
const MIN_ZOOM := 14.0
const MAX_ZOOM := 34.0
const CAMERA_SMOOTHING := 3.0
## The lair floor in world units; big enough for kiting in boss fights.
const ROOM := Rect2(-66.0, -34.0, 104.0, 68.0)
const SPEEDS: Array[float] = [0.0, 1.0, 2.0, 4.0]
const SPEED_LABELS: Array[String] = ["Pause", "1×", "2×", "4×"]
const CAPTION_SECONDS := 1.6
const FLASH_SECONDS := 0.15
const MAX_CAPTIONS_PER_UNIT := 2

## Seconds between held frames, so crits don't stutter the fight; bigger
## moments (priority 3 and up) hold anyway.
const HOLD_COOLDOWN := 1.2
## How far the colours split on a big hit, and how fast that settles.
const MISREGISTER_KICK := 5.0
## Beats: letterbox bars ease in and out over this long, the accent flash
## lasts this long, the camera pushes in this much on the target.
const BEAT_EASE := 0.2
const BEAT_FLASH_SECONDS := 0.18
const BEAT_PUSH := 1.4
const LETTERBOX := 70.0
const MISREGISTER_DECAY := 14.0

const INK := Color("0b0b0e")
const PAPER := Color("f4ecd8")
## Role colours are for the team frames under the map only; on the map every
## agent is drawn in the accent (60/30/10).
const ROLE_COLORS := {
	"tank": Color("3d7bd9"),
	"healer": Color("3fbf6a"),
	"dps": Color("e0553a"),
	"enemy": Color("8f8fa0"),
}
const RESOURCE_COLORS := {
	SimUnit.ResourceKind.MANA: Color("4a8fe7"),
	SimUnit.ResourceKind.FOCUS: Color("e8c547"),
	SimUnit.ResourceKind.ADRENALINE: Color("d9463b"),
}

## Experience for each enemy defeated.
const XP_PER_KILL := 100
## Chance that a defeated enemy drops a world item.
const DROP_CHANCE := 0.4

var encounter: Encounter
var progress := AgentProgress.new("infiltrator", "dps", 1)
var _level_panel: LevelUpPanel
var _backdrop: ColorRect
var _debrief: DebriefPanel
var _fight_loot: Array = []
var _fights_played := 0
## Empty for the trash fight, or a boss id from Bosses.IDS.
var boss_id := ""
## Run mode: play run_setup and report back through fight_finished instead of
## handling loot and choices here.
var run_mode := false
var run_setup: Dictionary = {}
var run_title := ""
var player_id := FirstPlayable.PLAYER_ID
var rng_seed := 1
## Which map to draw: a lair id, or empty to pick from the fight.
var map_id := ""
## The map's look; set before adding the view to override the map's file.
var map_art: MapArt
var speed := 2.0
var _zoom := 18.0
var _camera_center := Vector2(-15.0, 0.0)

var _accumulator := 0.0
var _previous_positions: Dictionary = {}
var _event_cursor := 0
var _captions: Array[Dictionary] = []  # {text, unit, age, big}
var _flashes: Dictionary = {}  # unit id -> seconds left
var _captioned_always_rules: Dictionary = {}
var _font: Font
var _hold := 0.0
var _hold_priority := 0
var _hold_cooldown := 0.0
var _misregister := 0.0
## Cinematic beats (spec 003, ticket 09): the director picks them, the view
## slows the fight, draws letterbox bars, pushes in and shows the agents.
var _director: CinematicDirector
var _beat: Dictionary = {}
var _beat_left := 0.0
var _beat_flash := 0.0
var _letterbox := 0.0
@onready var _ink: ColorRect = $ComicInk
@onready var _overlay: Control = $Overlay

var _log_panel: PanelContainer
var _log: RichTextLabel
var _speed_buttons: Array[Button] = []
var _banner: Label
var _restart: Button


func _ready() -> void:
	_font = ThemeDB.fallback_font
	_overlay.draw.connect(_draw_overlay)
	_build_hud()
	_parse_args()
	if map_art == null:
		map_art = MapArt.for_map(_pick_map())
	_ink.material = (_ink.material as ShaderMaterial).duplicate()
	_ink.material.set_shader_parameter("halftone", map_art.halftone)
	_ink.material.set_shader_parameter("ink_color", map_art.ink)
	start_fight()


func _pick_map() -> String:
	if map_id != "":
		return map_id
	for l in Missions.lairs():
		if (l["bosses"] as Array).has(boss_id):
			return str(l["id"])
	return "test_fight"


## Seconds left on the current held frame.
func held_seconds() -> float:
	return _hold


## The beat playing now, or {}.
func cinematic_beat() -> Dictionary:
	return _beat if _beat_left > 0.0 else {}


func has_caption(text: String) -> bool:
	for c in _captions:
		if str(c["text"]) == text:
			return true
	return false


func start_fight() -> void:
	if run_mode:
		encounter = Encounter.new(run_setup, rng_seed)
	elif boss_id != "":
		encounter = Encounter.new(Bosses.fight(boss_id, progress.level, progress), rng_seed)
	else:
		encounter = Encounter.new(FirstPlayable.setup(FirstPlayable.DIFFICULTY, progress), rng_seed)
	_accumulator = 0.0
	_event_cursor = 0
	_captions.clear()
	_flashes.clear()
	_captioned_always_rules.clear()
	_hold = 0.0
	_hold_priority = 0
	_hold_cooldown = 0.0
	_director = CinematicDirector.from_encounter(encounter)
	_beat = {}
	_beat_left = 0.0
	_beat_flash = 0.0
	_letterbox = 0.0
	_log.clear()
	_banner.visible = false
	_restart.visible = false
	_snapshot_positions()
	_update_camera(1.0, true)
	_set_speed(speed)


func _parse_args() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--speed="):
			speed = float(arg.get_slice("=", 1))
		elif arg.begins_with("--seed="):
			rng_seed = int(arg.get_slice("=", 1))
		elif arg == "--log":
			_log_panel.visible = true
		elif arg.begins_with("--level="):
			var target := clampi(int(arg.get_slice("=", 1)), 1, AgentProgress.MAX_LEVEL)
			while progress.level < target:
				progress.gain_xp(AgentProgress.xp_for_next(progress.level))
			if progress.has_pending_choices():
				call_deferred("_open_level_panel")
		elif arg.begins_with("--boss="):
			boss_id = arg.get_slice("=", 1)
		elif arg == "--debrief":
			var rng := RandomNumberGenerator.new()
			rng.seed = 99
			for i in 3:
				var item := Items.generate(rng, progress.level, Items.RARITIES[i + 1])
				progress.pick_up(item)
				_fight_loot.append(item)
			call_deferred("_open_debrief")


func _process(delta: float) -> void:
	_hold_cooldown = maxf(0.0, _hold_cooldown - delta)
	_beat_left = maxf(0.0, _beat_left - delta)
	_beat_flash = maxf(0.0, _beat_flash - delta)
	_letterbox = move_toward(_letterbox, 1.0 if _beat_left > 0.0 else 0.0, delta / BEAT_EASE)
	if _hold > 0.0:
		# A held frame: the fight waits a beat so the moment lands.
		_hold = maxf(0.0, _hold - delta)
		if _hold == 0.0:
			_hold_priority = 0
	elif encounter.outcome == Encounter.Outcome.ONGOING and speed > 0.0:
		# A beat plays the fight in slow motion.
		_accumulator += delta * speed * (CinematicDirector.SLOW if _beat_left > 0.0 else 1.0)
		while _accumulator >= Encounter.TICK and encounter.outcome == Encounter.Outcome.ONGOING and _hold == 0.0:
			_snapshot_positions()
			encounter.step()
			_accumulator -= Encounter.TICK
			_consume_events()
	_misregister = maxf(0.0, _misregister - delta * MISREGISTER_DECAY)
	_ink.material.set_shader_parameter("misregister", _misregister)
	for c in _captions:
		c["age"] = float(c["age"]) + delta
	var alive_captions: Array[Dictionary] = []
	for c in _captions:
		if float(c["age"]) < CAPTION_SECONDS:
			alive_captions.append(c)
	_captions = alive_captions
	_update_camera(delta, false)
	for unit_id in _flashes.keys():
		_flashes[unit_id] = float(_flashes[unit_id]) - delta
		if float(_flashes[unit_id]) <= 0.0:
			_flashes.erase(unit_id)
	queue_redraw()
	_overlay.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo:
		match key.keycode:
			KEY_SPACE:
				_set_speed(1.0 if speed == 0.0 else 0.0)
			KEY_1:
				_set_speed(1.0)
			KEY_2:
				_set_speed(2.0)
			KEY_3, KEY_4:
				_set_speed(4.0)
			KEY_L:
				_log_panel.visible = not _log_panel.visible


func _set_speed(value: float) -> void:
	speed = value
	for i in _speed_buttons.size():
		_speed_buttons[i].button_pressed = is_equal_approx(SPEEDS[i], value)


# --- Events ------------------------------------------------------------------

func _consume_events() -> void:
	while _event_cursor < encounter.events.size():
		var e := encounter.events[_event_cursor]
		_event_cursor += 1
		if FightLog.is_notable(e, encounter, player_id):
			var text := FightLog.line(e, encounter)
			if text != "":
				_log.push_color(FightLog.color(e, encounter, player_id))
				_log.add_text(text + "\n")
				_log.pop()
		# The reading says what happened; the director and key moments decide
		# how it shows.
		var made := _director.reading.feed(e)
		var beat := _director.take(made)
		if not beat.is_empty():
			_start_beat(beat)
		for m in made:
			var moment := KeyMoments.of(m)
			# A beat replaces the caption and held frame for its moment.
			if not moment.is_empty() and _beat_left <= 0.0:
				_add_caption(str(moment["text"]), str(m["target"]), true)
				_hold_on(moment)
		match str(e["type"]):
			"rule_fired":
				if str(e["source"]) == player_id and _should_caption_rule(int(e["rule"])):
					var label := str(e.get("label", ""))
					_add_caption("Rule %d: %s" % [int(e["rule"]) + 1, label], player_id, false)
			"damage":
				_flashes[str(e["target"])] = FLASH_SECONDS
			"victory":
				if run_mode:
					_show_banner("FIGHT WON")
					_finish_run_fight()
				else:
					var xp := XP_PER_KILL * encounter.events_of_type("defeated").size()
					var levels := progress.gain_xp(xp)
					_show_banner("MISSION SUCCESS  ·  +%d XP" % xp + ("  ·  LEVEL UP!" if levels > 0 else ""))
					_roll_loot()
					if progress.has_pending_choices():
						_open_level_panel()
					else:
						_open_debrief()
			"wipe":
				_show_banner("TEAM WIPED")
				if run_mode:
					_finish_run_fight()
			"timeout":
				_show_banner("OUT OF TIME")
				if run_mode:
					_finish_run_fight()


## Starts a cinematic beat: no text, the moment's captions and hold give way.
func _start_beat(beat: Dictionary) -> void:
	_beat = beat
	_beat_left = float(beat["seconds"])
	_beat_flash = BEAT_FLASH_SECONDS
	_hold = 0.0
	_hold_priority = 0
	for i in range(_captions.size() - 1, -1, -1):
		if bool(_captions[i]["big"]) and float(_captions[i]["age"]) < BEAT_EASE:
			_captions.remove_at(i)
	_misregister = MISREGISTER_KICK


## Holds the frame for a key moment, unless one was held a moment ago (big
## moments hold anyway, and a bigger one stretches a hold in progress).
func _hold_on(moment: Dictionary) -> void:
	var priority := int(moment["priority"])
	var seconds := float(moment["hold"])
	if _hold > 0.0:
		if priority > _hold_priority:
			_hold = maxf(_hold, seconds)
			_hold_priority = priority
		return
	if _hold_cooldown > 0.0 and priority < 3:
		return
	_hold = seconds
	_hold_priority = priority
	_hold_cooldown = HOLD_COOLDOWN
	_misregister = MISREGISTER_KICK * clampf(seconds / KeyMoments.DEATH_HOLD, 0.4, 1.0)


## Conditional rules are the player's decisions, so they get a caption every
## time. "Always" rules are the baseline rotation: captioned once only.
func _should_caption_rule(index: int) -> bool:
	var player := encounter.unit(player_id)
	if player == null or index >= player.rules.size():
		return false
	if player.rules[index].condition != SimRule.Condition.ALWAYS:
		return true
	if _captioned_always_rules.has(index):
		return false
	_captioned_always_rules[index] = true
	return true


func _add_caption(text: String, unit_id: String, big: bool) -> void:
	if big:
		# One burst per unit: the newest moment replaces the last.
		for i in range(_captions.size() - 1, -1, -1):
			if str(_captions[i]["unit"]) == unit_id and bool(_captions[i]["big"]):
				_captions.remove_at(i)
	var same_unit := 0
	for i in range(_captions.size() - 1, -1, -1):
		if str(_captions[i]["unit"]) == unit_id:
			same_unit += 1
			if same_unit >= MAX_CAPTIONS_PER_UNIT:
				_captions.remove_at(i)
	_captions.append({"text": text, "unit": unit_id, "age": 0.0, "big": big})


func _show_banner(text: String) -> void:
	_banner.text = text
	_banner.visible = true
	_restart.visible = true


func _snapshot_positions() -> void:
	for u in encounter.units:
		_previous_positions[u.id] = u.position


func _screen_position(u: SimUnit) -> Vector2:
	var current := u.position
	if encounter.outcome == Encounter.Outcome.ONGOING and _previous_positions.has(u.id):
		var t := clampf(_accumulator / Encounter.TICK, 0.0, 1.0)
		current = (_previous_positions[u.id] as Vector2).lerp(u.position, t)
	return _to_screen(current)


func _to_screen(world: Vector2) -> Vector2:
	return VIEW_AREA.get_center() + (world - _camera_center) * _zoom


## Frames everyone still in the fight, easing toward the new framing.
func _update_camera(delta: float, snap: bool) -> void:
	var points: Array[Vector2] = []
	for u in encounter.units:
		if u.is_alive() or u.team == SimUnit.Team.AGENTS:
			points.append(u.position)
	if points.is_empty():
		return
	var bounds := Rect2(points[0], Vector2.ZERO)
	for p in points:
		bounds = bounds.expand(p)
	bounds = bounds.grow_individual(8.0, 7.0, 8.0, 7.0)
	var zoom := clampf(minf(VIEW_AREA.size.x / bounds.size.x, VIEW_AREA.size.y / bounds.size.y), MIN_ZOOM, MAX_ZOOM)
	var center := bounds.get_center()
	var target := encounter.unit(str(_beat.get("target", ""))) if _beat_left > 0.0 else null
	if target != null:
		# Push in on the beat's target.
		zoom = minf(zoom * BEAT_PUSH, MAX_ZOOM * BEAT_PUSH)
		center = center.lerp(target.position, 0.6)
	var weight := 1.0 if snap else clampf(delta * CAMERA_SMOOTHING * (2.0 if _beat_left > 0.0 else 1.0), 0.0, 1.0)
	_zoom = lerpf(_zoom, zoom, weight)
	_camera_center = _camera_center.lerp(center, weight)


# --- Drawing -----------------------------------------------------------------
# The map is drawn here, under the ComicInk shader. Captions, team frames and
# the clock are drawn on the Overlay, above it.

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), map_art.dominant.darkened(0.45))
	_draw_room()
	var danger := map_art.color_for("danger")
	for z in encounter.zones:
		var center := _to_screen(z["position"])
		var r := float(z["radius"]) * _zoom
		draw_circle(center, r, Color(danger, 0.3))
		draw_arc(center, r, 0.0, TAU, 48, INK, 8.0)
		draw_arc(center, r, 0.0, TAU, 48, danger, 4.0)
		draw_arc(center, r * 0.6, 0.0, TAU, 32, Color(danger, 0.7), 3.0)
	for u in encounter.units:
		if u.team == SimUnit.Team.ENEMIES and u.is_alive() and u.current_target != null:
			draw_dashed_line(_screen_position(u), _screen_position(u.current_target), Color(danger, 0.35), 2.0, 10.0)
	# Downed units first, so the living stand on top of them.
	for u in encounter.units:
		if not u.is_alive():
			_draw_unit(u)
	for u in encounter.units:
		if u.is_alive():
			_draw_unit(u)


func _draw_overlay() -> void:
	for u in encounter.units:
		_draw_unit_labels(u)
	var stacked: Dictionary = {}
	# No text over a cinematic beat.
	for c in (_captions if _letterbox <= 0.0 else []):
		var unit_id := str(c["unit"])
		var level := int(stacked.get(unit_id, 0))
		stacked[unit_id] = level + 1
		_draw_caption(c, level)
	_draw_team_frames()
	_draw_clock()
	_draw_beat()


## The beat's look: an accent flash, letterbox bars and a comic panel with the
## agents involved (for a combo, the setup on the left and the payoff on the
## right). No text.
func _draw_beat() -> void:
	var accent := map_art.color_for("agent")
	if _beat_flash > 0.0:
		_overlay.draw_rect(Rect2(Vector2.ZERO, size), Color(accent, 0.35 * _beat_flash / BEAT_FLASH_SECONDS))
	if _letterbox <= 0.0:
		return
	var bar := LETTERBOX * ease(_letterbox, 0.5)
	_overlay.draw_rect(Rect2(0, 0, size.x, bar), INK)
	_overlay.draw_rect(Rect2(0, size.y - bar, size.x, bar), INK)
	if _beat_left <= 0.0:
		return
	var agents: Array = (_beat.get("agents", []) as Array).duplicate()
	if str(_beat.get("kind", "")) == "combo_kill":
		agents.reverse()
	var cell := 170.0
	var panel := Rect2(size.x - 60.0 - cell * agents.size() - 20.0 * (agents.size() - 1), bar + 20.0,
		cell * agents.size() + 20.0 * (agents.size() - 1), cell)
	for i in agents.size():
		var u := encounter.unit(str(agents[i]))
		var box := Rect2(panel.position + Vector2(i * (cell + 20.0), 0.0), Vector2(cell, cell))
		_overlay.draw_rect(Rect2(box.position + Vector2(6, 6), box.size), INK)
		_overlay.draw_rect(box, PAPER)
		for dot_y in range(int(box.position.y) + 8, int(box.end.y), 14):
			for dot_x in range(int(box.position.x) + 8, int(box.end.x), 14):
				_overlay.draw_circle(Vector2(dot_x, dot_y), 2.5, Color(accent, 0.35))
		if u != null:
			var look := _look_for(u)
			var outline := look.outline(cell * 0.32)
			var c := box.get_center() + Vector2(0, 6)
			var ink := PackedVector2Array()
			var body := PackedVector2Array()
			for point in outline:
				ink.append(c + point * 1.12)
				body.append(c + point)
			var shine := PackedVector2Array()
			for point in outline:
				shine.append(c + point * 0.55 + Vector2(-cell * 0.07, -cell * 0.08))
			_overlay.draw_colored_polygon(ink, INK)
			_overlay.draw_colored_polygon(body, accent)
			_overlay.draw_colored_polygon(shine, Color(accent.lightened(0.4), 0.6))
			if look.glyph != "":
				var gw := _font.get_string_size(look.glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x
				_overlay.draw_string(_font, c + Vector2(-gw / 2.0, 13.0), look.glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 36, INK)
		_overlay.draw_rect(box, INK, false, 5.0)
		if i > 0:
			# An ink arrow: the first agent hands off to the second.
			var tip := Vector2(box.position.x - 2.0, box.get_center().y)
			_overlay.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-18, -14), tip + Vector2(-18, 14)]), INK)


func _draw_room() -> void:
	var room := Rect2(_to_screen(ROOM.position), ROOM.size * _zoom)
	var floor_color := map_art.color_for("floor")
	var pattern := map_art.color_for("pattern")
	# Drop shadow, then the floor.
	draw_rect(Rect2(room.position + Vector2(14, 14), room.size), INK)
	draw_rect(room, floor_color)
	if map_art.floor_texture != null:
		draw_texture_rect(map_art.floor_texture, room, true)
	else:
		match map_art.floor_pattern:
			MapArt.Floor.CHECKER:
				_draw_checker(room, pattern)
			MapArt.Floor.PARQUET:
				_draw_parquet(room, pattern)
			MapArt.Floor.CONCRETE:
				_draw_concrete(room, pattern)
			_:
				_draw_grid(room, pattern, 4)
	for prop in map_art.props:
		var r := Rect2(_to_screen(prop.position), prop.size * _zoom)
		draw_rect(Rect2(r.position + Vector2(6, 6), r.size), Color(INK, 0.8))
		draw_rect(r, map_art.color_for("prop"))
		draw_rect(Rect2(r.position, Vector2(r.size.x, maxf(3.0, r.size.y * 0.18))), map_art.color_for("prop").lightened(0.18))
		draw_rect(r, INK, false, 3.0)
	var wall := map_art.color_for("wall")
	draw_rect(room.grow(6.0), INK, false, 10.0)
	draw_rect(room.grow(2.0), wall, false, 5.0)


func _draw_grid(room: Rect2, color: Color, step: int) -> void:
	for i in range(0, int(ROOM.size.x) + 1, step):
		var x := room.position.x + i * _zoom
		draw_line(Vector2(x, room.position.y), Vector2(x, room.end.y), color, 1.0)
	for j in range(0, int(ROOM.size.y) + 1, step):
		var y := room.position.y + j * _zoom
		draw_line(Vector2(room.position.x, y), Vector2(room.end.x, y), color, 1.0)


## Casino carpet: a two-tone check.
func _draw_checker(room: Rect2, color: Color) -> void:
	var cell := 2.0 * _zoom
	var cols := int(ceil(room.size.x / cell))
	var rows := int(ceil(room.size.y / cell))
	for i in cols:
		for j in rows:
			if (i + j) % 2 == 0:
				var r := Rect2(room.position + Vector2(i, j) * cell, Vector2(cell, cell)).intersection(room)
				draw_rect(r, color)


## Ballroom parquet: blocks of planks that turn every other block.
func _draw_parquet(room: Rect2, color: Color) -> void:
	var block := 4.0 * _zoom
	var cols := int(ceil(room.size.x / block))
	var rows := int(ceil(room.size.y / block))
	for i in cols:
		for j in rows:
			var origin := room.position + Vector2(i, j) * block
			for k in 4:
				var offset := k * block / 4.0
				var a: Vector2
				var b: Vector2
				if (i + j) % 2 == 0:
					a = origin + Vector2(0, offset)
					b = origin + Vector2(block, offset)
				else:
					a = origin + Vector2(offset, 0)
					b = origin + Vector2(offset, block)
				var clipped := _clip_line(room, a, b)
				if not clipped.is_empty():
					draw_line(clipped[0], clipped[1], color, 1.5)


## Mountain base: concrete slabs with seams and a few cracks.
func _draw_concrete(room: Rect2, color: Color) -> void:
	_draw_grid(room, color, 6)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 14:
		var start := room.position + Vector2(rng.randf() * room.size.x, rng.randf() * room.size.y)
		var end := start + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.6, 1.6) * _zoom
		draw_line(start, end, color, 2.0)


func _clip_line(room: Rect2, a: Vector2, b: Vector2) -> Array:
	var lo := Vector2(maxf(minf(a.x, b.x), room.position.x), maxf(minf(a.y, b.y), room.position.y))
	var hi := Vector2(minf(maxf(a.x, b.x), room.end.x), minf(maxf(a.y, b.y), room.end.y))
	if lo.x > hi.x or lo.y > hi.y:
		return []
	return [lo, hi]


func _look_for(u: SimUnit) -> UnitLook:
	if u.class_id != "":
		return UnitLook.for_key(u.class_id)
	return UnitLook.for_key(UnitLook.key_for_enemy(u.id))


func _color_for(u: SimUnit) -> Color:
	if u.team == SimUnit.Team.AGENTS:
		return map_art.color_for("agent")
	if Bosses.IDS.has(u.id):
		return map_art.color_for("boss")
	return map_art.color_for("enemy")


func _draw_unit(u: SimUnit) -> void:
	var p := _screen_position(u)
	var look := _look_for(u)
	var is_enemy := u.team == SimUnit.Team.ENEMIES
	var radius := _unit_radius(u)
	var color := _color_for(u)
	if not u.is_alive():
		color = color.darkened(0.65)
	if _flashes.has(u.id):
		color = color.lerp(Color.WHITE, 0.7)
	var outline := look.outline(radius)
	var shifted := PackedVector2Array()
	var thick := PackedVector2Array()
	for point in outline:
		shifted.append(p + point + Vector2(4, 5))
		thick.append(p + point * ((radius + 2.5) / radius))
	draw_colored_polygon(shifted, Color(INK, 0.75))
	if u.id == player_id and u.is_alive():
		var halo := PackedVector2Array()
		for point in outline:
			halo.append(p + point * ((radius + 10.0) / radius))
		draw_colored_polygon(halo, PAPER)
	draw_colored_polygon(thick, INK)
	if look.texture != null and u.is_alive():
		var tex_size := Vector2(radius, radius) * 2.6
		draw_texture_rect(look.texture, Rect2(p - tex_size / 2.0, tex_size), false, Color.WHITE if not _flashes.has(u.id) else Color(2, 2, 2))
	else:
		var body := PackedVector2Array()
		for point in outline:
			body.append(p + point)
		draw_colored_polygon(body, color)
		# A highlight on the upper left: the comic "light from above".
		var shine := PackedVector2Array()
		for point in outline:
			shine.append(p + point * 0.55 + Vector2(-radius * 0.22, -radius * 0.25))
		draw_colored_polygon(shine, Color(color.lightened(0.35), 0.55))
	if not u.is_alive():
		draw_line(p + Vector2(-9, -9), p + Vector2(9, 9), INK, 5.0)
		draw_line(p + Vector2(-9, 9), p + Vector2(9, -9), INK, 5.0)
	if u.casting != null:
		var cast_color := map_art.color_for("danger") if is_enemy else PAPER
		draw_arc(p, radius + 12.0, 0.0, TAU, 32, INK, 7.0)
		draw_arc(p, radius + 12.0, -PI / 2.0, -PI / 2.0 + TAU * _cast_progress(u), 32, cast_color, 4.0)
	_draw_effect_markers(u, p, radius)


func _unit_radius(u: SimUnit) -> float:
	return (17.0 if u.team == SimUnit.Team.ENEMIES else 15.0) * _look_for(u).scale


## Text and bars for one unit, on the Overlay so the ink shader keeps them crisp.
func _draw_unit_labels(u: SimUnit) -> void:
	var p := _screen_position(u)
	var look := _look_for(u)
	var radius := _unit_radius(u)
	var o := _overlay
	if look.glyph != "" and u.is_alive() and look.texture == null:
		var gw := _font.get_string_size(look.glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		o.draw_string(_font, p + Vector2(-gw / 2.0, 5.0), look.glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, INK)
	var name_size := 16
	var name_width := _font.get_string_size(u.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x
	var at := p + Vector2(-name_width / 2.0, radius + 26.0)
	o.draw_string_outline(_font, at, u.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size, 6, INK)
	o.draw_string(_font, at, u.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size,
		PAPER if u.is_alive() else Color(PAPER, 0.5))
	if u.is_alive():
		var bar := Rect2(p + Vector2(-26, -radius - 18.0), Vector2(52, 7))
		o.draw_rect(bar.grow(2.0), INK)
		o.draw_rect(Rect2(bar.position, Vector2(bar.size.x * u.health_fraction(), bar.size.y)), _health_color(u.health_fraction()))
	var control := ""
	for e in u.effects:
		if e.kind == SimEffect.Kind.STUN:
			control = "STUNNED"
		elif e.kind == SimEffect.Kind.INCAPACITATE:
			control = "OUT COLD"
	if control != "":
		var w := _font.get_string_size(control, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		o.draw_string_outline(_font, p + Vector2(-w / 2.0, -radius - 28.0), control, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 6, INK)
		o.draw_string(_font, p + Vector2(-w / 2.0, -radius - 28.0), control, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, PAPER)


## Small readable markers: a white ring for shields, an ink drip for poison or
## bleeding. Crowd-control tags are drawn with the labels.
func _draw_effect_markers(u: SimUnit, p: Vector2, radius: float) -> void:
	var has_shield := false
	var has_dot := false
	for e in u.effects:
		match e.kind:
			SimEffect.Kind.ABSORB:
				has_shield = true
			SimEffect.Kind.DOT:
				has_dot = true
	if has_shield:
		draw_arc(p, radius + 6.0, 0.0, TAU, 32, PAPER, 3.0)
	var markers := opening_markers(u)
	for i in markers.size():
		_draw_opening_marker(str(markers[i]), p + Vector2(-radius - 4.0 - i * 18.0, -radius - 4.0), radius)
	if has_dot:
		var drip := p + Vector2(radius, -radius)
		draw_circle(drip, 8.0, INK)
		draw_circle(drip, 5.0, map_art.color_for("danger") if u.team == SimUnit.Team.AGENTS else PAPER)


## The markers of the openings on a unit (spec 003), in Openings order.
static func opening_markers(u: SimUnit) -> Array:
	var found: Array = []
	for id in Openings.IDS:
		if u.has_opening(id):
			found.append(Openings.marker(id))
	return found


## Openings are drawn, not written: a petrol drip, a flash, a tilt, a
## crosshair, sleeping Zs.
func _draw_opening_marker(marker: String, at: Vector2, radius: float) -> void:
	var accent := map_art.color_for("danger")
	match marker:
		"drip":
			var drop := PackedVector2Array([at + Vector2(0, -9), at + Vector2(6, 2), at + Vector2(0, 8), at + Vector2(-6, 2)])
			draw_colored_polygon(drop, INK)
			draw_circle(at + Vector2(0, 2), 4.0, Color(0.35, 0.25, 0.05))
		"flash":
			var star := PackedVector2Array()
			for k in 16:
				var r := 10.0 if k % 2 == 0 else 4.0
				star.append(at + Vector2.from_angle(TAU * k / 16.0) * r)
			draw_colored_polygon(star, INK)
			draw_circle(at, 3.5, PAPER)
		"tilt":
			draw_line(at + Vector2(-8, 6), at + Vector2(6, -8), INK, 5.0)
			draw_line(at + Vector2(-8, 6), at + Vector2(6, -8), accent, 2.5)
			draw_line(at + Vector2(-2, 9), at + Vector2(10, -3), INK, 3.0)
		"crosshair":
			draw_arc(at, 8.0, 0.0, TAU, 20, INK, 4.0)
			draw_arc(at, 8.0, 0.0, TAU, 20, accent, 2.0)
			draw_line(at + Vector2(-11, 0), at + Vector2(11, 0), INK, 2.0)
			draw_line(at + Vector2(0, -11), at + Vector2(0, 11), INK, 2.0)
		"zzz":
			for k in 2:
				var o := at + Vector2(k * 7.0, -k * 7.0)
				var size := 6.0 - k * 1.5
				draw_polyline(PackedVector2Array([o + Vector2(-size, -size), o + Vector2(size, -size),
					o + Vector2(-size, size), o + Vector2(size, size)]), INK, 2.5)


func _cast_progress(u: SimUnit) -> float:
	var total := roundi(u.casting.cast_time * Encounter.TICKS_PER_SECOND)
	return 1.0 - float(u.cast_ticks) / float(maxi(total, 1))


## Caption boxes in comic style: big moments are a tilted burst of paper with
## ink letters; rule captions are narration boxes in the paper colour.
func _draw_caption(c: Dictionary, level: int) -> void:
	var u := encounter.unit(str(c["unit"]))
	if u == null:
		return
	var age := float(c["age"])
	var big := bool(c["big"])
	var font_size := 34 if big else 19
	var text := str(c["text"])
	var text_size := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var anchor := _screen_position(u) + Vector2(0, -58.0 - age * 22.0 - level * 44.0)
	var alpha := clampf((CAPTION_SECONDS - age) / 0.4, 0.0, 1.0)
	var pop := 1.0 + 0.35 * clampf(1.0 - age / 0.12, 0.0, 1.0) if big else 1.0
	var box := Rect2(anchor - Vector2(text_size.x / 2.0 + 12.0, text_size.y), text_size + Vector2(24, 12))
	_overlay.draw_set_transform(anchor, -0.06 if big else 0.0, Vector2(pop, pop))
	box.position -= anchor
	if big:
		var burst := PackedVector2Array()
		var center := box.get_center()
		for i in 16:
			var reach := (0.62 if i % 2 == 0 else 0.48)
			burst.append(center + Vector2.from_angle(TAU * i / 16.0) * Vector2(box.size.x, box.size.y * 1.6) * reach)
		var shadow := PackedVector2Array()
		for point in burst:
			shadow.append(point + Vector2(5, 5))
		_overlay.draw_colored_polygon(shadow, Color(INK, alpha))
		_overlay.draw_colored_polygon(burst, Color(PAPER, alpha))
		burst.append(burst[0])
		_overlay.draw_polyline(burst, Color(INK, alpha), 3.0)
	else:
		_overlay.draw_rect(Rect2(box.position + Vector2(4, 4), box.size), Color(INK, alpha))
		_overlay.draw_rect(box, Color(PAPER, alpha))
		_overlay.draw_rect(box, Color(INK, alpha), false, 2.0)
	_overlay.draw_string(_font, Vector2(box.position.x + 12.0, box.position.y + text_size.y - 1.0), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(INK, alpha))
	_overlay.draw_set_transform(Vector2.ZERO)


func _draw_team_frames() -> void:
	var origin := Vector2(24, 790)
	var agents: Array[SimUnit] = []
	for u in encounter.units:
		if u.team == SimUnit.Team.AGENTS and not u.is_pet:
			agents.append(u)
	for i in agents.size():
		var u := agents[i]
		var frame := Rect2(origin + Vector2(i * 300.0, 0), Vector2(288, 104))
		_overlay.draw_rect(Rect2(frame.position + Vector2(5, 5), frame.size), INK)
		_overlay.draw_rect(frame, Color("15171d"))
		_overlay.draw_rect(frame, map_art.accent if u.id == player_id else PAPER.darkened(0.45), false, 3.0 if u.id == player_id else 2.0)
		var role_color: Color = ROLE_COLORS.get(u.role, ROLE_COLORS["dps"])
		_overlay.draw_rect(Rect2(frame.position, Vector2(6, frame.size.y)), role_color)
		var title := "%s  ·  %s" % [u.display_name, u.role.capitalize()]
		if u.id == player_id:
			title += "  ·  Lv %d" % progress.level
		_overlay.draw_string(_font, frame.position + Vector2(16, 26), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, PAPER)
		var hp_bar := Rect2(frame.position + Vector2(16, 36), Vector2(256, 16))
		_overlay.draw_rect(hp_bar, INK)
		if u.is_alive():
			_overlay.draw_rect(Rect2(hp_bar.position, Vector2(hp_bar.size.x * u.health_fraction(), hp_bar.size.y)), _health_color(u.health_fraction()))
		var hp_text := "%d / %d" % [roundi(u.health), roundi(u.max_health)] if u.is_alive() else "DOWN"
		_overlay.draw_string(_font, hp_bar.position + Vector2(6, 13), hp_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
		if RESOURCE_COLORS.has(u.resource_kind):
			var res_bar := Rect2(frame.position + Vector2(16, 56), Vector2(256, 8))
			_overlay.draw_rect(res_bar, INK)
			var fraction := u.resource / u.max_resource if u.max_resource > 0.0 else 0.0
			_overlay.draw_rect(Rect2(res_bar.position, Vector2(res_bar.size.x * fraction, res_bar.size.y)), RESOURCE_COLORS[u.resource_kind])
		var threat := _threat_text(u)
		_overlay.draw_string(_font, frame.position + Vector2(16, 90), threat[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, threat[1])


## How close an agent is to pulling an enemy off its current target.
func _threat_text(agent: SimUnit) -> Array:
	if not agent.is_alive():
		return ["", Color.WHITE]
	var attackers := 0
	var worst := 0.0
	for e in encounter.units:
		if e.team != SimUnit.Team.ENEMIES or not e.is_alive() or e.current_target == null:
			continue
		if e.current_target == agent:
			attackers += 1
			continue
		var holder := encounter.threat_of(e.id, e.current_target.id)
		if holder > 0.0:
			# 100% means "about to pull": melee needs 110% of the holder's threat, range 130%.
			var needed := Encounter.MELEE_SWITCH if agent.distance_to(e) <= Encounter.MELEE_RANGE else Encounter.RANGED_SWITCH
			worst = maxf(worst, encounter.threat_of(e.id, agent.id) / (holder * needed))
	if attackers > 0:
		var who := "1 enemy" if attackers == 1 else "%d enemies" % attackers
		var color := Color("7fb3ff") if agent.is_tank else Color("ff6b5b")
		return ["Attacked by " + who, color]
	var percent := roundi(worst * 100.0)
	return ["Threat %d%% of pull" % percent, Color("ff6b5b") if percent >= 90 else Color(1, 1, 1, 0.75)]


func _draw_clock() -> void:
	var text := FightLog.timestamp(encounter.tick)
	var title := "Test fight" if boss_id == "" else str(Bosses.names().get(boss_id, boss_id))
	if run_mode:
		title = run_title
	var line := title + "  ·  " + text
	var w := _font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	var box := Rect2(Vector2(16, 14), Vector2(w + 28, 40))
	_overlay.draw_rect(Rect2(box.position + Vector2(5, 5), box.size), INK)
	_overlay.draw_rect(box, PAPER)
	_overlay.draw_rect(box, INK, false, 3.0)
	_overlay.draw_string(_font, box.position + Vector2(14, 29), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, INK)


func _health_color(fraction: float) -> Color:
	return Color("d9463b").lerp(Color("3fbf6a"), clampf(fraction * 1.4 - 0.2, 0.0, 1.0))


# --- HUD nodes ---------------------------------------------------------------

func _finish_run_fight() -> void:
	_restart.visible = false
	await get_tree().create_timer(1.5).timeout
	fight_finished.emit(encounter)


func _open_level_panel() -> void:
	if _level_panel != null:
		return
	_set_speed(0.0)
	_restart.visible = false
	_backdrop = ColorRect.new()
	_backdrop.color = Color(0, 0, 0, 0.6)
	_backdrop.size = Vector2(1920, 1080)
	add_child(_backdrop)
	_level_panel = LevelUpPanel.new(progress)
	_level_panel.position = Vector2(100, 70)
	_level_panel.finished.connect(_close_level_panel)
	add_child(_level_panel)


func _close_level_panel() -> void:
	_level_panel.queue_free()
	_level_panel = null
	_backdrop.queue_free()
	_backdrop = null
	if encounter.tick == 0:
		# Choices made before the fight started: rebuild the team with them.
		start_fight()
		_set_speed(2.0)
	else:
		_open_debrief()


func _roll_loot() -> void:
	_fights_played += 1
	_fight_loot.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([rng_seed, _fights_played, "loot"])
	for i in encounter.events_of_type("defeated").size():
		if rng.randf() < DROP_CHANCE:
			var item := Items.generate(rng, progress.level)
			progress.pick_up(item)
			_fight_loot.append(item)
	if boss_id != "":
		for item in Bosses.drop(boss_id, rng, progress.level):
			progress.pick_up(item)
			_fight_loot.append(item)


func _open_debrief() -> void:
	if _debrief != null:
		return
	_set_speed(0.0)
	_restart.visible = false
	if _backdrop == null:
		_backdrop = ColorRect.new()
		_backdrop.color = Color(0, 0, 0, 0.6)
		_backdrop.size = Vector2(1920, 1080)
		add_child(_backdrop)
	_debrief = DebriefPanel.new(progress, _fight_loot)
	_debrief.position = Vector2(210, 90)
	_debrief.finished.connect(_close_debrief)
	add_child(_debrief)


func _close_debrief() -> void:
	_debrief.queue_free()
	_debrief = null
	if _backdrop != null:
		_backdrop.queue_free()
		_backdrop = null
	if encounter.tick == 0:
		start_fight()
		_set_speed(2.0)
	else:
		_restart.visible = true


func _on_restart_pressed() -> void:
	rng_seed += 1
	start_fight()


func _build_hud() -> void:
	var bar := HBoxContainer.new()
	bar.position = Vector2(760, 16)
	bar.add_theme_constant_override("separation", 8)
	add_child(bar)
	var group := ButtonGroup.new()
	for i in SPEEDS.size():
		var b := Button.new()
		b.text = SPEED_LABELS[i]
		b.toggle_mode = true
		b.button_group = group
		b.custom_minimum_size = Vector2(72, 40)
		var value := SPEEDS[i]
		b.pressed.connect(func() -> void: _set_speed(value))
		bar.add_child(b)
		_speed_buttons.append(b)
	var log_button := Button.new()
	log_button.text = "Fight log"
	log_button.custom_minimum_size = Vector2(110, 40)
	log_button.pressed.connect(func() -> void: _log_panel.visible = not _log_panel.visible)
	bar.add_child(log_button)
	_restart = Button.new()
	_restart.text = "Fight again"
	_restart.custom_minimum_size = Vector2(130, 40)
	_restart.pressed.connect(_on_restart_pressed)
	bar.add_child(_restart)

	_log_panel = PanelContainer.new()
	_log_panel.position = Vector2(1440, 80)
	_log_panel.size = Vector2(460, 680)
	_log_panel.visible = false
	add_child(_log_panel)
	_log = RichTextLabel.new()
	_log.scroll_following = true
	_log.add_theme_font_size_override("normal_font_size", 14)
	_log_panel.add_child(_log)

	_banner = Label.new()
	_banner.position = Vector2(0, 90)
	_banner.size = Vector2(1920, 80)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.add_theme_font_size_override("font_size", 64)
	_banner.add_theme_color_override("font_color", PAPER)
	_banner.add_theme_color_override("font_outline_color", INK)
	_banner.add_theme_constant_override("outline_size", 12)
	add_child(_banner)
