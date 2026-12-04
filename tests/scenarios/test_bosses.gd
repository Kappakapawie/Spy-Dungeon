extends GutTest
## The four M1 bosses: each mechanic, its counter, and what
## happens without the counter (ticket 07).


func _charm_events(enc: Encounter) -> Array:
	var found: Array = []
	for e in enc.events_of_type("effect_applied"):
		if e["effect"] == "charm":
			found.append(e)
	return found


func test_the_dancer_charms_a_damage_dealer_not_the_tank() -> void:
	var enc := Encounter.new(Bosses.fight("dancer"), 1)
	enc.step_seconds(5.0)
	var charms := _charm_events(enc)
	assert_gt(charms.size(), 0, "Charm lands")
	var victim := enc.unit(str(charms[0]["target"]))
	assert_false(victim.is_tank, "she charms a damage dealer")
	assert_eq(victim.role, "dps")


func test_a_purge_frees_the_charmed_agent_quickly() -> void:
	var enc := Encounter.new(Bosses.fight("dancer"), 1)
	enc.step_seconds(5.0)
	var charmed_at := int(_charm_events(enc)[0]["tick"])
	var freed_at := -1
	for e in enc.events_of_type("dispelled"):
		if e["effect"] == "charm":
			freed_at = int(e["tick"])
			break
	assert_gt(freed_at, -1, "the Medic purges the charm")
	assert_lt(freed_at - charmed_at, 30, "within 3 seconds")


func test_without_a_purge_the_charmed_agent_hurts_the_team_for_8_seconds() -> void:
	var units: Array = [
		AgentBuilder.build({"class": "enforcer", "id": "bulwark", "role": "tank", "level": 3, "x": -20.0}),
		AgentBuilder.build({"class": "infiltrator", "id": "knife", "level": 3, "x": -21.0, "y": 3.0}),
		AgentBuilder.build({"class": "infiltrator", "id": "dagger", "level": 3, "x": -21.0, "y": -3.0}),
	]
	units.append_array(Bosses.enemies_of("dancer"))
	var enc := Encounter.new({"units": units, "threat": {"dancer": {"bulwark": 300.0}}, "targets": {"dancer": "bulwark"}}, 1)
	enc.step_seconds(12.0)
	var charm: Dictionary = _charm_events(enc)[0]
	var victim := str(charm["target"])
	var ended_at := -1
	for e in enc.events_of_type("effect_ended"):
		if e["effect"] == "charm" and e["target"] == victim:
			ended_at = int(e["tick"])
			break
	assert_almost_eq(float(ended_at - int(charm["tick"])), 80.0, 1.0, "charm runs its full 8 seconds")
	var friendly_hits := 0
	for e in enc.events_of_type("damage"):
		if e["source"] == victim and enc.unit(str(e["target"])).team == SimUnit.Team.AGENTS:
			friendly_hits += 1
	assert_gt(friendly_hits, 0, "the charmed agent attacks its own team")


func test_poisoned_toast_stacks_to_three_and_cannot_be_purged() -> void:
	var enc := Encounter.new(Bosses.fight("gentleman_traitor"), 1)
	enc.step_seconds(16.0)
	assert_eq(enc.unit("bulwark").effect_stacks("poisoned_toast"), 3)
	for e in enc.events_of_type("dispelled"):
		assert_ne(e["effect"], "poisoned_toast")


func test_three_stacks_of_toast_cut_healing_by_75_percent() -> void:
	var toaster := {"id": "E", "team": "enemies", "max_health": 100000.0, "abilities": [
		{"id": "toast", "effect": "none", "reach": 30.0, "cooldown": 1.0,
			"apply": {"id": "toast", "name": "Poisoned Toast", "kind": "healing_taken", "amount": 0.75,
				"max_stacks": 3, "duration": 20.0}}]}
	var enc := Encounter.new({"units": [
		AgentBuilder.build({"class": "enforcer", "id": "T", "role": "tank", "x": 2.0}),
		AgentBuilder.build({"class": "confessor", "id": "P", "role": "healer", "x": -8.0}),
		toaster]}, 1)
	enc.step_seconds(6.0)
	assert_eq(enc.unit("T").effect_stacks("toast"), 3)
	var tank := enc.unit("T")
	tank.health = tank.max_health * 0.8
	var hurt_at := enc.tick
	enc.step_seconds(3.0)
	var heal_amount := -1.0
	for e in enc.events_of_type("heal"):
		if int(e["tick"]) >= hurt_at:
			heal_amount = float(e["amount"])
			break
	# Mend heals 260 at level 1; a quarter of that gets through.
	assert_almost_eq(heal_amount, 65.0, 0.01)


func test_old_boys_make_the_traitor_hit_harder_while_they_live() -> void:
	var traitor := {"id": "boss", "team": "enemies", "max_health": 100000.0,
		"abilities": [{"id": "cane", "amount": 100.0}]}
	var units: Array = [{"id": "T", "team": "agents", "max_health": 100000.0, "x": 2.0}, traitor]
	units.append_array(Bosses.enemies_of("gentleman_traitor").slice(0, 4))
	for boy in units.slice(2):
		boy["abilities"] = [boy["abilities"][0]]  # network only, no jab
	var enc := Encounter.new({"units": units}, 1)
	enc.step_seconds(3.0)
	var last := 0.0
	for e in enc.events_of_type("damage"):
		if e["source"] == "boss":
			last = float(e["amount"])
	# 100 x 1.15^4 with four Old Boys alive
	assert_almost_eq(last, 174.90, 0.01)


