extends GutTest
## Interrupts, dispels, crowd control, defensive cooldowns, setups and revives
## through the starting classes' default rules (ticket 04).


func _caster(extra: Dictionary = {}) -> Dictionary:
	var d := {"id": "C", "name": "Caster", "team": "enemies", "max_health": 100000.0,
		"abilities": [{"id": "doom", "name": "Doom", "amount": 500.0, "cast": 3.0, "reach": 30.0, "cooldown": 1.0}]}
	d.merge(extra, true)
	return d


func _damage_from(enc: Encounter, ability_id: String) -> int:
	var count := 0
	for e in enc.events_of_type("damage"):
		if e["ability"] == ability_id:
			count += 1
	return count


func test_an_infiltrator_kicks_a_cast_before_it_lands() -> void:
	var enc := Encounter.new({"units": [
		AgentBuilder.build({"class": "infiltrator", "id": "I", "x": 2.0}),
		_caster()]}, 1)
	enc.step_seconds(4.0)
	assert_gt(enc.events_of_type("interrupted").size(), 0, "Kick interrupts Doom")
	assert_eq(_damage_from(enc, "doom"), 0, "Doom never lands")


func test_without_an_interrupt_the_cast_lands() -> void:
	var enc := Encounter.new({"units": [
		AgentBuilder.build({"class": "confessor", "id": "P", "role": "healer", "x": 2.0}),
		_caster()]}, 1)
	enc.step_seconds(3.5)
	assert_eq(enc.events_of_type("interrupted").size(), 0)
	assert_eq(_damage_from(enc, "doom"), 1, "Doom lands after 3 seconds")


func test_a_confessor_purges_a_poison() -> void:
	var poisoner := {"id": "E", "team": "enemies", "max_health": 100000.0,
		"abilities": [{"id": "venom", "effect": "none", "reach": 30.0, "cooldown": 30.0,
			"apply": {"id": "venom", "name": "Venom", "kind": "dot", "amount": 40.0, "duration": 20.0, "dispellable": true}}]}
	var enc := Encounter.new({"units": [
		AgentBuilder.build({"class": "enforcer", "id": "T", "role": "tank", "x": 2.0}),
		AgentBuilder.build({"class": "confessor", "id": "P", "role": "healer", "x": -8.0}),
		poisoner]}, 1)
	enc.step_seconds(2.0)
	assert_eq(enc.events_of_type("dispelled").size(), 1, "Purge removes Venom")
	assert_false(enc.unit("T").has_effect("venom"))


func test_shield_wall_goes_up_below_30_percent() -> void:
	var tank := AgentBuilder.build({"class": "enforcer", "id": "T", "role": "tank", "x": 2.0})
	tank["health"] = float(tank["max_health"]) * 0.25
	var enc := Encounter.new({"units": [tank, _caster({"abilities": []})]}, 1)
	enc.step()
	var fired := enc.events_of_type("rule_fired")
	assert_eq(fired[0]["ability"], "shield_wall")
	assert_true(enc.unit("T").has_effect("shield_wall"))


func test_take_down_spends_four_setups() -> void:
	var enc := Encounter.new({"units": [
		AgentBuilder.build({"class": "infiltrator", "id": "I", "x": 2.0}),
		_caster({"abilities": []})]}, 1)
	enc.step_seconds(20.0)
	var take_downs: Array = []
	for e in enc.events_of_type("damage"):
		if e["ability"] == "take_down":
			take_downs.append(roundi(float(e["amount"])))
	assert_gt(take_downs.size(), 0, "Take Down used")
	# 30 + 45 x 4 setups = 210, or 420 on a critical hit
	assert_true(take_downs[0] == 210 or take_downs[0] == 420, "first Take Down: %s" % take_downs[0])


