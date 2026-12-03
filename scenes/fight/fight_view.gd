class_name FightView
extends Control
## Emitted in run mode when the fight is over, a moment after the banner.
signal fight_finished(enc: Encounter)
## Watches one encounter play out, top-down. Draws only what the simulation
## says; it holds no game rules.
##
## Command-line options (after "--"): --speed=N, --seed=N, --log, --level=N
## (start the player's agent at level N with its choices open), --debrief
## (open the debrief with sample loot), --boss=<id from Bosses.IDS>.

## The camera keeps the fight in this screen area and zooms to fit it.
const VIEW_AREA := Rect2(40.0, 80.0, 1380.0, 680.0)
const MIN_ZOOM := 14.0
const MAX_ZOOM := 34.0
const CAMERA_SMOOTHING := 3.0
const ROOM := Rect2(-38.0, -18.0, 52.0, 36.0)
const SPEEDS: Array[float] = [0.0, 1.0, 2.0, 4.0]
const SPEED_LABELS: Array[String] = ["Pause", "1×", "2×", "4×"]
const CAPTION_SECONDS := 1.6
const FLASH_SECONDS := 0.15
const MAX_CAPTIONS_PER_UNIT := 2

# Placeholder palette following 60/30/10: floor, structure, accent.
const FLOOR := Color("16181e")
const STRUCTURE := Color("272b36")
const ACCENT := Color("ffd23f")
const INK := Color("0b0b0e")
const CAST_COLOR := Color("9fd8ff")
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

var _log_panel: PanelContainer
var _log: RichTextLabel
var _speed_buttons: Array[Button] = []
var _banner: Label
var _restart: Button


func _ready() -> void:
	_font = ThemeDB.fallback_font
	_build_hud()
	_parse_args()
	start_fight()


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
	if encounter.outcome == Encounter.Outcome.ONGOING and speed > 0.0:
		_accumulator += delta * speed
		while _accumulator >= Encounter.TICK and encounter.outcome == Encounter.Outcome.ONGOING:
			_snapshot_positions()
			encounter.step()
			_accumulator -= Encounter.TICK
			_consume_events()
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
		match str(e["type"]):
			"rule_fired":
				if str(e["source"]) == player_id and _should_caption_rule(int(e["rule"])):
					var label := str(e.get("label", ""))
					_add_caption("Rule %d: %s" % [int(e["rule"]) + 1, label], player_id, false)
			"damage":
				_flashes[str(e["target"])] = FLASH_SECONDS
				if bool(e.get("crit", false)):
					_add_caption("POW!", str(e["target"]), true)
			"downed":
				_add_caption("DOWN!", str(e["target"]), true)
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
	var weight := 1.0 if snap else clampf(delta * CAMERA_SMOOTHING, 0.0, 1.0)
	_zoom = lerpf(_zoom, zoom, weight)
	_camera_center = _camera_center.lerp(bounds.get_center(), weight)


# --- Drawing -----------------------------------------------------------------

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), FLOOR)
	_draw_room()
	for z in encounter.zones:
		var center := _to_screen(z["position"])
		var r := float(z["radius"]) * _zoom
		draw_circle(center, r, Color(ACCENT, 0.22))
		draw_arc(center, r, 0.0, TAU, 48, ACCENT, 3.0)
	for u in encounter.units:
		if u.team == SimUnit.Team.ENEMIES and u.is_alive() and u.current_target != null:
			draw_line(_screen_position(u), _screen_position(u.current_target), Color(0.85, 0.25, 0.2, 0.35), 2.0)
	for u in encounter.units:
		_draw_unit(u)
	var stacked: Dictionary = {}
	for c in _captions:
		var unit_id := str(c["unit"])
		var level := int(stacked.get(unit_id, 0))
		stacked[unit_id] = level + 1
		_draw_caption(c, level)
	_draw_team_frames()
	_draw_clock()


func _draw_room() -> void:
	var room := Rect2(_to_screen(ROOM.position), ROOM.size * _zoom)
	draw_rect(room, STRUCTURE.darkened(0.3))
	for i in range(0, int(ROOM.size.x) + 1, 4):
		var x := room.position.x + i * _zoom
		draw_line(Vector2(x, room.position.y), Vector2(x, room.end.y), STRUCTURE, 1.0)
	for j in range(0, int(ROOM.size.y) + 1, 4):
		var y := room.position.y + j * _zoom
		draw_line(Vector2(room.position.x, y), Vector2(room.end.x, y), STRUCTURE, 1.0)
	draw_rect(room, STRUCTURE.lightened(0.15), false, 4.0)


func _draw_unit(u: SimUnit) -> void:
	var p := _screen_position(u)
	var is_enemy := u.team == SimUnit.Team.ENEMIES
	var radius := 20.0 if is_enemy else 15.0
	var color: Color = ROLE_COLORS["enemy"] if is_enemy else ROLE_COLORS.get(u.role, ROLE_COLORS["dps"])
	if not u.is_alive():
		color = color.darkened(0.7)
	if _flashes.has(u.id):
		color = color.lerp(Color.WHITE, 0.7)
	if u.id == player_id:
		draw_circle(p, radius + 7.0, ACCENT)
	draw_circle(p, radius + 3.0, INK)
	draw_circle(p, radius, color)
	if not u.is_alive():
		draw_line(p + Vector2(-9, -9), p + Vector2(9, 9), INK, 4.0)
		draw_line(p + Vector2(-9, 9), p + Vector2(9, -9), INK, 4.0)
	if u.casting != null:
		draw_arc(p, radius + 11.0, -PI / 2.0, -PI / 2.0 + TAU * _cast_progress(u), 24, CAST_COLOR, 3.0)
	_draw_effect_markers(u, p, radius)
	var name_size := 16
	var name_width := _font.get_string_size(u.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x
	draw_string(_font, p + Vector2(-name_width / 2.0, radius + 22.0), u.display_name,
		HORIZONTAL_ALIGNMENT_LEFT, -1, name_size, Color(1, 1, 1, 0.85))
	if u.is_alive():
		var bar := Rect2(p + Vector2(-26, -radius - 14.0), Vector2(52, 6))
		draw_rect(bar, INK)
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * u.health_fraction(), bar.size.y)), _health_color(u.health_fraction()))


