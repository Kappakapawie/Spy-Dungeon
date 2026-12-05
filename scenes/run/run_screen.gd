class_name RunScreen
extends Control
## One run, start to finish: recruit an agent, read the briefing, pick a
## route across each operation map node by node (fights with a card or an
## after-action report and level-ups between them; Safehouse, Fence and Intel
## screens), a debrief after each boss, until the agent dies.
## The run is saved after every step, so the game can be closed any time.

const FIGHT_SCENE := "res://scenes/fight/fight_view.tscn"
const MAIN_SCENE := "res://scenes/main.tscn"
const ACCENT := Color("ffd23f")
const BAD := Color("ff6b5b")
## How long the short card between ordinary fights stays up.
const CARD_SECONDS := 1.0

## Set by the main menu before switching here: continue the saved run.
static var resume := false
## Set by the main menu to open a page instead of a run: "codex" or "history".
static var start_page := ""

## Autopilot (command line "--auto=<class>"): plays a whole run with simple
## choices, for screen captures and balance checks. Empty when a person plays.
var auto_class := ""
const AUTO_DELAY := 1.5

var run: RunState
var legacy: Legacy
## Items found during the current mission, shown together at its debrief.
var mission_loot: Array = []

var _layer: Control


func _ready() -> void:
	var background := ColorRect.new()
	background.color = Color("16181e")
	background.material = load("res://art/shaders/halftone_backdrop_material.tres")
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	_layer = Control.new()
	_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_layer)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--auto="):
			auto_class = arg.get_slice("=", 1)
			# Never touch a real saved run or legacy.
			SaveGame.current_path = "user://deaddrop_autopilot.json"
			Legacy.current_path = "user://deaddrop_autopilot_legacy.json"
	legacy = Legacy.load_or_new()
	var page := start_page
	start_page = ""
	if page == "codex":
		show_codex()
		return
	if page == "history":
		show_history()
		return
	if resume and SaveGame.has_save():
		run = SaveGame.load_run()
	resume = false
	if run == null:
		show_recruit()
	elif run.phase == RunState.Phase.MISSION:
		play_next_fight()
	elif run.phase == RunState.Phase.MAP:
		show_map()
	elif run.phase == RunState.Phase.DEAD:
		show_death()
	elif run.phase == RunState.Phase.WON:
		show_victory()
	else:
		show_briefing()


func _clear() -> void:
	for child in _layer.get_children():
		child.queue_free()


func _save() -> void:
	if run != null and run.phase != RunState.Phase.DEAD and run.phase != RunState.Phase.WON:
		SaveGame.save(run)


# --- Recruit ------------------------------------------------------------------

func show_recruit() -> void:
	_clear()
	var column := _column(Vector2(360, 120), 1200)
	column.add_child(_label("Recruit an agent", 44, ACCENT))
	column.add_child(_label("Pick a class. Your agent fights until it dies; then you recruit the next one.", 20, Color.WHITE))
	for class_id in legacy.unlocked:
		var kit := ClassKits.kit(class_id)
		if kit.is_empty():
			continue
		column.add_child(_label("%s  ·  based on the %s\n%s" % [str(kit["name"]), str(kit.get("based_on", "")), str(kit["fantasy"])], 20, Color.WHITE))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		for role in ClassKits.roles(class_id):
			var b := Button.new()
			b.text = "Recruit as %s" % _role_name(str(role))
			b.custom_minimum_size = Vector2(260, 44)
			b.pressed.connect(recruit.bind(class_id, str(role)))
			row.add_child(b)
		column.add_child(row)
	if legacy.tier > 0:
		var tiers := HBoxContainer.new()
		tiers.add_theme_constant_override("separation", 12)
		tiers.add_child(_label("Challenge tier:", 20, Color.WHITE))
		for t in legacy.tier + 1:
			var b := Button.new()
			b.name = "Tier%d" % t
			b.text = "Tier %d" % t
			b.toggle_mode = true
			b.button_pressed = t == legacy.chosen_tier
			b.custom_minimum_size = Vector2(120, 40)
			b.pressed.connect(func() -> void:
				legacy.chosen_tier = t
				legacy.save()
				show_recruit())
			tiers.add_child(b)
		column.add_child(tiers)
	column.add_child(_label(_next_unlock_line(legacy), 18, ACCENT))
	if auto_class != "":
		_auto(recruit.bind(auto_class))


