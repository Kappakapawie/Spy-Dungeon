class_name FightView
extends Control
## Emitted in run mode when the fight is over, a moment after the banner.
signal fight_finished(enc: Encounter)
## Watches one encounter play out in a 2.5D lair (LairRoom, decision 0058).
## Draws only what the simulation says; it holds no game rules.
##
## The room is a 3D scene behind everything; labels, captions and the HUD are
## drawn on the Overlay at the room's screen points. Mouse wheel or +/- zoom.
## Looks come from editable resources: the map's palette and floor from
## res://art/maps/ (MapArt), each unit's silhouette or sprite from
## res://art/looks/ (UnitLook), and the comic ink shader on the ComicInk node.
## Captions and the HUD are drawn on the Overlay node, above the ink.
##
## Command-line options (after "--"): --speed=N, --seed=N, --log, --level=N
## (start the player's agent at level N with its choices open), --debrief
## (open the debrief with sample loot), --boss=<id from Bosses.IDS>.

const SPEEDS: Array[float] = [0.0, 1.0, 2.0, 4.0]
const SPEED_LABELS: Array[String] = ["Pause", "1×", "2×", "4×"]
const CAPTION_SECONDS := 1.6
const FLASH_SECONDS := 0.15
const MAX_CAPTIONS_PER_UNIT := 2
## How long a voice line's balloon stays up (real seconds).
const BARK_SECONDS := 2.8
## While a gag plays the camera frames this far in front of the prop, so the
## prop clears the team frames at the bottom of the screen.
const GAG_FRONT := 6.0
## The burst-in frames the henchmen with this much room around each of them.
const BURST_IN_ROOM := Vector2(9.0, 5.0)

## Seconds between held frames, so crits don't stutter the fight; bigger
## moments (priority 3 and up) hold anyway.
const HOLD_COOLDOWN := 1.2
## How far the colours split on a big hit, and how fast that settles.
const MISREGISTER_KICK := 5.0
## Beats: letterbox bars ease in and out over this long, the accent flash
## lasts this long, the camera pushes in this much on the target.
const BEAT_EASE := 0.2
const BEAT_FLASH_SECONDS := 0.18
const LETTERBOX := 70.0
const HEAL_COLOR := Color("7be07b")
## Puppets speed up with the fight up to this much, so 4x stays readable.
const ANIMATION_SPEED_MAX := 2.5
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
var _room: LairRoom
var _effects := FightEffects.new()
var _barks := Barks.new()
var _bark: Dictionary = {}  # {unit, text, age}
var _gag: LairGag
## Seconds left of the burst-in (henchmen at their jobs) before the fight runs.
var _burst_in := 0.0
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
	_room = LairRoom.new()
	_room.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_room)
	move_child(_room, 0)
	if size == Vector2.ZERO:
		_room.size = get_viewport_rect().size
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
	_room.build(map_art)
	_effects.clear()
	_barks = Barks.new(rng_seed)
	_bark = {}
	_gag = LairGag.for_lair(map_art.map_id)
	_burst_in = 0.0
	for u in encounter.units:
		var pose := StoryBible.job_pose(u.display_name.trim_prefix("Hunter ")) if u.team == SimUnit.Team.ENEMIES else ""
		if pose != "":
			_room.set_job(u.id, pose)
			_burst_in = CinematicDirector.BURST_IN_SECONDS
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
	if _burst_in > 0.0:
		# The burst-in: the henchmen at their jobs, then the agents arrive.
		var before := _burst_in
		_burst_in = maxf(0.0, _burst_in - delta * (1.0 if speed > 0.0 else 0.0))
		if before > CinematicDirector.STARTLE_SECONDS and _burst_in <= CinematicDirector.STARTLE_SECONDS:
			_room.startle()
			_say(_barks.opening(encounter))
	elif _hold > 0.0:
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
	if not _bark.is_empty():
		_bark["age"] = float(_bark["age"]) + delta
		if float(_bark["age"]) >= BARK_SECONDS:
			_bark = {}
	_update_camera(delta, false)
	_room.sync(encounter, _sim_positions(), _flashes, player_id)
	var animation_time := _animation_time(delta)
	_room.advance(animation_time)
	_effects.advance(animation_time)
	for unit_id in _flashes.keys():
		_flashes[unit_id] = float(_flashes[unit_id]) - delta
		if float(_flashes[unit_id]) <= 0.0:
			_flashes.erase(unit_id)
	_overlay.queue_redraw()


