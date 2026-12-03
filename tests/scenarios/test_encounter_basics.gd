extends GutTest
## Determinism, resources, behaviour rules and outcomes (ticket 02).

const F = preload("res://tests/support/sim_fixtures.gd")


func _skirmish() -> Dictionary:
	return {
		"units": [
			F.enemy("E", {"max_health": 3000.0, "crit": 0.2, "x": 10.0}),
			F.agent("T", {"tank": true, "max_health": 2000.0, "crit": 0.2,
				"abilities": [F.strike(40.0, {"threat": 2.0})]}),
			F.agent("D", {"crit": 0.3, "x": 4.0, "abilities": [F.strike(60.0, {"cooldown": 3.0})]}),
		],
	}


func test_same_setup_and_seed_give_the_same_event_log() -> void:
	var a := Encounter.new(_skirmish(), 42)
	var b := Encounter.new(_skirmish(), 42)
	a.run(120.0)
	b.run(120.0)
	assert_gt(a.events.size(), 10, "the fight produces events")
	assert_eq(JSON.stringify(a.events), JSON.stringify(b.events))


func test_a_different_seed_changes_the_crits() -> void:
	var a := Encounter.new(_skirmish(), 1)
	var b := Encounter.new(_skirmish(), 2)
	a.run(120.0)
	b.run(120.0)
	assert_ne(JSON.stringify(a.events), JSON.stringify(b.events))


func test_the_team_wins_when_every_enemy_is_defeated() -> void:
	var enc := Encounter.new(_skirmish(), 7)
	assert_eq(enc.run(300.0), Encounter.Outcome.VICTORY)
	assert_eq(enc.events_of_type("victory").size(), 1)
	assert_eq(enc.events_of_type("defeated").size(), 1)


func test_the_team_wipes_when_every_agent_is_downed() -> void:
	var setup := {"units": [
		F.enemy("E", {"abilities": [F.strike(500.0)]}),
		F.agent("T", {"max_health": 400.0}),
	]}
	var enc := Encounter.new(setup, 1)
	assert_eq(enc.run(30.0), Encounter.Outcome.WIPE)
	assert_eq(enc.events_of_type("downed").size(), 1)


func test_mana_comes_back_only_after_five_seconds_without_spending() -> void:
	var setup := {"units": [
		F.enemy("E", {"abilities": []}),
		F.agent("C", {"resource": "mana", "resource_value": 50.0, "max_resource": 50.0, "mana_regen": 10.0,
			"abilities": [F.strike(1.0, {"cost": 10.0, "cooldown": 100.0})]}),
	]}
	var enc := Encounter.new(setup, 1)
	enc.step()
	assert_almost_eq(enc.unit("C").resource, 40.0, 0.001, "spent 10 at the pull")
	enc.step_seconds(4.8)
	assert_almost_eq(enc.unit("C").resource, 40.0, 0.001, "no regen inside 5 seconds")
	enc.step_seconds(2.0)
	assert_gt(enc.unit("C").resource, 40.0, "regen after 5 seconds")
	assert_almost_eq(enc.unit("C").resource, 50.0, 0.001, "back to full: regen caps at max")


func test_focus_regenerates_ten_per_second() -> void:
	var setup := {"units": [
		F.enemy("E", {"abilities": []}),
		F.agent("I", {"resource": "focus", "resource_value": 0.0}),
	]}
	var enc := Encounter.new(setup, 1)
	enc.step_seconds(2.0)
	assert_almost_eq(enc.unit("I").resource, 20.0, 0.001)


func test_adrenaline_builds_from_damage_dealt_and_taken() -> void:
	var setup := {"units": [
		F.enemy("E", {"abilities": [F.strike(100.0, {"cooldown": 100.0})]}),
		F.agent("T", {"resource": "adrenaline", "abilities": [F.strike(100.0, {"cooldown": 100.0})]}),
	]}
	var enc := Encounter.new(setup, 1)
	enc.step()
	# dealt 100 x 0.15 = 15, taken 100 x 0.25 = 25
	assert_almost_eq(enc.unit("T").resource, 40.0, 0.001)