func recruit(class_id: String, role: String = "") -> void:
	run = RunState.start(class_id, role, randi(), legacy)
	mission_loot.clear()
	_save()
	show_briefing()


# --- Briefing -----------------------------------------------------------------

func show_briefing() -> void:
	_clear()
	var column := _column(Vector2(360, 100), 1200)
	column.add_child(_label("Briefing", 44, ACCENT))
	column.add_child(_label("Operation %d of %d  ·  Heat %d  ·  %s" % [
		run.operation, RunState.OPERATIONS, run.heat, run.mission_name()], 24, Color.WHITE))
	var lair := Missions.lair((run.operation - 1) % Missions.lairs().size())
	var waiting := "The head of the Syndicate himself waits at the end: beat him and the run is won." if run.operation >= RunState.OPERATIONS 		else "A Syndicate lieutenant waits at the end; Intel can tell you who."
	column.add_child(_label("Pick your route across the lair: missions, elites, safehouses, the fence and intel. " + waiting, 20, Color.WHITE))
	column.add_child(_label("Twists this operation", 26, ACCENT))
	for id in run.twists():
		column.add_child(_label("%s: %s" % [Twists.POOL[id]["name"], Twists.POOL[id]["description"]], 20, BAD if id == run.twists().back() else Color.WHITE))
	var portrait := ComicPortrait.new(run.player.class_id, run.codename, MapArt.for_map(str(lair["id"])).accent)
	portrait.position = Vector2(1520, 110)
	_layer.add_child(portrait)
	column.add_child(_label("The team", 28, ACCENT))
	var kit := ClassKits.kit(run.player.class_id)
	column.add_child(_label("%s  ·  %s, %s  ·  level %d  (you)" % [run.codename, str(kit["name"]), _role_name(run.player.role), run.player.level], 22, ACCENT))
	for mate in run.teammates:
		var mate_class := str(ClassKits.kit(str(mate["class"])).get("name", mate["class"]))
		column.add_child(_label("%s  ·  %s, %s  ·  level %d" % [str(mate["name"]), mate_class, _role_name(str(mate["role"])), run.player.level], 22, Color.WHITE))
	var roles := ClassKits.roles(run.player.class_id)
	if roles.size() > 1:
		var role_row := HBoxContainer.new()
		role_row.add_theme_constant_override("separation", 12)
		role_row.add_child(_label("Your role this operation:", 20, Color.WHITE))
		for role in roles:
			var b := Button.new()
			b.text = _role_name(str(role))
			b.toggle_mode = true
			b.button_pressed = role == run.player.role
			b.custom_minimum_size = Vector2(160, 40)
			b.pressed.connect(_on_role_chosen.bind(str(role)))
			role_row.add_child(b)
		column.add_child(role_row)
	if not run.fallen_teammates.is_empty():
		column.add_child(_label("Lost so far: " + ", ".join(PackedStringArray(run.fallen_teammates)), 18, BAD))
	var start := Button.new()
	start.text = "Go in"
	start.custom_minimum_size = Vector2(320, 56)
	start.add_theme_font_size_override("font_size", 24)
	start.pressed.connect(_on_start_mission)
	column.add_child(start)
	if auto_class != "":
		_auto(_on_start_mission)


func _on_role_chosen(role: String) -> void:
	run.change_player_role(role)
	_save()
	show_briefing()


func _role_name(role: String) -> String:
	return {"tank": "Tank", "healer": "Healer", "dps": "Damage"}.get(role, role.capitalize())


func _on_start_mission() -> void:
	run.begin_operation()
	mission_loot.clear()
	_save()
	show_map()


# --- The operation map ----------------------------------------------------------