func test_sap_knocks_out_the_enemy_the_team_is_not_fighting() -> void:
	var enc := Encounter.new({"units": [
		AgentBuilder.build({"class": "infiltrator", "id": "I", "skills": ["sap"], "x": 2.0}),
		_caster({"id": "E1", "abilities": []}),
		_caster({"id": "E2", "abilities": [], "y": 2.0})]}, 1)
	enc.step_seconds(8.0)
	assert_true(enc.unit("E2").has_effect("sap"), "E2 is sapped")
	var hits_on_e2 := 0
	for e in enc.events_of_type("damage"):
		if e["target"] == "E2":
			hits_on_e2 += 1
	assert_eq(hits_on_e2, 0, "the team leaves the sapped enemy alone")


func test_a_sapped_enemy_does_nothing() -> void:
	var enc := Encounter.new({"units": [
		AgentBuilder.build({"class": "infiltrator", "id": "I", "skills": ["sap"], "x": 2.0}),
		_caster({"id": "E1", "abilities": []}),
		_caster({"id": "E2", "y": 2.0})]}, 1)
	enc.step_seconds(8.0)
	var sapped_at := -1
	for e in enc.events_of_type("effect_applied"):
		if e["effect"] == "sap":
			sapped_at = int(e["tick"])
			break
	assert_gt(sapped_at, -1)
	for e in enc.events_of_type("ability_used"):
		if e["source"] == "E2":
			assert_lt(int(e["tick"]), sapped_at, "E2 acts only before it is sapped")


func test_a_confessor_revives_the_fallen_while_resting() -> void:
	var enc := Encounter.new({"units": [
		AgentBuilder.build({"class": "enforcer", "id": "T", "role": "tank"}),
		AgentBuilder.build({"class": "confessor", "id": "P", "role": "healer"})]}, 1)
	var tank := enc.unit("T")
	tank.downed = true
	tank.health = 0.0
	var revived := Rest.apply(enc.units)
	assert_eq(revived.size(), 1)
	assert_eq(revived[0], "T")
	assert_true(tank.is_alive())
	assert_almost_eq(tank.health, tank.max_health * 0.3, 0.01, "revived agents come back weakened")


func test_resting_only_partly_recovers_the_team() -> void:
	var enc := Encounter.new({"units": [
		AgentBuilder.build({"class": "enforcer", "id": "T", "role": "tank"}),
		AgentBuilder.build({"class": "confessor", "id": "P", "role": "healer"})]}, 1)
	var tank := enc.unit("T")
	var priest := enc.unit("P")
	tank.health = tank.max_health * 0.2
	priest.resource = priest.max_resource * 0.1
	Rest.apply(enc.units)
	assert_almost_eq(tank.health, tank.max_health * 0.6, 0.01, "20% + 40% of max health")
	assert_almost_eq(priest.resource, priest.max_resource * 0.6, 0.01, "10% + 50% of max mana")
	tank.health = tank.max_health * 0.9
	Rest.apply(enc.units)
	assert_almost_eq(tank.health, tank.max_health, 0.01, "never above max")


func test_without_a_reviver_the_fallen_stay_down() -> void:
	var enc := Encounter.new({"units": [
		AgentBuilder.build({"class": "enforcer", "id": "T", "role": "tank"}),
		AgentBuilder.build({"class": "infiltrator", "id": "I"})]}, 1)
	enc.unit("T").downed = true
	var revived := Rest.apply(enc.units)
	assert_eq(revived.size(), 0)
	assert_false(enc.unit("T").is_alive())


func test_the_demo_team_answers_the_fixer() -> void:
	var enc := Encounter.new(FirstPlayable.setup(), 1)
	enc.run(300.0)
	var interrupted_heals := 0
	for e in enc.events_of_type("interrupted"):
		if e["ability"] == "patch_up":
			interrupted_heals += 1
	assert_gt(interrupted_heals, 0, "someone interrupts Patch Up")
	assert_gt(enc.events_of_type("dispelled").size(), 0, "the Medic purges Nerve Toxin")
