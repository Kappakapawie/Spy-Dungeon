extends GutTest
## Spec 003, ticket 04: every class has one or two signature skills that hit
## three to four times its usual hit, paid for with a long cooldown, a cast or
## an opening, and offered from mid levels or as rare rewards.


func _median(values: Array) -> float:
	var sorted := values.duplicate()
	sorted.sort()
	if sorted.is_empty():
		return 0.0
	var mid := sorted.size() / 2
	return float(sorted[mid]) if sorted.size() % 2 == 1 else (float(sorted[mid - 1]) + float(sorted[mid])) / 2.0


func _all_signatures(class_id: String) -> Array:
	var found: Array = []
	for role in ClassKits.roles(class_id):
		for id in ClassKits.signatures(class_id, role):
			if not found.has(id):
				found.append(id)
	return found


## The class's usual hit (or heal), signatures left out.
func _usual(class_id: String, effect: String) -> float:
	var signatures := _all_signatures(class_id)
	var amounts: Array = []
	for id in ClassKits.kit(class_id)["skills"]:
		var s: Dictionary = ClassKits.kit(class_id)["skills"][id]
		if signatures.has(id) or not s.has("amount"):
			continue
		if str(s.get("effect", "damage")) == effect:
			amounts.append(float(s["amount"]))
	return _median(amounts)


## What a signature does: {kind: damage|heal|shield, amount}.
func _size(s: Dictionary) -> Dictionary:
	var effect := str(s.get("effect", "damage"))
	if effect == "damage" or effect == "heal":
		return {"kind": effect, "amount": float(s["amount"])}
	if str(s.get("apply", {}).get("kind", "")) == "absorb":
		return {"kind": "shield", "amount": float(s["apply"]["amount"])}
	return {}


func test_every_class_has_one_or_two_signatures() -> void:
	for class_id in ClassKits.ALL:
		var found := _all_signatures(class_id)
		assert_between(found.size(), 1, 2, class_id)
		for id in found:
			assert_true(bool(ClassKits.kit(class_id)["skills"][id].get("signature", false)), "%s.%s is marked" % [class_id, id])


func test_signatures_hit_three_to_four_times_the_usual() -> void:
	for class_id in ClassKits.ALL:
		for id in _all_signatures(class_id):
			var size := _size(ClassKits.kit(class_id)["skills"][id])
			assert_false(size.is_empty(), "%s.%s deals damage, heals or shields" % [class_id, id])
			var usual := _usual(class_id, "damage" if size["kind"] == "damage" else "heal")
			var ratio := float(size["amount"]) / usual
			assert_between(ratio, 3.0, 4.0, "%s.%s is %.1fx the usual %.0f" % [class_id, id, ratio, usual])


func test_signatures_are_paid_for() -> void:
	for class_id in ClassKits.ALL:
		for id in _all_signatures(class_id):
			var s: Dictionary = ClassKits.kit(class_id)["skills"][id]
			var cooldown := float(s.get("cooldown", 0.0))
			assert_between(cooldown, 45.0, 90.0, "%s.%s waits 45-90 s" % [class_id, id])


func test_each_signature_lands_for_its_size_in_a_fight() -> void:
	for class_id in ClassKits.ALL:
		for id in _all_signatures(class_id):
			var ability: Dictionary = (ClassKits.kit(class_id)["skills"][id] as Dictionary).duplicate(true)
			ability["id"] = id
			ability.erase("cost")
			var size := _size(ability)
			var caster := {"id": "A", "team": "agents", "max_health": 5000.0, "abilities": [ability], "x": 0.0}
			var ally := {"id": "B", "team": "agents", "max_health": 20000.0, "health": 1000.0, "x": 1.0}
			var dummy := {"id": "E", "team": "enemies", "max_health": 1000000.0, "x": 2.0}
			var enc := Encounter.new({"units": [caster, ally, dummy]}, 1)
			enc.step_seconds(5.0)
			match str(size["kind"]):
				"damage":
					var hits := enc.events_of_type("damage").filter(func(e): return e["ability"] == id and e["target"] == "E")
					assert_gt(hits.size(), 0, id)
					if not hits.is_empty():
						assert_almost_eq(float(hits[0]["amount"]) / (2.0 if hits[0]["crit"] else 1.0), size["amount"], 1.0, id)
				"heal":
					var heals := enc.events_of_type("heal").filter(func(e): return e["ability"] == id)
					assert_gt(heals.size(), 0, id)
					if not heals.is_empty():
						assert_almost_eq(float(heals[0]["amount"]), size["amount"], 1.0, id)
				"shield":
					assert_true(enc.unit("B").has_effect_from(str(ability["apply"]["id"]), "A") \
						or enc.unit("A").has_effect_from(str(ability["apply"]["id"]), "A"), id)


func test_level_up_offers_bring_signatures_from_level_6() -> void:
	for class_id in ClassKits.ALL:
		var role := str(ClassKits.roles(class_id)[0])
		var signatures := ClassKits.signatures(class_id, role)
		if signatures.is_empty():
			continue
		var p := AgentProgress.new(class_id, role, 7)
		var seen_early := false
		var seen_later := false
		while p.level < AgentProgress.MAX_LEVEL:
			p.gain_xp(AgentProgress.xp_for_next(p.level))
			for offer in p.skill_offers:
				for skill_id in offer:
					if signatures.has(skill_id):
						if p.level < AgentProgress.SIGNATURE_LEVEL:
							seen_early = true
						else:
							seen_later = true
			Autopilot.choose(p)
		assert_false(seen_early, class_id + ": no signature before level %d" % AgentProgress.SIGNATURE_LEVEL)
		assert_true(seen_later, class_id + ": a signature on offer from level %d" % AgentProgress.SIGNATURE_LEVEL)


func test_signatures_are_rare_rewards() -> void:
	var young := AgentProgress.new("chemist", "dps", 1)
	var veteran := AgentProgress.new("chemist", "dps", 1)
	while veteran.level < AgentProgress.SIGNATURE_LEVEL:
		veteran.gain_xp(AgentProgress.xp_for_next(veteran.level))
	veteran.skill_offers.clear()
	var early := 0
	var later := 0
	var skills := 0
	for s in 300:
		for offer in Rewards.offers(young, s, false, 1):
			if offer["kind"] == "skill" and ClassKits.signatures("chemist", "dps").has(offer["skill"]):
				early += 1
		for offer in Rewards.offers(veteran, s, false, 5):
			if offer["kind"] == "skill":
				skills += 1
				if ClassKits.signatures("chemist", "dps").has(offer["skill"]):
					later += 1
	assert_eq(early, 0, "no signatures before level %d" % AgentProgress.SIGNATURE_LEVEL)
	var share := float(later) / maxi(skills, 1)
	gut.p("SIGNATURES %.0f%% of skill rewards from level %d" % [share * 100.0, AgentProgress.SIGNATURE_LEVEL])
	assert_between(share, 0.03, 0.3, "rare")