func show_map() -> void:
	if not run.drops.is_empty():
		_show_loot("Elite down" if run.node_type() == "elite" else "Mission cleared", show_map)
		return
	if not run.reward_offers.is_empty():
		_show_reward()
		return
	_clear()
	var column := _column(Vector2(60, 40), 1800)
	column.add_child(_label("Operation %d  ·  Heat %d  ·  %s  ·  %d credits" % [
		run.operation, run.heat, run.mission_name(), run.credits], 36, ACCENT))
	column.add_child(_label(_team_line(), 20, Color.WHITE))
	var twist_names: PackedStringArray = []
	for id in run.twists():
		twist_names.append(str(Twists.POOL[id]["name"]))
	column.add_child(_label("Twists: " + ", ".join(twist_names), 20, BAD))
	if not run.node_rules.is_empty():
		var rules := "Your rules last node:  " + "   ·   ".join(PackedStringArray(run.node_rules.map(func(r): return str(r["text"]))))
		column.add_child(_label(rules, 18, Color(1, 1, 1, 0.8)))
	var edit := Button.new()
	edit.name = "EditRules"
	edit.text = "Rules and consumables"
	edit.custom_minimum_size = Vector2(300, 44)
	edit.pressed.connect(show_rules)
	column.add_child(edit)
	var panel := MapPanel.new(run)
	panel.node_chosen.connect(_on_node_chosen)
	_layer.add_child(panel)
	if auto_class != "":
		var options := run.choices()
		if not options.is_empty():
			_auto(_on_node_chosen.bind(Autopilot.pick_node(run, options)))


func _show_reward() -> void:
	_clear()
	var panel := RewardPanel.new(run.reward_offers, run.node_type() == "elite", run.player)
	panel.position = Vector2(210, 200)
	panel.picked.connect(_on_reward_picked)
	_layer.add_child(panel)
	if auto_class != "":
		_auto(_on_reward_picked.bind(Autopilot.pick_reward(run.player, run.reward_offers, true, run.team_classes())))


func _on_reward_picked(index: int) -> void:
	var kind := str(run.reward_offers[index]["kind"]) if index >= 0 and index < run.reward_offers.size() else ""
	if run.take_reward(index):
		_save()
		# A new behaviour or consumable means a rule to write or check.
		if kind in ["behaviour", "consumable"] and auto_class == "":
			show_rules()
		else:
			show_map()


## The team rolls on what dropped (spec 005), then the screen goes on.
func _show_loot(why: String, then: Callable) -> void:
	_clear()
	var panel := LootPanel.new(run, why)
	panel.position = Vector2(110, 60)
	panel.finished.connect(func() -> void:
		mission_loot.append_array(panel.won)
		_save()
		then.call())
	_layer.add_child(panel)
	if auto_class != "":
		for i in run.drops.size():
			panel.choose(i, Loot.choice_for(run.player, run.drops[0]))
		_auto(func() -> void: panel.finished.emit())


## The rule editor between nodes (story 29): rules, consumables and tactics.
func show_rules() -> void:
	_clear()
	var panel := DebriefPanel.new(run.player, [], DebriefPanel.Context.RULES)
	panel.name = "DebriefPanel"
	panel.position = Vector2(210, 60)
	panel.finished.connect(func() -> void:
		_save()
		show_map())
	_layer.add_child(panel)


func _team_line() -> String:
	var parts: PackedStringArray = []
	var members: Array = [{"id": RunState.PLAYER_ID, "name": run.codename}]
	members.append_array(run.teammates)
	for m in members:
		var state: Dictionary = run.team_state.get(str(m["id"]), {})
		if bool(state.get("downed", false)):
			parts.append("%s DOWN" % str(m["name"]))
		else:
			parts.append("%s %d%%" % [str(m["name"]), roundi(float(state.get("health_fraction", 1.0)) * 100.0)])
	return "Team:  " + "  ·  ".join(parts)


func _on_node_chosen(node_id: String) -> void:
	if not run.choose_node(node_id):
		return
	_arrive(run.op_map.node(node_id), {})


## Enters any node, reachable or not (tests use it to open a node's screen).
func _enter(node_id: String) -> void:
	_arrive(run.op_map.node(node_id), run.enter_node(node_id))