## How far the puppets move this frame: with the fight's speed (but never
## frantic), in slow motion during a beat, frozen on pause and held frames.
func _animation_time(delta: float) -> float:
	if speed <= 0.0 or _hold > 0.0:
		return 0.0
	return delta * clampf(speed, 1.0, ANIMATION_SPEED_MAX) * (CinematicDirector.SLOW if _beat_left > 0.0 else 1.0)


func _unhandled_input(event: InputEvent) -> void:
	var wheel := event as InputEventMouseButton
	if wheel != null and wheel.pressed:
		if wheel.button_index == MOUSE_BUTTON_WHEEL_UP:
			_room.zoom_by(-1.0)
		elif wheel.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_room.zoom_by(1.0)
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
			KEY_EQUAL, KEY_KP_ADD:
				_room.zoom_by(-1.0)
			KEY_MINUS, KEY_KP_SUBTRACT:
				_room.zoom_by(1.0)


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
		_room.animate(e, made, encounter)
		_effects.add_event(e, made, encounter)
		if _gag != null:
			var fallen := _gag.feed(made, encounter)
			if fallen != "":
				_room.play_gag(_gag, fallen, encounter)
		_say(_barks.feed(made, encounter))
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


## Puts up a voice line's balloon (one at a time; Barks keeps the breath).
func _say(line: Dictionary) -> void:
	if not line.is_empty():
		_bark = {"unit": str(line["unit"]), "text": str(line["text"]), "age": 0.0}


## The voice line showing now ({unit, text, age}), or {}.
func bark() -> Dictionary:
	return _bark


## Seconds left of the burst-in before the fight starts.
func burst_in_seconds() -> float:
	return _burst_in


func _show_banner(text: String) -> void:
	_banner.text = text
	_banner.visible = true
	_restart.visible = true


func _snapshot_positions() -> void:
	for u in encounter.units:
		_previous_positions[u.id] = u.position


## A unit's sim position, eased between ticks.
func _sim_position(u: SimUnit) -> Vector2:
	if encounter.outcome == Encounter.Outcome.ONGOING and _previous_positions.has(u.id):
		var t := clampf(_accumulator / Encounter.TICK, 0.0, 1.0)
		return (_previous_positions[u.id] as Vector2).lerp(u.position, t)
	return u.position


func _sim_positions() -> Dictionary:
	var out := {}
	for u in encounter.units:
		out[u.id] = _sim_position(u)
	return out


## Where a unit's feet are on screen.
func _screen_position(u: SimUnit) -> Vector2:
	return _room.screen_point(_sim_position(u))


## Where the top of a unit's head is on screen.
func _head_position(u: SimUnit) -> Vector2:
	return _room.screen_point(_sim_position(u), _room.height_of(u))


func _to_screen(world: Vector2) -> Vector2:
	return _room.screen_point(world)


## Frames everyone still in the fight, pushing in on a beat's target.
func _update_camera(delta: float, snap: bool) -> void:
	var points: Array = []
	# The burst-in opens on the henchmen at work, then takes the agents in.
	var opening := _burst_in > CinematicDirector.STARTLE_SECONDS
	for u in encounter.units:
		if opening and u.team == SimUnit.Team.AGENTS:
			continue
		if opening:
			# Room around them, so a lone boss isn't framed nose to nose.
			points.append_array([u.position - BURST_IN_ROOM, u.position + BURST_IN_ROOM])
		elif u.is_alive() or u.team == SimUnit.Team.AGENTS:
			points.append(u.position)
	# The running joke takes the stage: the camera takes in the prop, with
	# room in front so it clears the team frames.
	if _gag != null and _room.gag_time() > -1.0 and _room.gag_time() < LairRoom.SIGN_DROP + 0.8:
		points.append(_gag.at)
		points.append(_gag.at + Vector2(0.0, GAG_FRONT))
	var target := encounter.unit(str(_beat.get("target", ""))) if _beat_left > 0.0 else null
	_room.frame(points, target.position if target != null else null, delta, snap)