func test_the_global_cooldown_spaces_out_abilities() -> void:
	var setup := {"units": [
		F.enemy("E", {"abilities": []}),
		F.agent("D", {"abilities": [F.strike(1.0)]}),
	]}
	var enc := Encounter.new(setup, 1)
	enc.step_seconds(3.0)
	var ticks: Array = []
	for e in enc.events_of_type("ability_used"):
		ticks.append(e["tick"])
	assert_eq(ticks, [0, 15], "one use every 1.5 seconds")


func test_the_first_matching_rule_fires() -> void:
	var kit := {"abilities": [
		{"id": "bandage", "effect": "heal", "target": "self", "amount": 50.0},
		F.strike(10.0)],
		"rules": [
			{"when": "self_health_below", "below": 0.5, "use": "bandage"},
			{"when": "always", "use": "strike"}]}
	var hurt := Encounter.new({"units": [F.enemy("E", {"abilities": []}),
		F.agent("D", kit.merged({"health": 400.0}))]}, 1)
	hurt.step()
	var fired := hurt.events_of_type("rule_fired")
	assert_eq(fired.size(), 1)
	assert_eq(fired[0]["rule"], 0)
	assert_eq(fired[0]["ability"], "bandage")

	var healthy := Encounter.new({"units": [F.enemy("E", {"abilities": []}),
		F.agent("D", kit)]}, 1)
	healthy.step()
	fired = healthy.events_of_type("rule_fired")
	assert_eq(fired[0]["rule"], 1)
	assert_eq(fired[0]["ability"], "strike")


func test_an_ally_health_rule_heals_the_hurt_ally() -> void:
	var setup := {"units": [
		F.enemy("E", {"abilities": []}),
		F.agent("T", {"health": 300.0}),
		F.agent("H", {"abilities": [{"id": "mend", "effect": "heal", "amount": 200.0, "reach": 40.0}],
			"rules": [{"when": "ally_health_below", "below": 0.4, "use": "mend"}]}),
	]}
	var enc := Encounter.new(setup, 1)
	enc.step()
	var heals := enc.events_of_type("heal")
	assert_eq(heals.size(), 1)
	assert_eq(heals[0]["target"], "T")
	assert_almost_eq(enc.unit("T").health, 500.0, 0.001)


func test_cast_time_delays_the_effect() -> void:
	var setup := {"units": [
		F.enemy("E", {"abilities": []}),
		F.agent("C", {"abilities": [F.strike(50.0, {"cast": 2.0, "reach": 30.0, "physical": false})]}),
	]}
	var enc := Encounter.new(setup, 1)
	enc.step_seconds(1.9)
	assert_eq(enc.events_of_type("damage").size(), 0, "still casting")
	enc.step_seconds(0.2)
	assert_eq(enc.events_of_type("damage").size(), 1, "lands after 2 seconds")


func test_agents_walk_into_range_before_attacking() -> void:
	var setup := {"units": [
		F.enemy("E", {"abilities": []}),
		F.agent("D", {"x": 19.0, "abilities": [F.strike(10.0)]}),
	]}
	var enc := Encounter.new(setup, 1)
	enc.step()
	assert_eq(enc.events_of_type("damage").size(), 0, "too far away at first")
	enc.step_seconds(4.0)
	assert_gt(enc.events_of_type("damage").size(), 0, "hits once in range")


func test_armor_reduces_physical_damage() -> void:
	var setup := {"units": [
		F.enemy("E", {"armor": 500.0, "abilities": []}),
		F.agent("D", {"abilities": [F.strike(100.0)]}),
	]}
	var enc := Encounter.new(setup, 1)
	enc.step()
	# 500 / (500 + 500) = 50% reduction
	assert_almost_eq(float(F.first_hit_by(enc, "D")["amount"]), 50.0, 0.001)
