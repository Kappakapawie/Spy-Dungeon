extends GutTest
## Spec 003, ticket 02: openings one agent leaves on an enemy, and exploits
## any agent cashes them in with.


func _dummy(extra: Dictionary = {}) -> Dictionary:
	var d := {"id": "E", "name": "Dummy", "team": "enemies", "max_health": 1000000.0, "x": 1.0}
	d.merge(extra, true)
	return d


func _agent(id: String, abilities: Array, extra: Dictionary = {}) -> Dictionary:
	var d := {"id": id, "name": id, "team": "agents", "max_health": 5000.0, "abilities": abilities}
	d.merge(extra, true)
	return d


## A demo setup for an opening: no damage, just the opening.
func _setup(opening: String, cooldown: float = 30.0) -> Dictionary:
	return {"id": "open_" + opening, "name": "Open " + opening, "effect": "none", "cooldown": cooldown,
		"reach": 30.0, "opens": opening}


## A demo exploit: 100 damage, three times as much on its opening.
func _exploit(opening: String, extra: Dictionary = {}) -> Dictionary:
	var d := {"id": "cash_" + opening, "name": "Cash " + opening, "amount": 100.0, "reach": 30.0,
		"physical": false, "cooldown": 5.0, "exploits": opening, "exploit": {"damage": 3.0}}
	d.merge(extra, true)
	return d


func _hits(enc: Encounter, ability_id: String) -> Array:
	return enc.events_of_type("damage").filter(func(e): return e["ability"] == ability_id)


func test_every_opening_can_be_left_on_an_enemy() -> void:
	for opening in Openings.IDS:
		var enc := Encounter.new({"units": [_agent("A", [_setup(opening)]), _dummy()]}, 1)
		enc.step_seconds(0.5)
		assert_true(enc.unit("E").has_opening(opening), opening)
		assert_gt(Openings.duration(opening), 0.0)
		assert_ne(Openings.marker(opening), "", "a marker to draw for " + opening)


func test_an_exploit_on_its_opening_hits_three_times_as_hard_and_names_both_agents() -> void:
	var enc := Encounter.new({"units": [_agent("S", [_setup("doused")]),
		_agent("X", [_exploit("doused")], {"x": 0.5}), _dummy()]}, 1)
	enc.step_seconds(1.0)
	var hits := _hits(enc, "cash_doused")
	assert_eq(hits.size(), 1)
	assert_almost_eq(float(hits[0]["amount"]), 300.0, 0.01, "three times 100")
	var combos := enc.events_of_type("combo")
	assert_eq(combos.size(), 1)
	assert_eq(str(combos[0]["setup"]), "S", "who left the opening")
	assert_eq(str(combos[0]["source"]), "X", "who cashed it in")
	assert_eq(str(combos[0]["opening"]), "doused")
	assert_false(enc.unit("E").has_opening("doused"), "cashing it in uses it up")


func test_an_exploit_without_its_opening_does_its_normal_hit() -> void:
	var enc := Encounter.new({"units": [_agent("X", [_exploit("doused")]), _dummy()]}, 1)
	enc.step_seconds(0.5)
	assert_almost_eq(float(_hits(enc, "cash_doused")[0]["amount"]), 100.0, 0.01)
	assert_eq(enc.events_of_type("combo").size(), 0)


func test_an_exploit_can_keep_the_opening_add_an_effect_and_refund_its_cost() -> void:
	var exploit := _exploit("marked", {"cost": 40.0, "exploit": {"damage": 1.0, "keep": true, "refund": true,
		"apply": {"id": "bleed", "name": "Bleed", "kind": "dot", "amount": 20.0, "duration": 6.0}}})
	var enc := Encounter.new({"units": [_agent("S", [_setup("marked")]),
		_agent("X", [exploit], {"resource": "focus", "max_resource": 100.0}), _dummy()]}, 1)
	enc.step_seconds(1.0)
	assert_eq(enc.events_of_type("combo").size(), 1)
	assert_true(enc.unit("E").has_opening("marked"), "kept")
	assert_true(enc.unit("E").has_effect("bleed"), "the extra effect")
	assert_almost_eq(enc.unit("X").resource, 100.0, 1.0, "the cost came back")