func _arrive(n: Dictionary, result: Dictionary) -> void:
	_save()
	match str(n["type"]):
		"safehouse":
			_show_safehouse(result)
		"fence":
			_show_fence()
		"intel":
			_show_intel(result)
		_:
			play_next_fight()


func _show_safehouse(result: Dictionary) -> void:
	_clear()
	var column := _column(Vector2(210, 30), 1500)
	var revived: Array = result.get("revived", [])
	var panel := DebriefPanel.new(run.player, mission_loot, DebriefPanel.Context.SAFEHOUSE)
	if not revived.is_empty():
		panel.note = "Back on their feet: " + ", ".join(PackedStringArray(revived)) + "."
	panel.name = "DebriefPanel"
	panel.finished.connect(func() -> void:
		mission_loot.clear()
		_save()
		show_map())
	column.add_child(panel)
	if auto_class != "":
		_auto(func() -> void: panel.finished.emit())


func _show_fence() -> void:
	_clear()
	var panel := FencePanel.new(run)
	panel.position = Vector2(210, 60)
	panel.finished.connect(func() -> void:
		_save()
		show_map())
	_layer.add_child(panel)
	if auto_class != "":
		Autopilot.shop(run)
		panel.refresh()
		_auto(func() -> void: panel.finished.emit())


func _show_intel(result: Dictionary) -> void:
	_clear()
	var column := _column(Vector2(360, 200), 1200)
	column.add_child(_label("Intel", 44, ACCENT))
	var bosses: Array = result.get("bosses", [])
	column.add_child(_label("Waiting at the end: " + " and ".join(PackedStringArray(bosses)) + ".", 26, Color.WHITE))
	var revealed: Array = result.get("revealed", [])
	var nodes := revealed.filter(func(id): return id != "boss").size()
	column.add_child(_label("Every node on the map is now marked (%d were hidden)." % nodes, 20, Color.WHITE))
	var coming := str(result.get("next_twist", ""))
	if coming != "":
		column.add_child(_label("Next operation's twist: %s (%s)" % [Twists.POOL[coming]["name"], Twists.POOL[coming]["description"]], 20, ACCENT))
	var back := Button.new()
	back.text = "Back to the map"
	back.custom_minimum_size = Vector2(260, 52)
	back.pressed.connect(show_map)
	column.add_child(back)
	if auto_class != "":
		_auto(show_map)


# --- Fights -------------------------------------------------------------------

func play_next_fight() -> void:
	_clear()
	var view: FightView = load(FIGHT_SCENE).instantiate()
	view.run_mode = true
	view.run_setup = run.next_fight_setup()
	view.rng_seed = run.fight_seed()
	view.player_id = RunState.PLAYER_ID
	view.progress = run.player
	var label := run.mission_name() + "  ·  Mission, fight %d of %d" % [run.fight_index + 1, run.fights_in_mission()]
	if run.is_boss_fight():
		label = str(Bosses.names().get(run.boss_id(), "Boss")) + "  ·  " + run.mission_name()
	elif run.node_type() == "elite":
		label = "Hunter team  ·  " + run.mission_name()
	view.run_title = label
	view.map_id = str(Missions.lair(run.lair_index)["id"])
	view.fight_finished.connect(_on_fight_finished)
	_layer.add_child(view)


func _on_fight_finished(enc: Encounter) -> void:
	var report := run.resolve_fight(enc)
	_save()
	_clear()
	if not bool(report["notable"]):
		_show_card(report)
		return
	var panel := AfterActionPanel.new(report, RunState.PLAYER_ID)
	panel.position = Vector2(310, 60)
	panel.finished.connect(_after_report.bind(report))
	_layer.add_child(panel)
	if auto_class != "":
		_auto(_after_report.bind(report))