func test_each_boss_drops_two_different_items_from_its_table() -> void:
	for boss_id in Bosses.IDS:
		var rng := RandomNumberGenerator.new()
		rng.seed = 4
		var drops := Bosses.drop(boss_id, rng, 5)
		assert_eq(drops.size(), 2)
		assert_ne(drops[0]["name"], drops[1]["name"])
		var names: Array = []
		for template in Bosses.loot_table(boss_id):
			names.append(template["name"])
		for item in drops:
			assert_has(names, item["name"])
			assert_true(item["rarity"] in ["classified", "top_secret"])
			assert_string_contains(Items.describe(item), str(item["trick"]["text"]))


func test_boss_item_bonuses_apply() -> void:
	var derringer := {"id": "d", "name": "Garter Derringer", "slot": "weapon", "rarity": "classified",
		"stats": {}, "mods": [{"stat": "crit", "add": 0.02}], "bonus": "+2% critical chance"}
	var plain := AgentBuilder.build({"class": "infiltrator"})
	var armed := AgentBuilder.build({"class": "infiltrator", "gear": [derringer]})
	assert_almost_eq(float(armed["crit"]) - float(plain["crit"]), 0.02, 0.0001)


func test_ace_of_spies_changes_disguise_at_66_and_33_percent() -> void:
	var ace: Dictionary = Bosses.enemies_of("ace_of_spies")[0]
	ace["max_health"] = 1000.0
	ace["health"] = 670.0
	var enc := Encounter.new({"units": [
		{"id": "D", "team": "agents", "max_health": 100000.0, "x": 2.0, "abilities": [{"id": "hit", "amount": 100.0}]},
		ace]}, 1)
	# Each hit takes about 67 after armor, so it crosses 66% at once and 33% within 10 hits.
	enc.step_seconds(10.0)
	var phases := enc.events_of_type("phase_change")
	assert_eq(phases.size(), 2, "two disguise changes on the way down")
	assert_eq(phases[0]["name"], "Ace of Spies (the Diplomat)")
	assert_eq(phases[1]["name"], "Ace of Spies (the Sailor)")


func test_ace_sets_the_ground_on_fire_and_agents_step_out() -> void:
	var enc := Encounter.new(Bosses.fight("ace_of_spies"), 1)
	enc.step_seconds(20.0)
	assert_gt(enc.events_of_type("zone_created").size(), 0, "Incendiary Charge lands")
	# A zone burns everyone inside once a second for 10 seconds. Count burns per
	# agent per zone: someone who stayed in would take about 10.
	var burns_per_victim := {}
	for e in enc.events_of_type("damage"):
		if e["ability"] == "incendiary":
			var key := str(e["target"])
			burns_per_victim[key] = int(burns_per_victim.get(key, 0)) + 1
	var zones := enc.events_of_type("zone_created").size()
	for victim in burns_per_victim:
		assert_lt(int(burns_per_victim[victim]), zones * 5, "%s keeps leaving the fire" % victim)


func test_the_phantom_network_summons_decoys_and_a_real_agent() -> void:
	var enc := Encounter.new(Bosses.fight("phantom_network"), 1)
	enc.step_seconds(2.0)
	var summoned := enc.events_of_type("summoned")
	assert_eq(summoned.size(), 3)
	var decoy_hits := 0
	var real_hits := 0
	enc.step_seconds(10.0)
	for e in enc.events_of_type("damage"):
		var source := str(e["source"])
		if source.begins_with("decoy"):
			decoy_hits += 1
		if source.begins_with("real_agent"):
			real_hits += 1
	assert_eq(decoy_hits, 0, "decoys never hurt anyone")
	assert_gt(real_hits, 0, "the real agent does")


func test_the_team_deals_with_summons_before_the_boss() -> void:
	var enc := Encounter.new(Bosses.fight("phantom_network"), 1)
	enc.step_seconds(1.0)
	var focus_first := ""
	for u in enc.units:
		if u.team == SimUnit.Team.ENEMIES and u.is_alive():
			focus_first = u.id
			break
	assert_true(focus_first.begins_with("decoy") or focus_first.begins_with("real_agent"), "summons are first in line")


func test_the_phantom_network_enrages_after_two_minutes() -> void:
	var damage := Bosses.boss_damage
	Bosses.boss_damage = 1.0  # check the enrage on the unscaled numbers
	var phantom: Dictionary = Bosses.enemies_of("phantom_network")[0]
	Bosses.boss_damage = damage
	phantom["max_health"] = 1000000.0
	phantom["abilities"] = [phantom["abilities"][1]]  # no summons for this check
	var enc := Encounter.new({"units": [{"id": "T", "team": "agents", "max_health": 1000000.0, "x": 2.0}, phantom]}, 1)
	enc.step_seconds(119.0)
	assert_eq(enc.events_of_type("enraged").size(), 0)
	enc.step_seconds(2.0)
	assert_eq(enc.events_of_type("enraged").size(), 1)
	var last := 0.0
	for e in enc.events_of_type("damage"):
		last = float(e["amount"])
	assert_almost_eq(last, 600.0, 0.01, "200 x 3 when enraged")


func test_every_boss_has_a_full_loot_table() -> void:
	for boss_id in Bosses.IDS:
		assert_eq(Bosses.loot_table(boss_id).size(), 6, boss_id)