# --- Drawing -----------------------------------------------------------------
# The room (LairRoom) is drawn under the ComicInk shader. Labels, captions,
# team frames and the clock are drawn on the Overlay, above it.

func _draw_overlay() -> void:
	var danger := map_art.color_for("danger")
	for u in encounter.units:
		if u.team == SimUnit.Team.ENEMIES and u.is_alive() and u.current_target != null:
			_overlay.draw_dashed_line(_screen_position(u), _screen_position(u.current_target), Color(danger, 0.35), 2.0, 10.0)
	_draw_effects()
	for u in encounter.units:
		_draw_unit_labels(u)
	var stacked: Dictionary = {}
	# No text over a cinematic beat.
	for c in (_captions if _letterbox <= 0.0 else []):
		var unit_id := str(c["unit"])
		var level := int(stacked.get(unit_id, 0))
		stacked[unit_id] = level + 1
		_draw_caption(c, level)
	# A beat is cinema: the team frames step aside with the captions.
	if _letterbox < 0.5:
		_draw_team_frames()
	_draw_clock()
	_draw_beat()
	_draw_burst_in()
	_draw_bark()


## The burst-in's narration box, the way a comic opens a scene.
func _draw_burst_in() -> void:
	if _burst_in <= 0.0:
		return
	var name := ""
	for l in Missions.lairs():
		if str(l["id"]) == map_art.map_id:
			name = str(l["name"])
	if name == "":
		return
	var text := "Meanwhile, at %s..." % name
	var alpha := clampf(_burst_in / 0.3, 0.0, 1.0)
	var text_size := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30)
	var box := Rect2(Vector2((size.x - text_size.x - 32.0) / 2.0, 70), text_size + Vector2(32, 20))
	_overlay.draw_rect(Rect2(box.position + Vector2(6, 6), box.size), Color(INK, alpha))
	_overlay.draw_rect(box, Color(map_art.color_for("loot").lerp(PAPER, 0.55), alpha))
	_overlay.draw_rect(box, Color(INK, alpha), false, 3.0)
	_overlay.draw_string(_font, box.position + Vector2(16, 10 + text_size.y - 6), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(INK, alpha))
	# Startled: a "!" over every henchman who was at a job.
	if _burst_in <= CinematicDirector.STARTLE_SECONDS:
		for u in encounter.units:
			if u.team == SimUnit.Team.ENEMIES and StoryBible.job_pose(u.display_name.trim_prefix("Hunter ")) != "":
				var at := _head_position(u) + Vector2(0, -36)
				_overlay.draw_string(_font, at + Vector2(-10, 4), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 64, INK)
				_overlay.draw_string(_font, at + Vector2(-13, 0), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 64, map_art.color_for("danger"))


## A voice line: a speech balloon with a tail to the speaker's head. Shown
## over beats too (dialogue is part of the cinema).
func _draw_bark() -> void:
	if _bark.is_empty():
		return
	var u := encounter.unit(str(_bark["unit"]))
	if u == null:
		return
	var age := float(_bark["age"])
	var alpha := clampf((BARK_SECONDS - age) / 0.3, 0.0, 1.0)
	var pop := 1.0 + 0.2 * clampf(1.0 - age / 0.1, 0.0, 1.0)
	var text := str(_bark["text"])
	var font_size := 22
	var width := minf(_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x, 380.0)
	var lines := _font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width + 1.0, font_size)
	var head := _head_position(u)
	var box := Rect2(head + Vector2(30, -70 - lines.y), Vector2(width, lines.y) + Vector2(28, 18))
	if box.end.x > size.x - 10.0:
		box.position.x = head.x - 30.0 - box.size.x
	box.position.y = maxf(box.position.y, 90.0)
	_overlay.draw_set_transform(head, 0.0, Vector2(pop, pop))
	box.position -= head
	# The tail leaves the balloon's bottom edge above the speaker's head.
	var base := Vector2(clampf(0.0, box.position.x + 24.0, box.end.x - 24.0), box.end.y - 2.0)
	var tail := PackedVector2Array([base + Vector2(-12, 0), base + Vector2(12, 0), Vector2(0, -30)])
	var ink := Color(INK, alpha)
	_overlay.draw_colored_polygon(tail, ink)
	_overlay.draw_rect(box.grow(3.0), ink)
	_overlay.draw_rect(box, Color(Color.WHITE, alpha))
	var inward := (box.get_center() - tail[2]).normalized() * 7.0
	var inner := PackedVector2Array([tail[0] + Vector2(4, -4), tail[1] + Vector2(-4, -4), tail[2] + inward])
	_overlay.draw_colored_polygon(inner, Color(Color.WHITE, alpha))
	_overlay.draw_multiline_string(_font, box.position + Vector2(14, 9 + font_size - 4), text, HORIZONTAL_ALIGNMENT_LEFT, width + 1.0, font_size, -1, ink)
	_overlay.draw_set_transform(Vector2.ZERO)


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