## A short card for an ordinary fight, then straight on to the next one
## (spec 002: never waiting).
func _show_card(report: Dictionary) -> void:
	var card := PanelContainer.new()
	card.name = "FightCard"
	card.position = Vector2(660, 440)
	card.custom_minimum_size = Vector2(600, 0)
	var column := VBoxContainer.new()
	card.add_child(column)
	var summary: Dictionary = report["summary"]
	column.add_child(_label("FIGHT WON  ·  fight %d of %d" % [int(report["fight"]), int(report["fights"])], 34, ACCENT))
	var line := "+%d XP  ·  +%d credits" % [int(report["xp"]), int(report["credits"])]
	if not (report["loot"] as Array).is_empty():
		line += "  ·  %d item%s found" % [(report["loot"] as Array).size(), "" if (report["loot"] as Array).size() == 1 else "s"]
	line += "  ·  %.0f s" % float(summary.get("seconds", 0.0))
	column.add_child(_label(line, 20, Color.WHITE))
	if not (report.get("rules", []) as Array).is_empty():
		column.add_child(_label(FightReport.rule_line(report["rules"]), 18, Color.WHITE))
	for child in column.get_children():
		(child as Label).custom_minimum_size = Vector2(560, 0)
	_layer.add_child(card)
	get_tree().create_timer(CARD_SECONDS).timeout.connect(func() -> void:
		if is_instance_valid(card) and card.is_inside_tree():
			_after_report(report))


func _after_report(report: Dictionary) -> void:
	if run.phase == RunState.Phase.DEAD:
		show_death()
	elif run.phase == RunState.Phase.WON:
		show_victory()
	elif run.player.has_pending_choices():
		_show_level_up(report)
	else:
		_continue_mission(report)


func _show_level_up(report: Dictionary) -> void:
	_clear()
	var panel := LevelUpPanel.new(run.player)
	panel.position = Vector2(100, 60)
	panel.finished.connect(_on_level_up_done.bind(report))
	_layer.add_child(panel)
	if auto_class != "":
		Autopilot.choose(run.player, run.team_classes())
		panel.refresh()
		_auto(_on_level_up_done.bind(report))


func _on_level_up_done(report: Dictionary) -> void:
	_save()
	_continue_mission(report)


func _continue_mission(report: Dictionary) -> void:
	if bool(report["operation_complete"]):
		if not run.drops.is_empty():
			_show_loot("Boss down", _show_debrief)
			return
		_show_debrief()
	elif bool(report["node_complete"]):
		show_map()  # shows the reward choice first when one is waiting
	else:
		play_next_fight()


func _show_debrief() -> void:
	_clear()
	var panel := DebriefPanel.new(run.player, mission_loot, DebriefPanel.Context.BOSS)
	panel.position = Vector2(210, 60)
	panel.finished.connect(_on_debrief_done)
	_layer.add_child(panel)
	if auto_class != "":
		for item in mission_loot:
			if run.player.bag.has(item) and run.player.upgrade_score(item) > 0.0:
				run.player.equip(str(item["id"]))
		panel.refresh()
		_auto(_on_debrief_done)


func _on_debrief_done() -> void:
	mission_loot.clear()
	_save()
	show_briefing()


# --- Death --------------------------------------------------------------------

func show_death() -> void:
	_clear()
	SaveGame.clear()
	var column := _column(Vector2(260, 60), 1400)
	column.add_child(_label("AGENT %s IS DEAD" % run.codename.to_upper(), 52, BAD))
	var portrait := ComicPortrait.new(run.player.class_id, run.codename, BAD, true)
	portrait.position = Vector2(1540, 70)
	_layer.add_child(portrait)
	var kit := ClassKits.kit(run.player.class_id)
	column.add_child(_label("%s, level %d  ·  %s  ·  %s" % [str(kit["name"]), run.player.level,
		str(run.death.get("cause", "")), str(run.death.get("where", ""))], 22, Color.WHITE))
	column.add_child(_label("Operation %d  ·  Heat %d  ·  %d fights won  ·  %d nodes cleared  ·  %d kills  ·  %s in the field" % [
		run.operation, run.heat, run.fights_won, run.missions_won, run.kills,
		FightLog.timestamp(roundi(run.game_seconds * Encounter.TICKS_PER_SECOND))], 20, Color.WHITE))
	var recap: Dictionary = run.death.get("recap", {})
	if not recap.is_empty():
		column.add_child(_label("Death recap: the last ten seconds", 26, ACCENT))
		column.add_child(_label("Finished off by %s. %d damage taken, %d healing received." % [
			str(recap["killer"]), roundi(float(recap["damage"])), roundi(float(recap["healing"]))], 20, Color.WHITE))
		var lines: Array = recap["lines"]
		for line in lines.slice(maxi(0, lines.size() - 8)):
			column.add_child(_label(str(line), 16, Color(1, 1, 1, 0.75)))
		column.add_child(_label("What could have saved them: " + str(recap["hint"]), 20, ACCENT))
	var rules: Array = run.death.get("rules", [])
	if not rules.is_empty():
		column.add_child(_label("What made the difference: your rules in the last fight", 26, ACCENT))
		for row in rules:
			column.add_child(_label(str(row["text"]), 18, Color.WHITE if int(row["fired"]) > 0 else Color(1, 1, 1, 0.5)))
	_legacy_result(column)


