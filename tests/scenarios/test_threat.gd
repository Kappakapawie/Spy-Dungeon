extends GutTest
## Threat decides who enemies attack (ticket 02).

const F = preload("res://tests/support/sim_fixtures.gd")


func _pull(tank_threat: float, dps_threat: float, dps_x: float) -> Encounter:
	var setup := {
		"units": [
			F.enemy("E"),
			F.agent("T", {"tank": true}),
			F.agent("D", {"x": dps_x}),
		],
		"threat": {"E": {"T": tank_threat, "D": dps_threat}},
		"targets": {"E": "T"},
	}
	var enc := Encounter.new(setup, 1)
	enc.step()
	return enc


func test_melee_dps_below_110_percent_does_not_pull_aggro() -> void:
	var enc := _pull(100.0, 109.0, 2.0)
	assert_eq(F.first_hit_by(enc, "E").get("target"), "T")


func test_melee_dps_above_110_percent_pulls_aggro() -> void:
	var enc := _pull(100.0, 111.0, 2.0)
	assert_eq(F.first_hit_by(enc, "E").get("target"), "D")


func test_ranged_dps_needs_more_than_130_percent() -> void:
	var stays := _pull(100.0, 129.0, 25.0)
	assert_eq(stays.unit("E").current_target.id, "T", "129% at range keeps the tank")
	var pulls := _pull(100.0, 131.0, 25.0)
	assert_eq(pulls.unit("E").current_target.id, "D", "131% at range pulls aggro")


func test_damage_creates_threat_scaled_by_ability_and_unit() -> void:
	var setup := {
		"units": [
			F.enemy("E", {"abilities": []}),
			F.agent("T", {"tank": true, "threat_multiplier": 1.5,
				"abilities": [F.strike(100.0, {"threat": 2.0})]}),
		],
	}
	var enc := Encounter.new(setup, 1)
	enc.step()
	# 100 damage x 2.0 (ability) x 1.5 (tank) = 300
	assert_almost_eq(enc.threat_of("E", "T"), 300.0, 0.001)


func test_healing_threat_is_half_the_healing_split_across_engaged_enemies() -> void:
	var setup := {
		"units": [
			F.enemy("E1", {"abilities": []}),
			F.enemy("E2", {"abilities": []}),
			F.agent("T", {"tank": true, "health": 500.0}),
			F.agent("H", {"x": 20.0, "abilities": [
				{"id": "mend", "effect": "heal", "amount": 100.0, "reach": 40.0}]}),
		],
		"threat": {"E1": {"T": 50.0}, "E2": {"T": 50.0}},
		"targets": {"E1": "T", "E2": "T"},
	}
	var enc := Encounter.new(setup, 1)
	enc.step()
	# 100 healed x 0.5 = 50 threat, split over 2 enemies = 25 each
	assert_almost_eq(enc.threat_of("E1", "H"), 25.0, 0.001)
	assert_almost_eq(enc.threat_of("E2", "H"), 25.0, 0.001)


func test_overhealing_creates_no_threat() -> void:
	var setup := {
		"units": [
			F.enemy("E", {"abilities": []}),
			F.agent("T", {"tank": true, "health": 960.0}),
			F.agent("H", {"abilities": [{"id": "mend", "effect": "heal", "amount": 100.0}]}),
		],
		"targets": {"E": "T"},
	}
	var enc := Encounter.new(setup, 1)
	enc.step()
	# only 40 of the 100 lands: 40 x 0.5 = 20 threat
	assert_almost_eq(enc.threat_of("E", "H"), 20.0, 0.001)


func test_taunt_takes_the_enemy_and_matches_top_threat() -> void:
	var setup := {
		"units": [
			F.enemy("E"),
			F.agent("T", {"tank": true, "abilities": [
				{"id": "taunt", "effect": "taunt", "cooldown": 8.0}],
				"rules": [{"when": "enemy_target_not_me", "use": "taunt"}]}),
			F.agent("D"),
		],
		"threat": {"E": {"T": 100.0, "D": 500.0}},
		"targets": {"E": "D"},
	}
	var enc := Encounter.new(setup, 1)
	enc.step_seconds(1.0)
	assert_eq(enc.unit("E").current_target.id, "T")
	assert_almost_eq(enc.threat_of("E", "T"), 500.0, 0.001)
	var hits_on_d := 0
	for e in enc.events_of_type("damage"):
		if e["target"] == "D" and e["tick"] > 0:
			hits_on_d += 1
	assert_eq(hits_on_d, 0, "after the taunt the enemy only hits the tank")
