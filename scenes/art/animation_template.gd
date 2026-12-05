class_name AnimationTemplate
extends Control
## The animation template (spec 004, ticket 04): every animation in the
## shared set, playing side by side on one puppet, so the creator sees what
## each layer has to do before drawing it. Pick the little stand-in man or any
## character folder in art/cutouts/characters/; a folder that fails the
## handoff check lists what's wrong and shows the stand-in meanwhile. "Show
## joints" marks where each part turns; "Show layers" tints each layer.
##
## Open it from HQ, or run: godot --path . scenes/art/animation_template.tscn

const MAIN_SCENE := "res://scenes/main.tscn"
const COLUMNS := 6
const CELL := Vector2(305, 270)
const PUPPET_SCALE := 0.55
## One-shot animations wait this long before playing again.
const REPLAY_PAUSE := 0.8
const LOOPS := ["idle", "walk", "wind_up", "dizzy", "down", "read", "phone", "deal", "rehearse"]
const LAYER_TINTS := {"torso": Color("ff8a8a"), "head": Color("ffe08a"), "arm_front": Color("8affa0"),
	"arm_back": Color("8ad8ff"), "leg_front": Color("c88aff"), "leg_back": Color("ff8ae0"), "prop": Color.WHITE}
const PAPER := Color("f4ecd8")
const INK := Color("0b0b0e")
const STAND_INS := {"Little man (agent)": Color("ffcf33"), "Little man (enemy)": Color("a85c6b")}

var rigs: Dictionary = {}  # animation -> CutoutRig
var speed := 1.0
var show_joints := false
var show_layers := false
var character := "Little man (agent)"
var problems: Array = []
var _waits: Dictionary = {}
var _picker: OptionButton
var _problems_label: Label


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color("1d2029")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var title := Label.new()
	title.text = "Animation template"
	title.add_theme_font_size_override("font_size", 40)
	title.position = Vector2(30, 14)
	add_child(title)
	var help := Label.new()
	help.text = "Every animation a character plays. Layers: torso, head, arm_front, arm_back, leg_front, leg_back (optional: head_angry, head_hurt, head_ko, prop, elbows and knees). Draw them as in docs/art/HANDOFF.md, drop them in art/cutouts/characters/<name>/ and pick the name above."
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.position = Vector2(30, 66)
	help.size = Vector2(1860, 50)
	help.add_theme_color_override("font_color", PAPER.darkened(0.2))
	add_child(help)
	var bar := HBoxContainer.new()
	bar.position = Vector2(560, 18)
	bar.add_theme_constant_override("separation", 12)
	add_child(bar)
	_picker = OptionButton.new()
	for name in characters():
		_picker.add_item(name)
	_picker.item_selected.connect(func(i): pick(_picker.get_item_text(i)))
	bar.add_child(_picker)
	_toggle(bar, "Show joints", func(on): show_joints = on)
	_toggle(bar, "Show layers", func(on): show_layers = on; _tint())
	_toggle(bar, "Slow motion", func(on): speed = 0.25 if on else 1.0)
	var back := Button.new()
	back.text = "Back to HQ"
	back.pressed.connect(func(): get_tree().change_scene_to_file(MAIN_SCENE))
	bar.add_child(back)
	_problems_label = Label.new()
	_problems_label.position = Vector2(30, 1046)
	_problems_label.add_theme_color_override("font_color", Color("ff8a8a"))
	add_child(_problems_label)
	var i := 0
	for anim in CutoutRig.ANIMS:
		var cell := Panel.new()
		cell.clip_contents = true
		cell.position = Vector2(30 + (i % COLUMNS) * (CELL.x + 6), 130 + (i / COLUMNS) * (CELL.y + 36))
		cell.size = CELL
		add_child(cell)
		var label := Label.new()
		var a: Dictionary = CutoutRig.ANIMS[anim]
		label.text = "%s  ·  %.2f s%s" % [anim, float(a["length"]), "  ·  loops" if bool(a["loop"]) else ""]
		label.position = cell.position + Vector2(4, CELL.y + 4)
		add_child(label)
		var rig := CutoutRig.new()
		rig.scale = Vector2(PUPPET_SCALE, PUPPET_SCALE)
		rig.position = Vector2(CELL.x / 2.0, CELL.y - 24.0) - CutoutRig.FEET * PUPPET_SCALE
		cell.add_child(rig)
		var joints := Node2D.new()
		joints.z_index = 30
		joints.z_as_relative = false
		joints.draw.connect(_draw_joints.bind(rig, joints))
		rig.add_child(joints)
		rigs[anim] = rig
		i += 1
	pick(character)


## The characters to pick from: the stand-ins, then every drawn folder.
static func characters() -> Array:
	var out: Array = STAND_INS.keys()
	if DirAccess.dir_exists_absolute(CutoutCheck.ROOT):
		for d in DirAccess.get_directories_at(CutoutCheck.ROOT):
			out.append(d)
	return out


## Shows a character: the stand-in, or a folder's layers if they pass the
## check (otherwise the stand-in and the list of problems).
func pick(name: String) -> void:
	character = name
	problems = []
	var layers := {}
	if STAND_INS.has(name):
		layers = CutoutRig.stand_in_parts(STAND_INS[name], UnitLook.for_key("enforcer"))
	else:
		var dir := CutoutCheck.ROOT + "/" + name
		problems = CutoutCheck.check(dir)["problems"]
		layers = CutoutRig.folder_parts(dir)
		if layers.is_empty():
			layers = CutoutRig.stand_in_parts(STAND_INS["Little man (agent)"], UnitLook.for_key("enforcer"))
	for anim in rigs:
		var rig: CutoutRig = rigs[anim]
		var joints: Node2D = rig.get_child(rig.get_child_count() - 1)
		rig.build(layers)
		rig.move_child(joints, -1)
		_restart(anim)
	_tint()
	_problems_label.text = "" if problems.is_empty() else "Still a stand-in. %s: %s" % [name, "; ".join(problems)]


func _process(delta: float) -> void:
	for anim in rigs:
		var rig: CutoutRig = rigs[anim]
		rig.advance(delta * speed)
		if not LOOPS.has(anim) and rig.action == "":
			_waits[anim] = float(_waits.get(anim, 0.0)) + delta * speed
			if float(_waits[anim]) >= REPLAY_PAUSE:
				_restart(anim)
		(rig.get_child(rig.get_child_count() - 1) as Node2D).queue_redraw()


func _restart(anim: String) -> void:
	var rig: CutoutRig = rigs[anim]
	_waits[anim] = 0.0
	rig.action = ""
	if LOOPS.has(anim):
		rig.state = anim
	else:
		rig.state = "down" if anim == "get_up" else "idle"
		rig.play(anim)
	rig.advance(0.0)


func _tint() -> void:
	for anim in rigs:
		var rig: CutoutRig = rigs[anim]
		for part in rig.parts:
			(rig.parts[part] as CanvasItem).self_modulate = LAYER_TINTS.get(str(part).trim_suffix("_lower"), Color.WHITE) \
				if show_layers else Color.WHITE


func _draw_joints(rig: CutoutRig, joints: Node2D) -> void:
	if not show_joints:
		return
	for part in rig.parts:
		var at := joints.to_local((rig.parts[part] as Node2D).global_position)
		joints.draw_circle(at, 9.0, INK)
		joints.draw_circle(at, 6.0, Color("ff3b3b"))


func _toggle(bar: Container, text: String, on_toggle: Callable) -> void:
	var b := CheckButton.new()
	b.text = text
	b.toggled.connect(on_toggle)
	bar.add_child(b)