## Small readable markers: a blue ring for shields, a green dot for poison or
## bleeding, and a tag for crowd control.
func _draw_effect_markers(u: SimUnit, p: Vector2, radius: float) -> void:
	var has_shield := false
	var has_dot := false
	var control := ""
	for e in u.effects:
		match e.kind:
			SimEffect.Kind.ABSORB:
				has_shield = true
			SimEffect.Kind.DOT:
				has_dot = true
			SimEffect.Kind.STUN:
				control = "STUNNED"
			SimEffect.Kind.INCAPACITATE:
				control = "OUT COLD"
	if has_shield:
		draw_arc(p, radius + 5.0, 0.0, TAU, 32, Color("7fd3ff"), 3.0)
	if has_dot:
		draw_circle(p + Vector2(radius, -radius), 6.0, Color("8fe34a"))
	if control != "":
		var w := _font.get_string_size(control, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		draw_string(_font, p + Vector2(-w / 2.0, -radius - 20.0), control, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("b9b9ff"))


func _cast_progress(u: SimUnit) -> float:
	var total := roundi(u.casting.cast_time * Encounter.TICKS_PER_SECOND)
	return 1.0 - float(u.cast_ticks) / float(maxi(total, 1))


func _draw_caption(c: Dictionary, level: int) -> void:
	var u := encounter.unit(str(c["unit"]))
	if u == null:
		return
	var age := float(c["age"])
	var big := bool(c["big"])
	var font_size := 30 if big else 20
	var text := str(c["text"])
	var text_size := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var anchor := _screen_position(u) + Vector2(0, -52.0 - age * 24.0 - level * 40.0)
	var box := Rect2(anchor - Vector2(text_size.x / 2.0 + 10.0, text_size.y), text_size + Vector2(20, 10))
	var alpha := clampf((CAPTION_SECONDS - age) / 0.4, 0.0, 1.0)
	draw_rect(box, Color(INK, alpha))
	draw_rect(box.grow(-3.0), Color(ACCENT if not big else Color.WHITE, alpha))
	draw_string(_font, Vector2(box.position.x + 10.0, box.position.y + text_size.y - 2.0), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(INK, alpha))


func _draw_team_frames() -> void:
	var origin := Vector2(24, 790)
	var agents: Array[SimUnit] = []
	for u in encounter.units:
		if u.team == SimUnit.Team.AGENTS:
			agents.append(u)
	for i in agents.size():
		var u := agents[i]
		var frame := Rect2(origin + Vector2(i * 300.0, 0), Vector2(288, 104))
		draw_rect(frame, Color(0, 0, 0, 0.55))
		draw_rect(frame, ACCENT if u.id == player_id else STRUCTURE.lightened(0.2), false, 3.0 if u.id == player_id else 1.0)
		var role_color: Color = ROLE_COLORS.get(u.role, ROLE_COLORS["dps"])
		draw_rect(Rect2(frame.position, Vector2(6, frame.size.y)), role_color)
		var title := "%s  ·  %s" % [u.display_name, u.role.capitalize()]
		if u.id == player_id:
			title += "  ·  Lv %d" % progress.level
		draw_string(_font, frame.position + Vector2(16, 26), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
		var hp_bar := Rect2(frame.position + Vector2(16, 36), Vector2(256, 16))
		draw_rect(hp_bar, INK)
		if u.is_alive():
			draw_rect(Rect2(hp_bar.position, Vector2(hp_bar.size.x * u.health_fraction(), hp_bar.size.y)), _health_color(u.health_fraction()))
		var hp_text := "%d / %d" % [roundi(u.health), roundi(u.max_health)] if u.is_alive() else "DOWN"
		draw_string(_font, hp_bar.position + Vector2(6, 13), hp_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
		if RESOURCE_COLORS.has(u.resource_kind):
			var res_bar := Rect2(frame.position + Vector2(16, 56), Vector2(256, 8))
			draw_rect(res_bar, INK)
			var fraction := u.resource / u.max_resource if u.max_resource > 0.0 else 0.0
			draw_rect(Rect2(res_bar.position, Vector2(res_bar.size.x * fraction, res_bar.size.y)), RESOURCE_COLORS[u.resource_kind])
		var threat := _threat_text(u)
		draw_string(_font, frame.position + Vector2(16, 90), threat[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, threat[1])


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
	draw_string(_font, Vector2(24, 44), title + "  ·  " + text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)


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
	_banner.add_theme_color_override("font_color", ACCENT)
	_banner.add_theme_color_override("font_outline_color", INK)
	_banner.add_theme_constant_override("outline_size", 12)
	add_child(_banner)
