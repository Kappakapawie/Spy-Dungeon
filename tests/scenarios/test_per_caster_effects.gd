extends GutTest
## Spec 003, ticket 01: each agent's effects are their own, and no agent
## skill fires to do nothing.


func _dummy(extra: Dictionary = {}) -> Dictionary:
	var d := {"id": "E", "name": "Dummy", "team": "enemies", "max_health": 1000000.0, "x": 1.0}
	d.merge(extra, true)
	return d


func _agent(id: String, abilities: Array, extra: Dictionary = {}) -> Dictionary:
	var d := {"id": id, "name": id, "team": "agents", "max_health": 5000.0, "abilities": abilities}
	d.merge(extra, true)
	return d


func _toxin(cooldown: float = 1.0) -> Dictionary:
	return {"id": "toxin_shot", "name": "Toxin", "effect": "none", "cooldown": cooldown, "reach": 30.0,
		"apply": {"id": "toxin", "name": "Toxin", "kind": "dot", "amount": 10.0, "duration": 10.0}}


func _copies(u: SimUnit, effect_id: String) -> Array:
	return u.effects.filter(func(e): return e.id == effect_id)


func test_two_agents_with_the_same_poison_both_tick() -> void:
	var enc := Encounter.new({"units": [_agent("A1", [_toxin()]), _agent("A2", [_toxin()]), _dummy()]}, 1)
	enc.step_seconds(3.0)
	assert_eq(_copies(enc.unit("E"), "toxin").size(), 2, "one poison from each agent")
	var sources := {}
	for e in enc.events_of_type("damage"):
		if e["ability"] == "toxin":
			sources[e["source"]] = true
	assert_eq(sources.keys().size(), 2, "both poisons deal damage")
	assert_true(enc.unit("E").has_effect_from("toxin", "A1"))
	assert_true(enc.unit("E").has_effect_from("toxin", "A2"))


func test_reapplying_your_own_effect_refreshes_it() -> void:
	var stab := {"id": "stab", "name": "Stab", "amount": 1.0, "cooldown": 2.0, "reach": 30.0,
		"apply": {"id": "toxin", "name": "Toxin", "kind": "dot", "amount": 10.0, "duration": 10.0}}
	var enc := Encounter.new({"units": [_agent("A1", [stab]), _dummy()]}, 1)
	enc.step_seconds(4.5)
	var copies := _copies(enc.unit("E"), "toxin")
	assert_eq(copies.size(), 1, "still one copy of your own poison")
	assert_gt(int(copies[0].ticks_left), 90, "refreshed by the last stab, not running down from the first")


func test_two_agents_exposing_a_target_both_count() -> void:
	var expose := {"id": "expose", "name": "Expose", "effect": "none", "cooldown": 30.0, "reach": 30.0,
		"apply": {"id": "exposed", "name": "Exposed", "kind": "damage_taken", "amount": 1.5, "duration": 20.0}}
	var enc := Encounter.new({"units": [_agent("A1", [expose]), _agent("A2", [expose]), _dummy()]}, 1)
	enc.step_seconds(1.0)
	assert_almost_eq(enc.unit("E").damage_taken_multiplier(), 2.25, 0.001, "1.5 x 1.5")


func test_enemy_effects_on_agents_keep_one_copy() -> void:
	var venom := {"id": "venom", "name": "Venom", "effect": "none", "cooldown": 1.0, "reach": 30.0,
		"apply": {"id": "venom", "name": "Venom", "kind": "dot", "amount": 10.0, "duration": 10.0}}
	var enc := Encounter.new({"units": [_agent("A1", []), _dummy({"id": "E1", "abilities": [venom]}),
		_dummy({"id": "E2", "abilities": [venom], "y": 1.0})]}, 1)
	enc.step_seconds(3.0)
	assert_eq(_copies(enc.unit("A1"), "venom").size(), 1, "enemies keep sharing one copy, as before")


# --- Never doing nothing ---------------------------------------------------------------

func _no_effect_from_agents(enc: Encounter) -> Array:
	var agents := {}
	for u in enc.units:
		if u.team == SimUnit.Team.AGENTS:
			agents[u.id] = true
	return enc.events_of_type("no_effect").filter(func(e): return agents.has(str(e["source"])))


func test_a_heal_is_not_cast_on_a_full_health_team() -> void:
	var mend := {"id": "mend", "name": "Mend", "effect": "heal", "amount": 300.0, "target": "ally", "reach": 30.0}
	var enc := Encounter.new({"units": [_agent("H", [mend], {"role": "healer"}), _dummy()]}, 1)
	enc.step_seconds(5.0)
	assert_eq(enc.events_of_type("ability_used").filter(func(e): return e["ability"] == "mend").size(), 0)


func test_a_cast_whose_target_dies_finds_another_target() -> void:
	var blast := {"id": "blast", "name": "Blast", "amount": 500.0, "cast": 2.0, "reach": 30.0}
	var enc := Encounter.new({"units": [_agent("A1", [blast]),
		_dummy({"id": "E1", "max_health": 50.0}), _dummy({"id": "E2", "y": 2.0})]}, 1)
	enc.step_seconds(0.5)
	enc.unit("E1").health = 0.0
	enc.unit("E1").downed = true
	enc.step_seconds(2.0)
	assert_eq(_no_effect_from_agents(enc).size(), 0, "the cast lands on someone")
	assert_gt(enc.events_of_type("damage").filter(func(e): return e["ability"] == "blast").size(), 0)


func test_no_agent_skill_does_nothing_over_a_run_of_fights() -> void:
	var wasted: Array = []
	var casts := 0
	for s in [1, 2, 3]:
		var run := RunState.start("confessor", "healer", s)
		run.begin_operation()
		var fights := 0
		while run.phase != RunState.Phase.DEAD and fights < 4:
			if run.phase == RunState.Phase.MAP:
				if not Autopilot.travel(run):
					break
				continue
			var enc := Encounter.new(run.next_fight_setup(), run.fight_seed())
			enc.run(200.0)
			casts += enc.events_of_type("ability_used").size()
			wasted.append_array(_no_effect_from_agents(enc))
			run.resolve_fight(enc)
			fights += 1
	gut.p("NOEFFECT %d of %d casts did nothing" % [wasted.size(), casts])
	var names := {}
	for e in wasted:
		names[str(e["ability"])] = int(names.get(str(e["ability"]), 0)) + 1
	assert_eq(wasted.size(), 0, "skills that did nothing: %s" % names)