## The run is won: what made the difference, the twists beaten, then the
## unlock track.
func show_victory() -> void:
	_clear()
	SaveGame.clear()
	var column := _column(Vector2(260, 60), 1400)
	column.add_child(_label("THE SYNDICATE HAS FALLEN", 52, ACCENT))
	var portrait := ComicPortrait.new(run.player.class_id, run.codename, ACCENT, false)
	portrait.position = Vector2(1540, 70)
	_layer.add_child(portrait)
	var kit := ClassKits.kit(run.player.class_id)
	column.add_child(_label("Agent %s, %s level %d, brought down the head of the Syndicate at %s." % [
		run.codename, str(kit["name"]), run.player.level, str(run.victory.get("where", ""))], 22, Color.WHITE))
	column.add_child(_label("%d operations  ·  Heat %d  ·  %d fights won  ·  %d nodes cleared  ·  %d kills  ·  %s in the field" % [
		run.operation, run.heat, run.fights_won, run.missions_won, run.kills,
		FightLog.timestamp(roundi(run.game_seconds * Encounter.TICKS_PER_SECOND))], 20, Color.WHITE))
	column.add_child(_label("What made the difference", 26, ACCENT))
	for line in run.victory.get("difference", []):
		column.add_child(_label("•  " + str(line), 20, Color.WHITE))
	_legacy_result(column)


## The unlock track at the end of a run: points earned, anything unlocked,
## the next unlock, and for a win the new tier, the win reward and the hall
## of fame (ticket 002/06).
func _legacy_result(column: VBoxContainer) -> void:
	var result := legacy.finish_run(run, run.estimated_minutes())
	legacy.save()
	column.add_child(_label("Legacy", 26, ACCENT))
	if int(result["points"]) > 0 or not run.legacy_recorded:
		column.add_child(_label("+%d legacy points  (%d nodes cleared, Elites and bosses worth more in later operations%s)" % [
			int(result["points"]), run.nodes_cleared, ", plus the win bonus" if run.phase == RunState.Phase.WON else ""], 20, Color.WHITE))
	for entry in result["unlocked"]:
		column.add_child(_label("UNLOCKED: %s  ·  %s" % [str(entry["name"]), str(entry["description"])], 22, ACCENT))
	if str(result["win_reward"]) != "":
		var reward: Dictionary = Legacy.WIN_REWARDS[str(result["win_reward"])]
		column.add_child(_label("WIN REWARD: %s  ·  %s" % [str(reward["name"]), str(reward["description"])], 22, ACCENT))
	if run.phase == RunState.Phase.WON:
		column.add_child(_label("Challenge tier %d is open: more Heat and one more twist from the start. You're in the hall of fame." % legacy.tier, 20, ACCENT))
	column.add_child(_label(_next_unlock_line(legacy), 20, Color.WHITE))
	column.add_child(_back_button())
	if auto_class != "":
		_auto(func() -> void: get_tree().change_scene_to_file(MAIN_SCENE))