func _look_for(u: SimUnit) -> UnitLook:
	if u.class_id != "":
		return UnitLook.for_key(u.class_id)
	return UnitLook.for_key(UnitLook.key_for_enemy(u.id))


## Comic hit effects at the room's screen points (FightEffects): an ink-and-
## paper tracer for a shot, a paper impact star, rising green pluses for a
## heal, a paper ring popping for a shield.
func _draw_effects() -> void:
	for f in _effects.live():
		var to := encounter.unit(str(f["to"]))
		if to == null:
			continue
		var t := float(f["t"])
		var fade := 1.0 - t
		var chest := _room.screen_point(_sim_position(to), _room.height_of(to) * 0.5)
		match str(f["kind"]):
			"tracer":
				var from := encounter.unit(str(f["from"]))
				if from != null:
					var hand := _room.screen_point(_sim_position(from), _room.height_of(from) * 0.6)
					_overlay.draw_line(hand, chest, Color(INK, fade), 6.0)
					_overlay.draw_line(hand, chest, Color(LairRoom.PAPER.lerp(Color("fff3b0"), 0.6), fade), 3.0)
			"impact":
				var r := 26.0 * float(f["size"]) * (0.8 + t * 0.6)
				var star := PackedVector2Array()
				for k in 16:
					star.append(chest + Vector2.from_angle(TAU * k / 16.0 + t) * (r if k % 2 == 0 else r * 0.45))
				_overlay.draw_colored_polygon(star, Color(PAPER, fade))
				star.append(star[0])
				_overlay.draw_polyline(star, Color(INK, fade), 3.0)
			"heal":
				for k in 3:
					var at := chest + Vector2((k - 1) * 18.0, -10.0 - t * 46.0 - k * 6.0)
					for pass_ in 2:
						var w := 9.0 if pass_ == 0 else 5.0
						var c := Color(INK, fade) if pass_ == 0 else Color(HEAL_COLOR, fade)
						_overlay.draw_line(at + Vector2(-8, 0), at + Vector2(8, 0), c, w)
						_overlay.draw_line(at + Vector2(0, -8), at + Vector2(0, 8), c, w)
			"shield":
				var radius := 30.0 + t * 34.0
				_overlay.draw_arc(chest, radius, 0.0, TAU, 40, Color(INK, fade), 7.0)
				_overlay.draw_arc(chest, radius, 0.0, TAU, 40, Color(PAPER, fade), 3.5)