func test_blinded_enemies_deal_half_damage() -> void:
	var punch := {"id": "punch", "name": "Punch", "amount": 100.0, "cooldown": 1.0, "physical": false}
	var plain := Encounter.new({"units": [_agent("A", []), _dummy({"abilities": [punch]})]}, 1)
	plain.step_seconds(0.5)
	var blind := Encounter.new({"units": [_agent("A", [_setup("blinded")]), _dummy({"abilities": [punch]})]}, 1)
	blind.step_seconds(1.5)
	var hit := float(_hits(plain, "punch")[0]["amount"])
	var blinded := float(_hits(blind, "punch").back()["amount"])
	assert_almost_eq(blinded, hit * 0.5, 0.01)


func test_asleep_enemies_do_nothing_and_wake_when_hurt_except_by_an_exploit() -> void:
	var punch := {"id": "punch", "name": "Punch", "amount": 100.0, "cooldown": 1.0}
	var enc := Encounter.new({"units": [_agent("A", [_setup("asleep")]), _dummy({"abilities": [punch]})]}, 1)
	enc.step_seconds(0.2)
	assert_true(enc.unit("E").is_disabled(), "asleep")
	var before := _hits(enc, "punch").size()
	enc.step_seconds(3.0)
	assert_eq(_hits(enc, "punch").size(), before, "no punches while asleep")
	# A plain hit wakes it.
	var waker := Encounter.new({"units": [_agent("A", [_setup("asleep"), {"id": "jab", "name": "Jab", "amount": 10.0,
		"cooldown": 2.0, "reach": 30.0}]), _dummy()]}, 1)
	waker.step_seconds(3.0)
	assert_false(waker.unit("E").has_opening("asleep"), "the jab woke it")
	# An exploit of Asleep doesn't wake it before it lands.
	var finisher := Encounter.new({"units": [_agent("S", [_setup("asleep")]),
		_agent("X", [_exploit("asleep", {"exploit": {"damage": 4.0}})], {"x": 0.5}), _dummy()]}, 1)
	finisher.step_seconds(1.0)
	assert_almost_eq(float(_hits(finisher, "cash_asleep")[0]["amount"]), 400.0, 0.01)


func test_one_of_each_opening_per_enemy_whoever_leaves_it() -> void:
	var enc := Encounter.new({"units": [_agent("S1", [_setup("doused")]), _agent("S2", [_setup("doused")]), _dummy()]}, 1)
	enc.step_seconds(0.5)
	var doused := enc.unit("E").effects.filter(func(e): return e.id == "doused")
	assert_eq(doused.size(), 1)


func test_a_rule_can_wait_for_the_opening_its_skill_exploits() -> void:
	var exploit := _exploit("doused", {"cooldown": 1.0})
	var waiting := _agent("X", [exploit], {"rules_only": true,
		"rules": [{"when": "target_has_opening", "use": "cash_doused", "label": "Ignite when doused"}]})
	var setter := _agent("S", [{"id": "open_doused", "name": "Douse", "effect": "none", "cooldown": 30.0,
		"reach": 30.0, "opens": "doused", "cast": 3.0}])
	var enc := Encounter.new({"units": [setter, waiting, _dummy()]}, 1)
	enc.step_seconds(2.5)
	assert_eq(_hits(enc, "cash_doused").size(), 0, "waits while there is no opening")
	enc.step_seconds(1.5)
	assert_eq(_hits(enc, "cash_doused").size(), 1, "fires once the target is doused")
	assert_eq(enc.events_of_type("combo").size(), 1)


func test_an_unruled_exploit_picks_the_enemy_with_its_opening() -> void:
	var enc := Encounter.new({"units": [_agent("S", [{"id": "open_marked", "name": "Mark", "effect": "none",
		"cooldown": 30.0, "reach": 30.0, "opens": "marked", "pick": "secondary"}]),
		_agent("X", [_exploit("marked", {"cooldown": 1.0})], {"x": 0.5}),
		_dummy({"id": "E1"}), _dummy({"id": "E2", "y": 2.0})]}, 1)
	enc.step_seconds(1.5)
	var combos := enc.events_of_type("combo")
	assert_gt(combos.size(), 0, "the exploit found the marked enemy")


func test_the_rule_editor_offers_the_opening_condition() -> void:
	var whens: Array = Behaviours.conditions_for(AgentProgress.new("infiltrator", "dps", 1)).map(func(c): return c["when"])
	assert_has(whens, "target_has_opening")


func test_openings_are_drawn_as_markers_on_the_enemy() -> void:
	var enc := Encounter.new({"units": [_agent("A", [_setup("doused"), _setup("marked")]), _dummy()]}, 1)
	enc.step_seconds(2.0)
	assert_eq(FightView.opening_markers(enc.unit("E")), ["drip", "crosshair"])
