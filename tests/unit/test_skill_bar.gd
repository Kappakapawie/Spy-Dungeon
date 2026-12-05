extends GutTest
## Spec 005, ticket 02: the skill bar, between fights and in the fight.


func _full_progress() -> AgentProgress:
	var p := AgentProgress.new("infiltrator", "dps", 10)
	for id in ClassKits.learnable("infiltrator", "dps").slice(0, 5):
		p.learn_skill(str(id))
	return p


func _unslotted(p: AgentProgress) -> String:
	for id in p.known_skills():
		if not p.slotted.has(id):
			return id
	return ""


func test_a_skill_dropped_on_a_full_bar_replaces_the_one_it_lands_on() -> void:
	var p := _full_progress()
	assert_eq(p.slotted.size(), AgentBuilder.MAX_SLOTTED, "a level 10 agent fills the bar")
	var spare := _unslotted(p)
	assert_ne(spare, "", "and knows a skill more")
	var bar := SkillBar.new(p, true)
	var replaced := str(p.slotted[2])
	assert_true(bar.drop_on_slot(spare, 2), "dropped on the third slot")
	assert_eq(str(p.slotted[2]), spare, "the new skill sits where it was dropped")
	assert_false(p.slotted.has(replaced), "the old one is off the bar")
	assert_eq(p.slotted.size(), AgentBuilder.MAX_SLOTTED, "still full")


func test_dragging_a_skill_off_the_bar_unslots_it() -> void:
	var p := _full_progress()
	var bar := SkillBar.new(p, true)
	var gone := str(p.slotted[0])
	assert_true(bar.drop_off(gone))
	assert_false(p.slotted.has(gone))
	assert_true(bar.tray().has(gone), "it goes back beside the bar")


func test_the_last_skill_stays_on_the_bar() -> void:
	var p := AgentProgress.new("infiltrator", "dps", 1)
	var bar := SkillBar.new(p, true)
	while p.slotted.size() > 1:
		bar.drop_off(str(p.slotted[-1]))
	assert_false(bar.drop_off(str(p.slotted[0])), "an agent keeps at least one skill")


func test_a_known_skill_dropped_on_a_bar_with_room_goes_where_it_lands() -> void:
	var p := _full_progress()
	var bar := SkillBar.new(p, true)
	var off := str(p.slotted[1])
	bar.drop_off(off)
	assert_true(bar.drop_on_slot(off, 0))
	assert_eq(str(p.slotted[0]), off)


func test_the_agent_fights_with_the_skills_on_the_bar() -> void:
	var p := _full_progress()
	var bar := SkillBar.new(p, true)
	bar.drop_off(str(p.slotted[0]))
	var unit := SimUnit.from_dict(AgentBuilder.build(p.build_spec({"id": "me"})))
	var skills := ClassKits.kit(p.class_id)["skills"] as Dictionary
	var fought: Array = []
	for a in unit.abilities:
		if skills.has(a.id):
			fought.append(a.id)
	for id in bar.slots():
		assert_true(fought.has(id), "%s is on the bar and in the fight" % id)
	for id in fought:
		assert_true(bar.slots().has(id), "%s is in the fight and on the bar" % id)


func test_icons_mark_signature_skills_and_tooltips_say_what_skills_do() -> void:
	var sig := str(ClassKits.signatures("infiltrator", "dps")[0])
	assert_true(SkillBar.icon("infiltrator", sig)["signature"])
	assert_false(SkillBar.icon("infiltrator", "quick_cut")["signature"])
	var tip := SkillBar.tooltip("infiltrator", "kick")
	assert_string_contains(tip, "Kick")
	assert_string_contains(tip, "Interrupts")
	assert_string_contains(tip, "10 s cooldown")
	assert_string_contains(SkillBar.tooltip("infiltrator", "take_down"), "Off balance")


func test_in_a_real_fight_a_used_skill_shows_its_cooldown_and_the_rule_that_fired_it() -> void:
	# The Enforcer taunts early, and taunt has a cooldown.
	var p := AgentProgress.new("enforcer", str(ClassKits.roles("enforcer")[0]), 1)
	var enc := Encounter.new(FirstPlayable.setup(FirstPlayable.DIFFICULTY, p), 1)
	var bar := SkillBar.new(p, false)
	var me := enc.unit(FirstPlayable.PLAYER_ID)
	var seen := 0
	var fired := {}
	var cooled := false
	while enc.outcome == Encounter.Outcome.ONGOING and enc.tick < 900:
		enc.step()
		while seen < enc.events.size():
			var e := enc.events[seen]
			seen += 1
			bar.feed(e, FirstPlayable.PLAYER_ID)
			if str(e["type"]) == "rule_fired" and str(e["source"]) == FirstPlayable.PLAYER_ID:
				fired = e
		if fired.is_empty():
			continue
		var used := str(fired["ability"])
		assert_true(bar.state(used, me)["used"], "the skill lights up")
		assert_eq(bar.rule(), "Rule %d: %s" % [int(fired["rule"]) + 1, str(fired["label"])], "the rule in the event")
		var ab := me.ability(used)
		if ab != null and ab.cooldown > 0.0:
			assert_gt(float(bar.state(used, me)["cooldown"]), 0.0, "%s cools down" % used)
			cooled = true
			break
		fired = {}
		bar.advance(SkillBar.FLASH_SECONDS + 0.01)
		assert_false(bar.state(used, me)["used"], "the flash fades")
	assert_true(cooled, "a skill with a cooldown was used")


func test_the_bar_steps_aside_for_a_cinematic_beat() -> void:
	var view = add_child_autofree(load("res://scenes/fight/fight_view.tscn").instantiate())
	view.speed = 1.0
	view._burst_in = 0.0
	view._process(0.1)
	assert_true(view.skill_bar().visible, "on screen in the fight")
	var enemy := ""
	for u in view.encounter.units:
		if u.team == SimUnit.Team.ENEMIES:
			enemy = u.id
	view._start_beat({"kind": "combo_kill", "special": true, "tick": 0, "agents": [], "target": enemy,
		"seconds": CinematicDirector.SPECIAL_SECONDS, "priority": 4})
	view._process(0.5)
	assert_false(view.skill_bar().visible, "gives way to the beat")
	for c in view._captions:
		assert_false(str(c["text"]).begins_with("Rule "), "no rule captions over the agent")