## Text and bars for one unit, on the Overlay so the ink shader keeps them
## crisp: the name under the feet, the health bar, a cast bar and markers
## over the head.
func _draw_unit_labels(u: SimUnit) -> void:
	var p := _screen_position(u)
	var head := _head_position(u)
	var o := _overlay
	var name_size := 16
	var name_width := _font.get_string_size(u.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x
	var at := p + Vector2(-name_width / 2.0, 24.0)
	o.draw_string_outline(_font, at, u.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size, 6, INK)
	o.draw_string(_font, at, u.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size,
		PAPER if u.is_alive() else Color(PAPER, 0.5))
	if not u.is_alive():
		return
	var bar := Rect2(head + Vector2(-26, -16.0), Vector2(52, 7))
	o.draw_rect(bar.grow(2.0), INK)
	o.draw_rect(Rect2(bar.position, Vector2(bar.size.x * u.health_fraction(), bar.size.y)), _health_color(u.health_fraction()))
	if u.casting != null:
		var cast := Rect2(bar.position + Vector2(0, 11), Vector2(bar.size.x, 5))
		o.draw_rect(cast.grow(2.0), INK)
		o.draw_rect(Rect2(cast.position, Vector2(cast.size.x * _cast_progress(u), cast.size.y)),
			map_art.color_for("danger") if u.team == SimUnit.Team.ENEMIES else PAPER)
	_draw_effect_markers(u, bar)
	var control := ""
	for e in u.effects:
		if e.kind == SimEffect.Kind.STUN:
			control = "STUNNED"
		elif e.kind == SimEffect.Kind.INCAPACITATE:
			control = "OUT COLD"
	if control != "":
		var w := _font.get_string_size(control, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		o.draw_string_outline(_font, bar.position + Vector2(26 - w / 2.0, -10.0), control, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 6, INK)
		o.draw_string(_font, bar.position + Vector2(26 - w / 2.0, -10.0), control, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, PAPER)


## Small readable markers by the health bar: a paper frame for shields,
## openings to the left, an ink drip for poison or bleeding to the right.
## Crowd-control tags are drawn with the labels.
func _draw_effect_markers(u: SimUnit, bar: Rect2) -> void:
	var has_shield := false
	var has_dot := false
	for e in u.effects:
		match e.kind:
			SimEffect.Kind.ABSORB:
				has_shield = true
			SimEffect.Kind.DOT:
				has_dot = true
	if has_shield:
		_overlay.draw_rect(bar.grow(5.0), PAPER, false, 3.0)
	var markers := opening_markers(u)
	for i in markers.size():
		_draw_opening_marker(str(markers[i]), bar.position + Vector2(-14.0 - i * 18.0, 3.0), 0.0)
	if has_dot:
		var drip := bar.position + Vector2(bar.size.x + 14.0, 3.0)
		_overlay.draw_circle(drip, 8.0, INK)
		_overlay.draw_circle(drip, 5.0, map_art.color_for("danger") if u.team == SimUnit.Team.AGENTS else PAPER)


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
			_overlay.draw_colored_polygon(drop, INK)
			_overlay.draw_circle(at + Vector2(0, 2), 4.0, Color(0.35, 0.25, 0.05))
		"flash":
			var star := PackedVector2Array()
			for k in 16:
				var r := 10.0 if k % 2 == 0 else 4.0
				star.append(at + Vector2.from_angle(TAU * k / 16.0) * r)
			_overlay.draw_colored_polygon(star, INK)
			_overlay.draw_circle(at, 3.5, PAPER)
		"tilt":
			_overlay.draw_line(at + Vector2(-8, 6), at + Vector2(6, -8), INK, 5.0)
			_overlay.draw_line(at + Vector2(-8, 6), at + Vector2(6, -8), accent, 2.5)
			_overlay.draw_line(at + Vector2(-2, 9), at + Vector2(10, -3), INK, 3.0)
		"crosshair":
			_overlay.draw_arc(at, 8.0, 0.0, TAU, 20, INK, 4.0)
			_overlay.draw_arc(at, 8.0, 0.0, TAU, 20, accent, 2.0)
			_overlay.draw_line(at + Vector2(-11, 0), at + Vector2(11, 0), INK, 2.0)
			_overlay.draw_line(at + Vector2(0, -11), at + Vector2(0, 11), INK, 2.0)
		"zzz":
			for k in 2:
				var o := at + Vector2(k * 7.0, -k * 7.0)
				var size := 6.0 - k * 1.5
				_overlay.draw_polyline(PackedVector2Array([o + Vector2(-size, -size), o + Vector2(size, -size),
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
	var anchor := _head_position(u) + Vector2(0, -40.0 - age * 22.0 - level * 44.0)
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