static func _next_unlock_line(l: Legacy) -> String:
	var next := l.next_unlock()
	if next.is_empty():
		return "Every unlock on the track is yours."
	return "Next unlock: %s  ·  %d of %d points (%d to go)" % [str(next["name"]), l.points, int(next["cost"]), l.points_needed()]


func _back_button() -> Button:
	var back := Button.new()
	back.text = "Back to HQ"
	back.custom_minimum_size = Vector2(260, 52)
	back.pressed.connect(func() -> void: get_tree().change_scene_to_file(MAIN_SCENE))
	return back


# --- Codex and history ------------------------------------------------------------

func show_codex() -> void:
	_clear()
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(260, 40)
	scroll.size = Vector2(1400, 1000)
	_layer.add_child(scroll)
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(1360, 0)
	column.add_theme_constant_override("separation", 10)
	scroll.add_child(column)
	column.add_child(_back_button())
	column.add_child(_label("Codex", 44, ACCENT))
	column.add_child(_label("Classes", 28, ACCENT))
	for c in Codex.classes():
		var state := "unlocked" if legacy.unlocked.has(str(c["id"])) else "locked"
		column.add_child(_label("%s  (based on %s, %s)" % [str(c["name"]), str(c["based_on"]), state], 22, Color.WHITE))
		column.add_child(_label(str(c["text"]), 17, Color(1, 1, 1, 0.75)))
	column.add_child(_label("Bosses and the spies behind them", 28, ACCENT))
	for b in Codex.bosses():
		column.add_child(_label("%s, inspired by %s" % [str(b["name"]), str(b["inspired_by"])], 22, Color.WHITE))
		column.add_child(_label(str(b["history"]), 17, Color(1, 1, 1, 0.75)))
		column.add_child(_label("In the game: " + str(b["mechanic"]), 17, ACCENT))


func show_history() -> void:
	_clear()
	var column := _column(Vector2(260, 60), 1400)
	column.add_child(_back_button())
	column.add_child(_label("Run history", 44, ACCENT))
	if legacy.history.is_empty():
		column.add_child(_label("No agents lost yet.", 20, Color.WHITE))
	var recent: Array = legacy.history.slice(maxi(0, legacy.history.size() - 15))
	recent.reverse()
	for h in recent:
		var kit := ClassKits.kit(str(h["class"]))
		column.add_child(_label("%s  ·  %s level %d  ·  Operation %d, Heat %d  ·  %d missions, %d fights  ·  %.0f min  ·  %s (%s)" % [
			str(h["codename"]), str(kit.get("name", h["class"])), int(h["level"]), int(h["operation"]), int(h["heat"]),
			int(h["missions"]), int(h["fights"]), float(h["minutes"]), str(h["cause"]), str(h["where"])], 18, Color.WHITE))
	column.add_child(_label(_next_unlock_line(legacy), 20, ACCENT))
	var owned: PackedStringArray = []
	for entry in Legacy.track().slice(0, legacy.bought):
		owned.append(str(entry["name"]))
	if not owned.is_empty():
		column.add_child(_label("Unlocked so far: " + ", ".join(owned), 18, Color.WHITE))
	column.add_child(_label("Hall of fame", 28, ACCENT))
	if legacy.hall_of_fame.is_empty():
		column.add_child(_label("No agent has brought down the Syndicate yet.", 18, Color.WHITE))
	for h in legacy.hall_of_fame:
		column.add_child(_label("%s  ·  %s level %d  ·  challenge tier %d  ·  %.0f min" % [str(h["codename"]),
			str(ClassKits.kit(str(h["class"])).get("name", h["class"])), int(h["level"]), int(h["tier"]), float(h["minutes"])], 18, ACCENT))


# --- Helpers ------------------------------------------------------------------

## Calls a step after a short pause, so captures show each screen.
func _auto(step: Callable) -> void:
	await get_tree().create_timer(AUTO_DELAY).timeout
	if is_inside_tree():
		step.call()



func _column(at: Vector2, width: float) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.position = at
	column.custom_minimum_size = Vector2(width, 0)
	column.add_theme_constant_override("separation", 14)
	_layer.add_child(column)
	return column


func _label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(1100, 0)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l
