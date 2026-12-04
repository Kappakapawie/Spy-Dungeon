extends GutTest
## Rules-only healers (Chameleon, Confessor, Diplomat and Quartermaster as
## healers) act only through rules. The autopilot gives every skill they have a
## rule, so AI teammates use what they learn (decision 0049; found by ticket
## 003/10's piece report).

const RULES_ONLY := [["chameleon", "healer"], ["confessor", "healer"], ["diplomat", "healer"], ["quartermaster", "healer"]]


func _maxed(class_id: String, role: String, s: int) -> AgentProgress:
	var p := AgentProgress.new(class_id, role, s)
	while p.level < AgentProgress.MAX_LEVEL:
		p.gain_xp(AgentProgress.xp_for_next(p.level))
		Autopilot.choose(p)
	return p


func _uses(p: AgentProgress) -> Array:
	return p.rules.map(func(r): return str(r.get("use", "")))


func test_no_rule_waits_on_a_skill_the_agent_lacks_while_a_skill_it_has_goes_unused() -> void:
	for build in RULES_ONLY:
		for s in [1, 2, 3]:
			var p := _maxed(build[0], build[1], s)
			var uses := _uses(p)
			var unruled: Array = p.slotted.filter(func(id): return not uses.has(id))
			for use in uses:
				if ClassKits.kit(p.class_id)["skills"].has(use):
					assert_true(p.slotted.has(use) or unruled.is_empty(),
						"%s %d: rule for %s, which it lacks, while %s go unused" % [build[0], s, use, unruled])
			assert_true(unruled.is_empty() or p.rules.size() >= p.rule_slots, "%s %d: free rule slots and %s unused" % [build[0], s, unruled])


func test_a_learned_heal_gets_a_rule_and_fires() -> void:
	var p := AgentProgress.new("quartermaster", "healer", 1)
	p.learn_skill("healing_beacon")
	Autopilot.choose(p)
	assert_has(_uses(p), "healing_beacon")
	assert_does_not_have(_uses(p), "adrenal_shot", "not learned, so its default rule made way")
	var spec := p.build_spec({"id": "Q", "x": 0.0})
	var hurt := {"id": "T", "name": "Tank", "team": "agents", "tank": true, "max_health": 5000.0, "health": 1500.0, "x": 1.0}
	var enc := Encounter.new({"units": [AgentBuilder.build(spec), hurt,
		{"id": "E", "name": "Dummy", "team": "enemies", "max_health": 1000000.0, "x": 3.0}]}, 1)
	enc.step_seconds(10.0)
	var fired := enc.events_of_type("ability_used").filter(func(e): return e["source"] == "Q" and e["ability"] == "healing_beacon")
	assert_gt(fired.size(), 0, "Healing Beacon goes on the hurt tank")


func test_urgent_rules_come_before_top_ups_and_fillers() -> void:
	for build in RULES_ONLY:
		var p := _maxed(build[0], build[1], 4)
		var seen_always := false
		var last_below := 0.0
		for r in p.rules:
			var when := str(r["when"])
			if when == "always":
				seen_always = true
			else:
				assert_false(seen_always, "%s: %s after an always rule" % [build[0], r["use"]])
			if when == "ally_health_below":
				assert_gte(float(r["below"]), last_below, "%s: lower thresholds first" % build[0])
				last_below = float(r["below"])


func test_agents_that_are_not_rules_only_keep_their_rules() -> void:
	var p := AgentProgress.new("enforcer", "tank", 1)
	var before := p.rules.duplicate(true)
	p.learn_skill(str(ClassKits.learnable("enforcer", "tank")[0]))
	Autopilot.choose(p)
	assert_eq_deep(p.rules, before)
